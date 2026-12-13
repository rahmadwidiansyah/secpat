#!/usr/bin/env bash
# PostgreSQL backup with checksum and retention.
# Connection comes from the standard libpq variables (PGHOST, PGPORT, PGUSER, PGPASSWORD).
# Usage: DB_NAME=security_patrol PGUSER=... PGPASSWORD=... ./pg-backup.sh
set -euo pipefail

DB_NAME="${DB_NAME:?set DB_NAME}"
PGHOST="${PGHOST:-127.0.0.1}"
PGPORT="${PGPORT:-5432}"
PGUSER="${PGUSER:?set PGUSER}"
BACKUP_DIR="${BACKUP_DIR:-$(pwd)/backups}"
RETENTION_DAYS="${RETENTION_DAYS:-14}"

mkdir -p "$BACKUP_DIR"
stamp="$(date -u +%Y%m%dT%H%M%SZ)"
file="$BACKUP_DIR/${DB_NAME}-${stamp}.dump"

pg_dump \
  --host="$PGHOST" --port="$PGPORT" --username="$PGUSER" \
  --dbname="$DB_NAME" --format=custom --no-owner \
  --file="$file"

sha256sum "$file" > "$file.sha256"

find "$BACKUP_DIR" -name "${DB_NAME}-*.dump*" -mtime +"$RETENTION_DAYS" -delete

echo "backup: $file"
