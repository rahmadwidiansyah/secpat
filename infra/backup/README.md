# Backup & Restore

Script backup untuk PostgreSQL dan bucket MinIO/S3. Database kerja tidak boleh dipakai untuk drill.

## Persyaratan

- `pg_dump`, `pg_restore`, `psql` **seversi dengan server** (PostgreSQL 16). Drill menemukan bahwa client yang lebih baru menghasilkan format arsip yang tidak bisa dibaca `pg_restore` versi server.
- `mc` (MinIO client) untuk backup objek.

## PostgreSQL

```bash
# Backup (koneksi dari variabel libpq standar)
DB_NAME=security_patrol PGHOST=127.0.0.1 PGPORT=5433 PGUSER=security_patrol PGPASSWORD=... \
  BACKUP_DIR=/srv/backups/postgres RETENTION_DAYS=14 ./pg-backup.sh

# Restore ke database tujuan
PGHOST=127.0.0.1 PGPORT=5433 PGUSER=security_patrol PGPASSWORD=... \
  ./pg-restore.sh /srv/backups/postgres/security_patrol-20261209T073500Z.dump security_patrol_restore
```

- `pg-backup.sh` menulis dump format custom, membuat `.sha256`, dan menghapus file lebih tua dari `RETENTION_DAYS`.
- `pg-restore.sh` memverifikasi checksum lebih dulu dan **menolak** target `security_patrol` kecuali `ALLOW_WORKING_DB=1`.
- Jadwalkan lewat cron, misalnya setiap hari 02:00, lalu kirim hasilnya ke monitoring.

## MinIO / S3

```bash
mc alias set secpat http://127.0.0.1:9000 "$MINIO_ROOT_USER" "$MINIO_ROOT_PASSWORD"

MC_ALIAS=secpat BUCKET=secpat-media DEST=/srv/backups/minio ./minio-backup.sh
MC_ALIAS=secpat BUCKET=secpat-media SRC=/srv/backups/minio ./minio-restore.sh
```

`minio-backup.sh` memakai `mc mirror --overwrite`; `minio-restore.sh` membuat bucket bila belum ada lalu mengembalikan isinya.

## Drill yang sudah dijalankan (2026-12-09)

- Sumber: `security_patrol_e2e` (database terisolasi).
- Tujuan: `security_patrol_restore_check` (dibuat lalu dihapus).
- Hasil: `users 2/2`, `patrol_sessions 1/1`, `incidents 1/1`, `media_assets 5/5`.
- Guard: restore ke `security_patrol` ditolak.
- Database kerja tidak disentuh.
- MinIO belum didrill karena `mc` dan data bucket belum tersedia di lingkungan ini.
