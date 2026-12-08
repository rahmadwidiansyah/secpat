# Backend 05 — Incident Broadcast, Workflow & PDF Generation

**Platform:** Backend API & Worker (`apps/server/` — Laravel 13 + Database Queue + FCM + PDF Generator)  
**Domain Modules:** `app/Domain/Incident/`, `app/Domain/Reporting/`  
**Dokumen Acuan:** [PROJECT_PLAN.md](../../prd/PROJECT_PLAN.md) | [ERD](../../database/ERD.md) | [03 — Sync Protocol](../../api/03_SYNC_PROTOCOL_SPECIFICATION.md)

---

## 1. Ringkasan & Tujuan
Mengelola seluruh siklus laporan insiden, penentuan kategori/prioritas oleh server, pembentukan *snapshot* penerima broadcast `URGENT`, pengiriman notifikasi FCM via Queue Worker, penugasan tindak lanjut, penomoran dokumen aman secara transaksional, serta pembuatan arsip dokumen PDF berversi (*immutable*).

---

## 2. Keputusan Operasional Terkonfirmasi
- **Penerima Broadcast Urgent Saat Server Menerima Laporan:** Saat insiden berprioritas `URGENT` (`broadcast_to_on_duty = true`) disimpan di server (baik dibuat online maupun baru tersinkron dari mode offline), server mengkueri seluruh `duty_sessions` berstatus **`active` pada waktu `received_at_server`**.
- **Istirahat Tetap Terima:** Karena satpam yang sedang istirahat di dalam shift masih memiliki `duty_sessions.status = 'active'`, mereka otomatis masuk ke `incident_recipients` dan menerima push FCM serta daftar *urgent inbox*.
- **Otoritas Server:** Aplikasi mobile tidak boleh menentukan daftar penerima broadcast atau menerbitkan `report_number`.

---

## 3. Alur & Aturan Bisnis
1. **Penerbitan Nomor Laporan (`document_sequences`):**
   - Dalam transaksi database dengan *row lock* (`SELECT ... FOR UPDATE`), server mengambil dan menaikkan counter `document_sequences` (format mis. `INS/2026/12/001`) saat insiden pertama kali diterima.
2. **Broadcast Urgent (`incident_recipients` + Queue + FCM):**
   - Server membuat baris `incident_recipients` (`UNIQUE(incident_id, user_id)`) untuk seluruh satpam dengan `duty_sessions.status = 'active'`.
   - Menambahkan job ke Laravel Database Queue untuk mengirim FCM *high-priority* ke `devices.fcm_token` aktif masing-masing penerima dan mencatat `notification_status` (`queued` → `sent` / `failed`).
   - Memasukkan perubahan ke `sync_changes` agar perangkat yang sempat offline mendapat insiden melalui `sync/pull` dan `/incidents/urgent`.
3. **Alur Status & Tindak Lanjut:**
   - Status: `submitted` → `verified` → `in_progress` → `resolved` → `closed` (plus `rejected`).
   - Supervisor diperbolehkan langsung menyelesaikan (`resolved`/`closed`) laporan baru tanpa harus melewati seluruh status perantara.
   - Perubahan prioritas oleh supervisor mewajibkan `reason` dan mencatat `incident_actions` (`priority_changed`) + `audit_logs`.
   - *Acknowledgement* satpam memperbarui `incident_recipients.acknowledged_at` secara terpisah dan tidak mengubah `incidents.status`.
4. **PDF Generation & Versioning (`incident_documents`):**
   - Ketika supervisor memicu pembuatan dokumen (`POST /api/v1/admin/incidents/{id}/documents`), Queue Worker me-render PDF berisi: Identitas Kejadian, Deskripsi, Dokumentasi Foto (dari S3 privat), Tindak Lanjut, dan Penyelesaian.
   - File PDF diunggah ke S3 privat (`media_assets`), dihitung `sha256`, dan disimpan bersama `content_snapshot` (`JSONB`) dan `version`.
   - Jika supervisor merevisi laporan setelah PDF terbit, sistem membuat record versi baru (`version + 1`) yang menunjuk dokumen lama melalui `supersedes_document_id` (**immutable, tidak menimpa PDF lama**).

---

## 4. Komponen Kode, Tabel & Endpoint
- **Domain & Jobs:** `app/Domain/Incident/`, `app/Domain/Reporting/`, `app/Jobs/{DispatchUrgentIncidentPush,GenerateIncidentPdfJob}.php`.
- **Tabel PostgreSQL:** `incident_categories`, `incident_priorities`, `incidents`, `incident_attachments`, `incident_recipients`, `incident_assignments`, `incident_actions`, `incident_action_media`, `incident_documents`, `document_sequences`.
- **Endpoint API:**
  - Mobile & Shared: `POST /api/v1/incidents`, `GET /api/v1/incidents`, `GET /api/v1/incidents/urgent`, `GET /api/v1/incidents/{id}`, `POST /api/v1/incidents/{id}/acknowledge`
  - Supervisor Admin: `PATCH /api/v1/admin/incidents/{id}/priority`, `PATCH /api/v1/admin/incidents/{id}/status`, `POST /api/v1/admin/incidents/{id}/assignments`, `POST /api/v1/admin/incidents/{id}/actions`, `POST /api/v1/admin/incidents/{id}/documents`, `GET /api/v1/admin/documents/{id}/download`.

---

## 5. Acceptance Criteria
- [ ] Nomor laporan `INS/YYYY/MM/NNN` unik dan bebas race condition berkat *row lock* pada `document_sequences`.
- [ ] Laporan `URGENT` otomatis mencatat semua `duty_sessions` berstatus `active` saat server menerima laporan (termasuk petugas yang sedang istirahat).
- [ ] *Acknowledgement* oleh satpam tidak mengubah `incidents.status`.
- [ ] PDF versi baru (`version = 2`) tidak pernah menimpa atau menghapus PDF `version = 1`.
