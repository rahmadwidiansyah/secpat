# Mobile 03 — Patrol Execution, QR Scanning & Route Validation

**Platform:** Android App (`apps/mobile/` — Flutter + `mobile_scanner` + Drift)  
**Modul Terkait:** `features/patrol/`, `features/checkpoint/`, `features/checklist/`  
**Dokumen Acuan:** [PROJECT_PLAN.md](../../prd/PROJECT_PLAN.md) | [02 — Event Model](../../architecture/02_EVENT_IDENTITY_AND_EVENT_MODEL_PLAN.md)

---

## 1. Ringkasan & Tujuan
Mengatur eksekusi satu putaran patroli (`patrol_session`) dari mulai, pemindaian QR *checkpoint* bertanda tangan digital, validasi aturan **Fixed Route** vs **Flexible Route**, pengisian *checklist* kondisi titik, hingga penyelesaian dan ringkasan sesi—dengan dukungan penuh **melanjutkan sesi secara offline**.

---

## 2. Alur Pengguna & Mode Offline
1. **Memulai Sesi Patroli (`patrol.started` — Wajib Online)**
   - Satpam memilih penugasan rute pada `duty_session` yang sedang `active` dan menekan **Mulai Patroli**.
   - Server memanggil `POST /api/v1/patrol-sessions` dan mengembalikan *snapshot* titik (`patrol_session_checkpoints`) serta jadwal *random selfie* untuk sesi ini.
   - Snapshot disimpan ke `local_patrol_sessions` dan `local_patrol_session_checkpoints` di Drift.
   - **Setelah sesi dimulai (`in_progress`), seluruh aktivitas berikut dapat berjalan penuh secara offline.**
2. **Pemindaian QR Checkpoint (`mobile_scanner`)**
   - Kamera memindai QR Code statis di lokasi (`{v, site_id, checkpoint_id, key_id, signature}`).
   - Aplikasi memvalidasi tanda tangan digital secara lokal menggunakan *public key* di `cached_checkpoint_qr_keys`.
   - Aplikasi mengecek apakah `checkpoint_id` termasuk dalam `local_patrol_session_checkpoints` sesi berjalan dan menerapkan *debounce* scan berulang.
   - Mengambil koordinat GPS (`geolocator`) dan mencatat event `patrol.checkpoint_scanned` (atau `patrol.checkpoint_validation_failed` jika tidak valid).
3. **Validasi Urutan Rute**
   - **Fixed Route:** Checkpoint harus dikunjungi sesuai `planned_order`. Jika satpam memindai titik yang melompati urutan, sistem memunculkan modal wajib pilih alasan pengecualian (`patrol.checkpoint_skipped` / `patrol.exception_recorded`) sebelum lanjut.
   - **Flexible Route:** Urutan kunjungan bebas, sistem memantau progres kelengkapan seluruh checkpoint wajib (`is_required = true`).
4. **Checklist Kondisi Checkpoint (`patrol_checklist_results`)**
   - Setelah QR valid, aplikasi menampilkan daftar `cached_checkpoint_checklist_items` (`pass`, `fail`, `not_applicable` + catatan opsional) dan menyimpannya dalam event `checklist_submitted`.
5. **Dokumentasi Foto & Random Selfie**
   - Jika `photo_required = true` pada checkpoint tersebut, satpam diarahkan mengambil foto lokasi (lihat dokumen [Mobile 04](./04_evidence_and_face_verification.md)).
   - Jika titik tersebut memicu tantangan *random selfie*, alur verifikasi wajah lokal + unggah foto selfie dijalankan.
6. **Menyelesaikan Sesi Patroli (`patrol.completed`)**
   - Aplikasi memvalidasi kelengkapan checkpoint wajib (atau alasan skip yang sah), mencatat `patrol.completed` ke `local_events` & `outbox_operations`, lalu menampilkan layar ringkasan sesi (jumlah titik dikunjungi, dilewati, durasi, dan status sinkronisasi).

---

## 3. Aturan Bisnis & Validasi
- **Snapshot Immutability:** Perubahan rute oleh supervisor di tengah sesi berjalan **tidak** mengubah `local_patrol_session_checkpoints` sesi yang sedang `in_progress`.
- **Debounce Anti-Double Scan:** Jika QR yang sama dipindai ulang dalam rentang jeda toleransi (atau sudah `visited` kecuali diizinkan revisit), sistem mencegah duplikasi kunjungan atau menandai `patrol.checkpoint_revisited`.
- **Koordinat Indoor:** Jika GPS gagal mendapatkan lokasi dalam batas *timeout* di dalam gedung, koordinat disimpan `null` (dilarang membuat koordinat palsu).

---

## 4. Komponen Kode, Tabel & Endpoint
- **Flutter Layer:** `features/patrol/`, `features/checkpoint/`, `features/checklist/`, `core/location/`.
- **Tabel Lokal (Drift):** `cached_patrol_routes`, `cached_route_checkpoints`, `cached_checkpoints`, `cached_checkpoint_qr_keys`, `cached_checkpoint_checklist_items`, `local_patrol_sessions`, `local_patrol_session_checkpoints`, `local_checklist_results`, `local_events`.
- **Endpoint API:** `POST /api/v1/patrol-sessions`, `GET /api/v1/patrol-sessions/{id}`, `POST /api/v1/patrol-sessions/{id}/events`, `POST /api/v1/patrol-sessions/{id}/complete`, `POST /api/v1/sync/push`.
- **Event Catalogue:** `patrol.started`, `patrol.checkpoint_scanned`, `patrol.checkpoint_validation_failed`, `patrol.checkpoint_skipped`, `patrol.checkpoint_revisited`, `patrol.exception_recorded`, `patrol.completed`, `patrol.cancelled`.

---

## 5. Penanganan Edge Case
- **QR Rusak / Tidak Terbaca:** Sediakan alur `patrol.exception_recorded` dengan foto kondisi QR + alasan agar satpam tidak terjebak di lapangan, dan ditandai untuk verifikasi supervisor.
- **QR Milik Checkpoint Lain / Palsu:** Signature invalid atau `checkpoint_id` tidak ada dalam snapshot rute akan ditolak dengan pesan jelas dan dicatat ke `patrol.checkpoint_validation_failed`.

---

## 6. Acceptance Criteria
- [ ] Validasi signature QR berjalan tanpa koneksi internet menggunakan `cached_checkpoint_qr_keys`.
- [ ] *Fixed route* mewajibkan alasan pengecualian ketika urutan dilewati dan menandai pelanggaran untuk supervisor.
- [ ] *Flexible route* mengizinkan urutan bebas namun memblokir penyelesaian jika checkpoint wajib belum berstatus `visited` atau `skipped` beralasan.
- [ ] Seluruh aktivitas scan, checklist, dan penyelesaian tersimpan dalam transaksi SQLite atomik saat *offline*.
