# Backend 06 — Audit Log, Integrity & UU PDP Compliance

**Platform:** Backend API (`apps/server/` — Laravel 13 + PostgreSQL)  
**Domain Modules:** `app/Observers/`, `app/Support/`, `app/Domain/Biometric/`  
**Dokumen Acuan:** [PROJECT_PLAN.md](../../prd/PROJECT_PLAN.md) | [01 — Fondasi Database](../../database/01_DATABASE_FOUNDATION_PLAN.md) | [02 — Event Model](../../architecture/02_EVENT_IDENTITY_AND_EVENT_MODEL_PLAN.md)

---

## 1. Ringkasan & Tujuan
Menjamin integritas histori operasional (*append-only* audit), mendeteksi anomali perangkat/waktu, melindungi privasi data biometrik serta foto bukti sesuai **UU No. 27 Tahun 2022 (UU PDP)**, dan menjaga batas keamanan API.

---

## 2. Aturan Bisnis & Kepatuhan
1. **Append-Only History (`audit_logs` & `patrol_events`):**
   - Tidak ada operasi `UPDATE` atau `DELETE` dari aplikasi operasional terhadap baris `patrol_events`, `incident_actions`, maupun `audit_logs`.
   - Perubahan sensitif yang wajib diaudit: registrasi/pencabutan perangkat, perubahan jadwal & penugasan, perubahan prioritas/status insiden, penerbitan dokumen PDF, koreksi event patroli, dan anomali sinkronisasi.
   - `before_values` / `after_values` (`JSONB`) **dilarang** berisi password, bearer token, `fcm_token`, QR private key, atau data biometrik.
2. **Deteksi Anomali Integritas:**
   - Membandingkan `occurred_at_device` dengan `received_at_server`: jika selisih melebihi ambang batas kewajaran, server memberi flag peringatan (`validation_status = 'warning'`) tanpa membuang data.
   - Menandai perangkat apabila terjadi `EVENT_ID_PAYLOAD_MISMATCH`, lompatan `local_sequence` tak wajar, atau sinyal `is_mock_location_reported = true`.
3. **Privasi Biometrik & Foto Selfie (UU PDP):**
   - *Face template/embedding* tidak disimpan di PostgreSQL atau S3.
   - Foto `random_selfie` yang diunggah ke S3 privat hanya dapat diakses melalui *presigned URL* berumur pendek oleh pengguna berwenang (`supervisor`) dan tunduk pada jadwal retensi data.
4. **Hardening API & Retensi:**
   - *Rate limiting* ketat pada endpoint `/auth/login`, `/sync/push`, dan `/media/upload-sessions`.
   - Kebijakan `ON DELETE RESTRICT` pada seluruh relasi historis; master data hanya dinonaktifkan via `is_active = false`.

---

## 3. Komponen Kode, Tabel & Endpoint
- **Support & Observers:** `app/Observers/`, `app/Support/Clock/`, `app/Http/Middleware/`.
- **Tabel PostgreSQL:** `audit_logs`, `sync_receipts`, `patrol_events`, `face_verifications`, `media_assets`.
- **Endpoint API:** `GET /api/v1/admin/audit-logs` (filter by actor, subject_type, tanggal, action; read-only).

---

## 4. Acceptance Criteria
- [ ] Tidak ada endpoint API maupun UI admin yang dapat mengedit atau menghapus baris `audit_logs` atau `patrol_events`.
- [ ] Payload JSON di `audit_logs` teruji bebas dari password, token, dan secret.
- [ ] Manipulasi jam perangkat tetap menyimpan kronologi asli sekaligus menandai selisih waktu terhadap jam server.
- [ ] URL S3 untuk foto bukti (`checkpoint_photo` dan `random_selfie`) bersifat sementara (*presigned*) dan membutuhkan otorisasi role.
