# Mobile 05 — Incident Reporting & Urgent Inbox

**Platform:** Android App (`apps/mobile/` — Flutter + FCM + `flutter_local_notifications` + Drift)  
**Modul Terkait:** `features/incident/`, `core/notifications/`  
**Dokumen Acuan:** [PROJECT_PLAN.md](../../prd/PROJECT_PLAN.md) | [03 — Sync Protocol](../../api/03_SYNC_PROTOCOL_SPECIFICATION.md)

---

## 1. Ringkasan & Tujuan
Memungkinkan satpam membuat laporan insiden kapan saja (baik di dalam maupun di luar sesi patroli) serta menerima, membaca, dan mengonfirmasi (*acknowledge*) laporan berprioritas **URGENT** yang disiarkan ke seluruh petugas aktif bertugas—termasuk yang sedang beristirahat dalam shift.

---

## 2. Keputusan Operasional Terkait
- **Penerima Broadcast Urgent:** Ditentukan oleh server dari daftar satpam dengan `duty_sessions` berstatus `active` **pada saat server menerima laporan**.
- **Istirahat Dalam Shift Tetap Terima:** Selama `duty_session` aktif, aplikasi tetap menampilkan notifikasi dan inbox `URGENT` meskipun satpam sedang istirahat.
- **Keterbatasan Offline:** Laporan `URGENT` yang dibuat saat offline ditandai jelas di UI sebagai **Menunggu Koneksi (Belum Terkirim)** dan menyediakan tombol **Panggilan Darurat Kantor** agar kejadian kritis tidak menunggu internet pulih.

---

## 3. Alur Pengguna
### A. Membuat Laporan Insiden (`incident.reported`)
1. Satpam membuka menu **Lapor Insiden** (dapat diakses langsung dari beranda maupun dari dalam layar patroli aktif).
2. Mengisi: judul, kategori (`cached_incident_categories`), prioritas (`INFO`, `NORMAL`, `IMPORTANT`, `URGENT`), lokasi (gedung/zona/checkpoint opsional + GPS otomatis), deskripsi, dan lampiran multi-foto dari kamera *in-app*.
3. Menyimpan laporan dalam transaksi atomik Drift (`local_incidents` + `local_media_assets` + `local_events` `incident.reported` + `outbox_operations`).
4. **Jika Online:** Metadata laporan langsung diprioritaskan untuk dikirim ke `POST /api/v1/sync/push` tanpa menunggu foto selesai diunggah; nomor resmi (`report_number`) diperbarui setelah respon server diterima.
5. **Jika Offline:** Status tampil `Menunggu Koneksi`. Khusus prioritas `URGENT`, muncul banner aksi cepat **Hubungi Nomor Darurat Kantor** (`tel:` dialer).

### B. Menerima & Mengonfirmasi Laporan Urgent (`incident.acknowledged`)
1. **Saat Online:** FCM *high-priority push* membangunkan notifikasi lokal (`flutter_local_notifications`) dengan suara/alert khusus; saat dibuka, aplikasi mengambil detail resmi dari `GET /api/v1/incidents/{id}`.
2. **Saat Baru Kembali Online:** Sebelum sinkronisasi media berat, aplikasi melakukan *pull* `/api/v1/incidents/urgent` (atau via `sync/pull`) untuk menampilkan seluruh laporan `URGENT` aktif yang belum di-*acknowledge*.
3. Satpam menekan tombol **Konfirmasi Sudah Dibaca (Acknowledge)** (`POST /api/v1/incidents/{id}/acknowledge` atau masuk outbox `incident.acknowledged` jika koneksi kembali terputus).

---

## 4. Aturan Bisnis & Validasi
- Pelapor yang masih berstatus `active` pada `duty_session` tetap dapat melihat laporan miliknya di daftar insiden tanpa menimbulkan duplikasi notifikasi yang mengganggu.
- *Acknowledgement* hanya menandakan petugas telah membaca/mengetahui kejadian dan **tidak mengubah** status penyelesaian insiden (`submitted` → `verified` → `in_progress` → `resolved` → `closed`).
- Prioritas atau status yang diubah supervisor di server bersifat *authoritative* dan otomatis memperbarui tampilan lokal saat *pull sync*.

---

## 5. Komponen Kode, Tabel & Endpoint
- **Flutter Layer:** `features/incident/`, `core/notifications/`.
- **Tabel Lokal (Drift):** `cached_incident_categories`, `cached_incident_priorities`, `local_incidents`, `inbox_incidents`, `inbox_recipients`, `cached_urgent_incidents`, `local_media_assets`.
- **Endpoint API:** `POST /api/v1/incidents`, `GET /api/v1/incidents/urgent`, `GET /api/v1/incidents/{id}`, `POST /api/v1/incidents/{id}/acknowledge`.
- **Event Catalogue:** `incident.reported`, `incident.acknowledged`.

---

## 6. Penanganan Edge Case
- **FCM Tertunda / Tidak Masuk di Background Android:** Aplikasi tidak bergantung pada FCM sebagai sumber kebenaran; setiap kali aplikasi dibuka atau koneksi pulih, inbox `URGENT` tetap ditarik dari API.
- **Foto Lampiran Gagal Upload:** Laporan insiden tetap tampil di dashboard supervisor dengan penanda `evidence_pending`, sementara file foto diulang melalui antrean `outbox_uploads`.

---

## 7. Acceptance Criteria
- [ ] Satpam dapat membuat laporan insiden baik saat sedang berpatroli maupun di luar sesi patroli (selama masih dalam sesi shift aktif/terotentikasi).
- [ ] Laporan `URGENT` yang dibuat offline menampilkan status `Menunggu Koneksi` beserta tombol panggil nomor darurat.
- [ ] Metadata laporan `URGENT` dikirim lebih dulu sebelum upload file lampiran foto selesai.
- [ ] Perangkat yang sempat offline langsung menarik daftar laporan `URGENT` yang belum dibaca saat koneksi kembali aktif.
- [ ] Tombol *Acknowledge* mencatat `acknowledged_at` secara lokal dan tersinkron ke server tanpa mengubah status penyelesaian laporan.
