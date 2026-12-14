#!/usr/bin/env bash
# Consistent backup of the SQLite database from the running container.
set -Eeuo pipefail
OUT="${1:-./student_management-$(date +%F-%H%M).sqlite}"
docker exec student-management sqlite3 /var/www/data/student_management.sqlite ".backup /tmp/backup.sqlite"
docker cp student-management:/tmp/backup.sqlite "$OUT"
docker exec student-management rm -f /tmp/backup.sqlite
echo "Backup written to $OUT"
