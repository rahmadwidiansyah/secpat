# Backend 04 — Sync Ingestion & Media Upload Pipeline

**Platform:** Backend API (`apps/server/` — Laravel 13 + PostgreSQL + Private S3 Object Storage)  
**Domain Modules:** `app/Domain/Sync/`, `app/Domain/Evidence/`, `app/Domain/Biometric/`  
**Dokumen Acuan:** [02 — Event Model](../../architecture/02_EVENT_IDENTITY_AND_EVENT_MODEL_PLAN.md) | [03 — Sync Protocol](../../api/03_SYNC_PROTOCOL_SPECIFICATION.md)

---

## 1. Ringkasan & Tujuan
Menyediakan *bootstrap* awal, ingestion event *idempotent* (`POST /api/v1/sync/push`), *change feed* monotonik (`GET /api/v1/sync/pull`), dan pipeline upload foto bukti (`checkpoint_photo`, **`random_selfie`**, `incident_photo`, `resolution_photo`) secara terpisah dari metadata JSON ke *private object storage*.

---

## 2. Aturan Bisnis & Validasi
1. **Bootstrap (`GET /api/v1/bootstrap`):**
   - Mengembalikan profil, *offline lease* bertanda tangan, jadwal aktif, lokasi, rute, *public QR keys*, kategori/prioritas insiden, dan `initial_change_cursor`.
2. **Idempotent Push Ingestion (`POST /api/v1/sync/push`):**
   - Menerima batch maksimal 50–100 event (maks. 1 MB JSON, tanpa foto base64).
   - Memeriksa token, `device_id`, `installation_id`, dan memproses **per event** dalam transaksi database:
     - `event_id` sama + `payload_hash` sama → catat/balas `duplicate` (idempotent).
     - `event_id` sama + `payload_hash` berbeda → tolak `EVENT_ID_PAYLOAD_MISMATCH` dan tulis `audit_logs` keamanan.
     - `(device_id, local_sequence)` duplikat untuk `event_id` berbeda → tolak `INVALID_SEQUENCE`.
   - Memvalidasi QR signature, keanggotaan snapshot rute, waktu perangkat vs server (`occurred_at` vs `server_received_at`), dan memperbarui proyeksi tabel operasional.
3. **Monotonic Cursor Pull (`GET /api/v1/sync/pull?cursor=...`):**
   - Membaca dari tabel `sync_changes` dengan `cursor` (`BIGINT IDENTITY`) yang lebih besar dari cursor perangkat, dibatasi sesuai hak akses user (`guard_user_id`), serta menyertakan `next_cursor` dan `has_more`.
   - Jika cursor sudah kadaluwarsa di luar retensi *change feed*, kembalikan `CURSOR_EXPIRED`.
4. **Media Pipeline (Termasuk Foto Random Selfie):**
   - `POST /api/v1/media/upload-sessions`: memvalidasi MIME whitelist (`image/jpeg`, `image/png`, `application/pdf`), ukuran file, `sha256`, dan `media_role` (`checkpoint_photo`, `random_selfie`, `incident_photo`, `resolution_photo`), lalu mengembalikan *presigned PUT URL* S3 berumur pendek dan `upload_id`.
   - `POST /api/v1/media/{upload_id}/complete`: memverifikasi file fisik di S3 (ukuran & `sha256`), mengubah `storage_status = 'stored'`, dan menghubungkannya ke `patrol_event_media` / `incident_attachments` / `incident_action_media`.
   - Akses foto oleh dashboard atau mobile hanya melalui endpoint terotorisasi / *presigned GET URL* berumur pendek (bukan URL bucket publik).
5. **Biometric Verification Ingestion (`face_verifications`):**
   - Event `face.verification_completed` / `face.verification_failed` menyimpan metadata (`result`, `liveness_result`, `model_version`, `threshold_profile`, `performed_at_device`) ke `face_verifications`, **sementara bukti foto selfie fisiknya masuk melalui `media_assets` (`media_role = 'random_selfie'`)**. Tidak ada *embedding* wajah yang diterima atau disimpan di PostgreSQL.

---

## 3. Komponen Kode, Tabel & Endpoint
- **Domain & HTTP:** `app/Domain/Sync/`, `app/Domain/Evidence/`, `app/Domain/Biometric/`, `app/Support/Idempotency/`.
- **Tabel PostgreSQL:** `sync_receipts`, `sync_changes`, `device_sync_cursors`, `media_assets`, `patrol_event_media`, `incident_attachments`, `incident_action_media`, `face_verifications`.
- **Endpoint API:** `GET /api/v1/bootstrap`, `POST /api/v1/sync/push`, `GET /api/v1/sync/pull`, `GET /api/v1/sync/status`, `POST /api/v1/media/upload-sessions`, `POST /api/v1/media/{upload_id}/complete`, `GET /api/v1/evidences/{id}/download`.

---

## 4. Acceptance Criteria
- [ ] Pengiriman ulang batch/event dengan `event_id` dan `payload_hash` sama mengembalikan `duplicate` tanpa membuat baris ganda.
- [ ] `event_id` sama dengan `payload_hash` berbeda ditolak (`EVENT_ID_PAYLOAD_MISMATCH`) dan tercatat di `audit_logs`.
- [ ] `/media/{upload_id}/complete` menolak file (`quarantined`/`rejected`) jika hash SHA-256 atau ukuran di S3 tidak cocok.
- [ ] Foto `random_selfie` tersimpan aman di S3 privat dan tertaut ke `patrol_event_media`, sementara tabel `face_verifications` tetap bebas dari *face embedding*.
