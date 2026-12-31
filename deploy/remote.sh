#!/bin/sh
# Runs as root on the server, from the unpacked deploy archive (deploy/deploy.sh calls it):
#   sh deploy/remote.sh <version>
# Idempotent: the first run sets the machine up, later runs only add a release and switch to it.
#
#   user + home        /home/jokogames-com
#   Ruby               /opt/rubies/ruby-<.ruby-version>, built once with ruby-build
#   releases           /home/jokogames-com/app/releases/<version>, current -> the live one
#   databases          /home/jokogames-com/app/shared/storage (SQLite), backed up daily to
#                      /home/jokogames-com/backups (14 days kept)
#   secrets            /etc/jokogames-com/env (SECRET_KEY_BASE, SMTP_*) and the OIDC signing key
#                      /etc/jokogames-com/oidc_signing_key.pem, both made on the first run
#   service            systemd unit jokogames-com: Puma on 127.0.0.1:$PORT, jobs inside Puma
#   Apache             /etc/apache2/jokogames-com.conf, Included in the :443 virtual host: every
#                      path goes to Rails, except top-level folders that exist in the
#                      DocumentRoot (the games' pages: /everfold/, /technogenesis/, ...)
#
# A release that fails its health check is rolled back; Apache's config is tested before reload and
# the virtual host restored if the test fails.
set -eu

VERSION=${1:?usage: remote.sh <version>}
NAME=jokogames-com
PORT=${PORT:-3010}
HOME_DIR=/home/jokogames-com
APP=/home/jokogames-com/app
RELEASES=/home/jokogames-com/app/releases
SHARED=/home/jokogames-com/app/shared
ETC=/etc/jokogames-com
ENV_FILE=/etc/jokogames-com/env
KEY_FILE=/etc/jokogames-com/oidc_signing_key.pem
UNIT=/etc/systemd/system/jokogames-com.service
CONF=/etc/apache2/jokogames-com.conf
VHOST=${VHOST:-$(readlink -f /etc/apache2/sites-enabled/000-default-le-ssl.conf)}
RUBY_VERSION=$(cat .ruby-version)
RUBY_PREFIX=/opt/rubies/ruby-$RUBY_VERSION
SRC=$(pwd)

say() { echo "==> $1"; }

# --- machine -----------------------------------------------------------------------------------

id "$NAME" >/dev/null 2>&1 || { say "creating user $NAME"; useradd --system --create-home --home-dir "$HOME_DIR" --shell /usr/sbin/nologin "$NAME"; }
install -d -o "$NAME" -g "$NAME" -m 750 "$APP" "$RELEASES" "$SHARED" "$SHARED/storage" "$SHARED/bundle" "$HOME_DIR/backups"
install -d -o root -g "$NAME" -m 750 "$ETC"

if [ ! -x "$RUBY_PREFIX/bin/ruby" ]; then
    say "installing build tools"
    export DEBIAN_FRONTEND=noninteractive
    apt-get update -q
    apt-get install -y -q git curl build-essential autoconf libssl-dev libyaml-dev zlib1g-dev libffi-dev libgmp-dev sqlite3
    if [ -d /opt/ruby-build ]; then git -C /opt/ruby-build pull -q; else git clone -q https://github.com/rbenv/ruby-build.git /opt/ruby-build; fi
    say "building Ruby $RUBY_VERSION (several minutes, once)"
    /opt/ruby-build/bin/ruby-build "$RUBY_VERSION" "$RUBY_PREFIX"
fi
command -v sqlite3 >/dev/null || apt-get install -y -q sqlite3

# --- secrets -----------------------------------------------------------------------------------

touch "$ENV_FILE"
chown root:"$NAME" "$ENV_FILE"
chmod 640 "$ENV_FILE"
. "$SRC/deploy/env-line.sh"
set_env() { # KEY VALUE: replaces or appends KEY="VALUE"
    grep -v "^$1=" "$ENV_FILE" > "$ENV_FILE.new" || true
    env_line "$1" "$2" >> "$ENV_FILE.new"
    chown root:"$NAME" "$ENV_FILE.new"
    chmod 640 "$ENV_FILE.new"
    mv -f "$ENV_FILE.new" "$ENV_FILE"
}
has_env() { grep -q "^$1=" "$ENV_FILE"; }

has_env SECRET_KEY_BASE || { say "making SECRET_KEY_BASE"; set_env SECRET_KEY_BASE "$(openssl rand -hex 64)"; }
if [ ! -f "$KEY_FILE" ]; then
    say "making the OIDC signing key (games trust it: keep $KEY_FILE)"
    openssl genrsa -out "$KEY_FILE" 2048 2>/dev/null
fi
chown root:"$NAME" "$KEY_FILE"
chmod 640 "$KEY_FILE"

set_env RAILS_ENV production
set_env BIND "tcp://127.0.0.1:$PORT"
set_env SOLID_QUEUE_IN_PUMA 1
set_env OIDC_SIGNING_KEY_PATH "$KEY_FILE"
# The CI sends the mail credentials from its secrets; an empty value keeps the one already here.
if [ -f "$SRC/deploy/secrets.env" ]; then
    . "$SRC/deploy/secrets.env"
    [ -z "${SMTP_USERNAME:-}" ] || set_env SMTP_USERNAME "$SMTP_USERNAME"
    [ -z "${SMTP_PASSWORD:-}" ] || set_env SMTP_PASSWORD "$SMTP_PASSWORD"
    rm -f "$SRC/deploy/secrets.env"
fi

# --- release -----------------------------------------------------------------------------------

RELEASE="/home/jokogames-com/app/releases/$VERSION"
say "installing release $VERSION"
rm -rf "/home/jokogames-com/app/releases/$VERSION"
mkdir -p "$RELEASE"
cp -a "$SRC/." "$RELEASE/"
rm -rf "/home/jokogames-com/app/releases/$VERSION/storage" "/home/jokogames-com/app/releases/$VERSION/log" "/home/jokogames-com/app/releases/$VERSION/tmp"
ln -s "$SHARED/storage" "$RELEASE/storage"
mkdir -p "$RELEASE/log" "$RELEASE/tmp"
chown -R "$NAME:$NAME" "$RELEASE"

as_app() { # runs a command in the release, as the app user, with the app's environment
    runuser -u "$NAME" -- sh -c "cd '$RELEASE' && set -a && . '$ENV_FILE' && set +a && export PATH='$RUBY_PREFIX/bin:/usr/bin:/bin' BUNDLE_DEPLOYMENT=1 BUNDLE_PATH='$SHARED/bundle' BUNDLE_WITHOUT='development:test' && $1"
}
say "bundle install"
as_app "bundle install --quiet"
say "assets, database, OAuth clients"
as_app "bin/rails assets:precompile && bin/rails db:prepare && bin/rails oauth:sync_clients"

# --- service -----------------------------------------------------------------------------------

unit_text="[Unit]
Description=jokogames.com (Rails)
After=network.target

[Service]
User=$NAME
Group=$NAME
WorkingDirectory=$APP/current
EnvironmentFile=$ENV_FILE
Environment=PATH=$RUBY_PREFIX/bin:/usr/bin:/bin
Environment=BUNDLE_DEPLOYMENT=1
Environment=BUNDLE_PATH=$SHARED/bundle
Environment=BUNDLE_WITHOUT=development:test
ExecStart=$RUBY_PREFIX/bin/bundle exec puma -C config/puma.rb
Restart=on-failure
RestartSec=2
NoNewPrivileges=true
PrivateTmp=true
ProtectSystem=strict
ProtectHome=read-only
ReadWritePaths=$APP

[Install]
WantedBy=multi-user.target
"
if [ ! -f "$UNIT" ] || [ "$(cat "$UNIT")" != "$(printf '%s' "$unit_text")" ]; then
    say "writing $UNIT"
    printf '%s' "$unit_text" > "$UNIT"
    systemctl daemon-reload
    systemctl enable "$NAME.service"
fi

previous=$(readlink "$APP/current" 2>/dev/null || true)
switch_to() { ln -sfn "$1" "$APP/current.new" && mv -T "$APP/current.new" "$APP/current"; }
switch_to "$RELEASE"
systemctl restart "$NAME.service"

healthy=false
for _ in $(seq 1 30); do
    if curl -fsS -o /dev/null "http://127.0.0.1:$PORT/up"; then healthy=true; break; fi
    sleep 1
done
if ! $healthy; then
    journalctl -u "$NAME.service" -n 40 --no-pager >&2
    if [ -n "$previous" ] && [ "$previous" != "$RELEASE" ]; then
        echo "error: release $VERSION is not healthy, back to $previous" >&2
        switch_to "$previous"
        systemctl restart "$NAME.service"
    fi
    exit 1
fi
say "release $VERSION is live"

# --- Apache ------------------------------------------------------------------------------------

conf_text="# jokogames.com: everything goes to the Rails app on 127.0.0.1:$PORT, except the top-level folders
# that exist in the DocumentRoot (the games' own pages, deployed by their CI) and Let's Encrypt.
ProxyPreserveHost On
RequestHeader set X-Forwarded-Proto \"https\"
RewriteEngine On
RewriteRule ^/\\.well-known/acme-challenge/ - [L]
RewriteCond %{REQUEST_URI} ^/([^/]+)
RewriteCond %{DOCUMENT_ROOT}/%1 -d
RewriteRule ^ - [L]
RewriteRule ^/(.*)\$ http://127.0.0.1:$PORT/\$1 [P,L]
"
reload=false
if [ ! -f "$CONF" ] || [ "$(cat "$CONF")" != "$(printf '%s' "$conf_text")" ]; then
    say "writing $CONF"
    printf '%s' "$conf_text" > "$CONF"
    reload=true
fi
for module in proxy proxy_http rewrite headers; do
    if [ ! -e "/etc/apache2/mods-enabled/$module.load" ]; then
        say "enabling Apache module $module"
        a2enmod -q "$module"
        reload=true
    fi
done
backup=
if ! grep -qF "Include $CONF" "$VHOST"; then
    backup="$VHOST.before-$NAME.$(date +%Y%m%d-%H%M%S)"
    say "adding Include to $VHOST (backup: $backup)"
    cp -p "$VHOST" "$backup"
    sed -i "\|</VirtualHost>|i Include $CONF" "$VHOST"
    reload=true
fi
if $reload; then
    if out=$(apache2ctl configtest 2>&1); then
        systemctl reload apache2
        say "Apache reloaded"
    else
        [ -z "$backup" ] || cp -p "$backup" "$VHOST"
        echo "$out" >&2
        echo "error: Apache refused the configuration; virtual host restored" >&2
        exit 1
    fi
fi

# --- backups and cleanup -----------------------------------------------------------------------

install -o "$NAME" -g "$NAME" -m 750 deploy/backup.sh "$HOME_DIR/backup.sh"
printf '17 3 * * * %s %s\n' "$NAME" "$HOME_DIR/backup.sh" > /etc/cron.d/jokogames-com

# --- Everfold figures for the account page ------------------------------------------------------

# Every five minutes, as the game server's own user: the site reads the summary, never the save.
if id project-mmo >/dev/null 2>&1; then
    install -d -o project-mmo -g "$NAME" -m 750 /var/lib/jokogames-com
    install -o root -g root -m 755 deploy/everfold-players.rb /usr/local/lib/everfold-players.rb
    everfold="$RUBY_PREFIX/bin/ruby /usr/local/lib/everfold-players.rb /home/project-mmo/data/galaxy-0.json /var/lib/jokogames-com/everfold-players.json"
    printf "*/5 * * * * project-mmo %s\n" "$everfold" > /etc/cron.d/jokogames-com-everfold
    runuser -u project-mmo -- $everfold || echo "warning: no Everfold figures for the account page" >&2
fi

# Keep the three newest releases (the live one always stays).
live=$(readlink "$APP/current")
ls -1dt /home/jokogames-com/app/releases/* | tail -n +4 | while read -r old; do
    case "$old" in
        /home/jokogames-com/app/releases/?*) [ "$old" = "$live" ] || rm -rf "$old" ;;
    esac
done
say "done"
