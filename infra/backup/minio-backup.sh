#!/usr/bin/env bash
# MinIO/S3 bucket backup using the MinIO client.
# Setup once: mc alias set secpat http://127.0.0.1:9000 "$MINIO_ROOT_USER" "$MINIO_ROOT_PASSWORD"
# Usage: MC_ALIAS=secpat BUCKET=secpat-media DEST=/srv/backups/minio ./minio-backup.sh
set -euo pipefail

MC_ALIAS="${MC_ALIAS:?set MC_ALIAS (mc alias name)}"
BUCKET="${BUCKET:?set BUCKET}"
DEST="${DEST:?set DEST directory}"

command -v mc >/dev/null || { echo "mc (MinIO client) not found" >&2; exit 1; }
mkdir -p "$DEST/$BUCKET"

mc mirror --overwrite "$MC_ALIAS/$BUCKET" "$DEST/$BUCKET"
echo "minio backup: $MC_ALIAS/$BUCKET -> $DEST/$BUCKET"
