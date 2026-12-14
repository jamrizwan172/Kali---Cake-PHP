#!/bin/sh
set -eu

if [ -z "${SECURITY_SALT:-}" ]; then
  echo "[entrypoint] ERROR: SECURITY_SALT is not set. Generate one with: openssl rand -hex 32" >&2
  exit 1
fi

DB_PATH="${DB_PATH:-/var/www/data/student_management.sqlite}"
DB_DIR="$(dirname "$DB_PATH")"
mkdir -p "$DB_DIR"

# First start only: create the database from schema.sql (includes 2 sample students)
if [ ! -f "$DB_PATH" ]; then
  echo "[entrypoint] Creating new SQLite database at $DB_PATH"
  sqlite3 "$DB_PATH" < /usr/local/share/student-management/schema.sql
fi

chown -R www-data:www-data "$DB_DIR" /var/www/html/tmp /var/www/html/logs
exec "$@"
