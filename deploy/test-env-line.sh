#!/bin/sh
# Checks that a value full of special characters comes back intact from an environment file, read by
# sh and, where there is one (the CI), by systemd. Run by the CI; needs no server.
set -eu
cd "$(dirname "$0")"
. ./env-line.sh
value=' a"b\c$HOME`id`'\''d!#%&*;|<>(){}[]~^=+,.:/?@ \\ $$ é€ \n\" '
file=$(mktemp); trap 'rm -f "$file"' EXIT
env_line SMTP_PASSWORD "$value" > "$file"
[ "$(. "$file"; printf '%s_' "$SMTP_PASSWORD")" = "${value}_" ] || { echo "sh reads another value" >&2; exit 1; }
echo "sh: ok"
if [ -d /run/systemd/system ]; then
    got=$(sudo systemd-run --quiet --wait --pipe -p EnvironmentFile="$file" /bin/sh -c 'printf "%s_" "$SMTP_PASSWORD"')
    [ "$got" = "${value}_" ] || { echo "systemd reads another value: $got" >&2; exit 1; }
    echo "systemd: ok"
fi
