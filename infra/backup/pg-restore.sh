#!/usr/bin/env bash
# PostgreSQL restore from a pg-backup.sh dump.
# Usage: PGHOST=... PGPORT=... PGUSER=... PGPASSWORD=... ./pg-restore.sh <dump> <target-db>
set -euo pipefail

DUMP_FILE="${1:?usage: pg-restore.sh <dump> <target-db>}"
TARGET_DB="${2:?usage: pg-restore.sh <dump> <target-db>}"
PGHOST="${PGHOST:-127.0.0.1}"
PGPORT="${PGPORT:-5432}"
PGUSER="${PGUSER:?set PGUSER}"

if [ "$TARGET_DB" = "security_patrol" ] && [ "${ALLOW_WORKING_DB:-0}" != "1" ]; then
  echo "refusing to restore into the working database security_patrol (set ALLOW_WORKING_DB=1 to override)" >&2
  exit 1
fi

if [ -f "$DUMP_FILE.sha256" ]; then
  sha256sum --check "$DUMP_FILE.sha256"
fi

pg_restore \
  --host="$PGHOST" --port="$PGPORT" --username="$PGUSER" \
  --dbname="$TARGET_DB" --clean --if-exists --no-owner \
  "$DUMP_FILE"

echo "restored: $DUMP_FILE -> $TARGET_DB"
