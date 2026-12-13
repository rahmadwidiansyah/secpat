#!/usr/bin/env bash
# Restore a MinIO/S3 bucket from a minio-backup.sh copy.
# Usage: MC_ALIAS=secpat BUCKET=secpat-media SRC=/srv/backups/minio ./minio-restore.sh
set -euo pipefail

MC_ALIAS="${MC_ALIAS:?set MC_ALIAS (mc alias name)}"
BUCKET="${BUCKET:?set BUCKET}"
SRC="${SRC:?set SRC directory}"

command -v mc >/dev/null || { echo "mc (MinIO client) not found" >&2; exit 1; }
[ -d "$SRC/$BUCKET" ] || { echo "missing backup directory $SRC/$BUCKET" >&2; exit 1; }

mc mb --ignore-existing "$MC_ALIAS/$BUCKET"
mc mirror --overwrite "$SRC/$BUCKET" "$MC_ALIAS/$BUCKET"
echo "minio restore: $SRC/$BUCKET -> $MC_ALIAS/$BUCKET"
