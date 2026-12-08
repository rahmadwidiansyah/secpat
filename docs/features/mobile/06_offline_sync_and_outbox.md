# Mobile 06 — Offline Sync Engine, Outbox & Media Queue

**Platform:** Android App (`apps/mobile/` — Drift + SQLCipher + Dio + WorkManager)  
**Modul Terkait:** `core/database/`, `core/sync/`, `core/network/`, `core/background/`  
**Dokumen Acuan:** [02 — Event Model](../../architecture/02_EVENT_IDENTITY_AND_EVENT_MODEL_PLAN.md) | [03 — Sync Protocol](../../api/03_SYNC_PROTOCOL_SPECIFICATION.md)

---

## 1. Ringkasan & Tujuan
Menjamin seluruh aktivitas pada sesi yang sudah dimulai (**scan QR, checklist, foto bukti, foto `random_selfie`, laporan insiden, dan acknowledgement**) tersimpan lokal secara atomik dan tersinkron ke backend tanpa kehilangan atau duplikasi data meskipun jaringan terputus-putus atau aplikasi mengalami *force close*.

---

## 2. Arsitektur Sinkronisasi Lokal
1. **Atomic Write-Local-First:**
   - Setiap aksi menulis ke `local_events` + `outbox_events`/`outbox_operations` + menaikkan `next_local_sequence` dalam **satu transaksi SQLite** sebelum UI menyatakan berhasil.
   - Envelope di-kanonisasi dan dihitung SHA-256 (`payload_hash`).
2. **Single-Flight Sync Coordinator:**
   - Hanya satu eksekusi sinkronisasi yang berjalan dalam satu waktu (menggunakan lock koordinasi). Jika WorkManager, *connectivity listener*, dan aksi pengguna memicu sync bersamaan, permintaan tambahan menandai `sync_requested_again`.
3. **State Machine Outbox:**
   - `pending` → `syncing` → `synced` (server membalas `accepted` atau `duplicate`)
   - `syncing` → `retry_wait` → `syncing` (error jaringan/timeout/429/5xx, memakai *exponential backoff* + jitter)
   - `syncing` → `rejected` → `needs_review` (error validasi permanen atau konflik payload hash)

---

## 3. Urutan Prioritas Sinkronisasi
1. Cek validitas token, status device (`DEVICE_REVOKED`), dan *offline lease*.
2. Push `duty.started` / `duty.end_requested`.
3. Push `patrol.started`, event *checkpoint*, *checklist*, dan hasil `face.*`.
4. Push metadata `incident.reported` (prioritas `URGENT` didahulukan).
5. Pull `GET /api/v1/sync/pull?cursor=...` dan inbox `URGENT` aktif.
6. Upload file media melalui `outbox_uploads` (`POST /media/upload-sessions` → S3 PUT → `POST /media/{upload_id}/complete`) dengan urutan prioritas: lampiran `URGENT` → lampiran insiden lain → foto checkpoint → `random_selfie`.
7. Simpan `next_cursor` ke `sync_metadata` **hanya setelah** seluruh halaman perubahan berhasil di-commit ke Drift.

---

## 4. Pemicu Sinkronisasi (Triggers)
- **Foreground Triggers:** Saat aplikasi dibuka/resume, tepat setelah event baru masuk outbox, dan ketika `connectivity_monitor` mendeteksi internet pulih.
- **Background Trigger (WorkManager):** *Unique work* dengan constraint jaringan tersedia dan *exponential backoff* (1m → 2m → 5m → 15m → 30m).
- **Antrean Tidak Pernah Dihapus Otomatis:** Item gagal melebihi ambang tidak dihapus; status dipindah ke `needs_attention` / `needs_review` agar tidak ada data hilang diam-diam.

---

## 5. Komponen Kode, Tabel & Endpoint
- **Flutter Layer:** `core/sync/{sync_engine.dart,sync_scheduler.dart,outbox_processor.dart,pull_processor.dart,conflict_resolver.dart}`, `core/database/daos/outbox_dao.dart`, `core/background/`.
- **Tabel Lokal (Drift):** `local_events`, `outbox_events`, `outbox_uploads`, `sync_metadata`, `sync_conflicts`, `local_media_assets`.
- **Endpoint API:** `POST /api/v1/sync/push`, `GET /api/v1/sync/pull`, `POST /api/v1/media/upload-sessions`, `POST /api/v1/media/{upload_id}/complete`.

---

## 6. Penanganan Edge Case
- **Server Commit Tapi Response Hilang:** Saat retry berikutnya dengan `event_id` yang sama, server mengembalikan status `duplicate` sehingga client menandai item sebagai `synced`.
- **Cursor Kedaluwarsa (`CURSOR_EXPIRED`):** Client memicu pemulihan `/bootstrap` untuk menyegarkan master cache dan cursor tanpa menghapus `outbox_events` yang masih pending.
- **Storage Hampir Penuh:** Sebelum capture foto atau mulai menulis media besar, cek sisa ruang penyimpanan agar tidak meninggalkan event rusak.

---

## 7. Acceptance Criteria
- [ ] Crash sebelum commit SQLite tidak meninggalkan event parsial maupun lompatan `local_sequence`.
- [ ] Retry pengiriman ulang tidak pernah menghasilkan duplikasi record di server.
- [ ] File foto tetap utuh di direktori privat aplikasi sampai `/media/{upload_id}/complete` sukses terkonfirmasi.
- [ ] Pull cursor lokal tidak maju apabila penerapan batch ke Drift gagal di tengah jalan.
- [ ] Metrik status lokal (jumlah event/media pending, waktu sync terakhir, kode error terakhir) tersedia untuk tampilan status sinkronisasi.
