#!/usr/bin/env bash
# Puts jokogames.com online: packs the committed tree, sends it to the server and runs
# deploy/remote.sh there as root. Run by the CI on a version tag; works by hand from Git Bash too.
#
#   deploy/deploy.sh --host <host> --version <x.y.z> [--user root] [--key ~/.ssh/id_ed25519]
#
# SMTP_USERNAME and SMTP_PASSWORD, when set, are passed on to the server's environment file.
set -euo pipefail
cd "$(dirname "$0")/.."

host=
user=root
key="$HOME/.ssh/id_ed25519"
version=
while (($#)); do
    case "$1" in
        --host) shift; host="$1" ;;
        --user) shift; user="$1" ;;
        --key) shift; key="$1" ;;
        --version) shift; version="$1" ;;
        *) echo "unknown option: $1" >&2; exit 2 ;;
    esac
    shift
done

die() { echo "error: $*" >&2; exit 1; }
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+ ]] || die "--version must look like 1.2.3"
[[ -n "$host" ]] || die "--host is required"
[[ -f "$key" ]] || die "no SSH key at $key (--key)"

stage=$(mktemp -d)
trap 'rm -rf -- "${stage:?}"' EXIT
echo "==> packing $(git rev-parse --short HEAD) as $version"
git archive --format=tar --prefix=jokogames-com/ HEAD | tar -x -C "$stage"
(
    umask 077
    . deploy/env-line.sh
    { env_line SMTP_USERNAME "${SMTP_USERNAME:-}"; env_line SMTP_PASSWORD "${SMTP_PASSWORD:-}"; } \
        > "$stage/jokogames-com/deploy/secrets.env"
)
tar -C "$stage" -czf "$stage/jokogames-com.tar.gz" jokogames-com

ssh_opts=(-i "$key" -o BatchMode=yes -o StrictHostKeyChecking=accept-new)
remote_dir="/tmp/jokogames-com-$version-$$"
echo "==> uploading to $host"
ssh "${ssh_opts[@]}" "$user@$host" "mkdir -p '$remote_dir'"
scp "${ssh_opts[@]}" "$stage/jokogames-com.tar.gz" "$user@$host:$remote_dir/"
echo "==> installing on $host"
ssh "${ssh_opts[@]}" "$user@$host" \
    "cd '$remote_dir' && tar -xzf jokogames-com.tar.gz && cd jokogames-com && sh deploy/remote.sh '$version'; status=\$?; cd / && rm -rf '$remote_dir'; exit \$status"
echo "==> https://$host/ is live at $version"
