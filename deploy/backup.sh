#!/bin/sh
# Daily copy of the jokogames.com databases, consistent even while the site runs; 14 days kept.
# Installed by deploy/remote.sh as /home/jokogames-com/backup.sh, run by /etc/cron.d/jokogames-com.
set -eu
day=$(date +%Y-%m-%d)
mkdir -p "/home/jokogames-com/backups/$day"
for db in /home/jokogames-com/app/shared/storage/*.sqlite3; do
    sqlite3 "$db" ".backup '/home/jokogames-com/backups/$day/$(basename "$db")'"
done
find /home/jokogames-com/backups -mindepth 1 -maxdepth 1 -type d -mtime +14 -exec rm -rf {} +
