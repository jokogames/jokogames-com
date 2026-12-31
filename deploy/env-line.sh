# Sourced by deploy.sh and remote.sh.
# env_line KEY VALUE: prints KEY="VALUE" with \ " $ and ` escaped, which sh and systemd's
# EnvironmentFile read back alike: a password may hold any character (checked by test-env-line.sh).
env_line() { printf '%s="%s"\n' "$1" "$(printf '%s' "$2" | LC_ALL=C sed 's/[\\"$`]/\\&/g')"; }
