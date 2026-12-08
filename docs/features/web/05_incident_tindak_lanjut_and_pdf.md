# Web 05 — Incident Triage, Follow-Up & PDF Versioning

**Platform:** Web Supervisor Dashboard (`apps/dashboard/` — Vue 3 SPA + TanStack Query)  
**Feature Modules:** `src/features/incidents/`, `src/features/documents/`  
**Dokumen Acuan:** [PROJECT_PLAN.md](../../prd/PROJECT_PLAN.md) | [ERD](../../database/ERD.md)

---

## 1. Ringkasan & Tujuan
Menyediakan pusat kendali bagi supervisor untuk memeriksa laporan insiden baru maupun `URGENT`, memantau status *acknowledgement* tiap satpam penerima broadcast, mengubah prioritas, menugaskan tindak lanjut, menyelesaikan laporan secara langsung, serta menerbitkan dan mengunduh arsip dokumen PDF berversi.

---

## 2. Alur Pengguna
1. **Inbox & Filter Insiden (`features/incidents`)**
   - Filter berdasarkan prioritas (`URGENT`, `IMPORTANT`, `NORMAL`, `INFO`), status (`submitted`, `verified`, `in_progress`, `resolved`, `closed`, `rejected`), kategori, dan rentang tanggal.
   - Menampilkan nomor resmi (`INS/YYYY/MM/NNN`), pelapor, lokasi, waktu kejadian vs waktu terima server, dan lampiran foto.
2. **Monitoring Penerima Broadcast Urgent (`incident_recipients`)**
   - Pada laporan `URGENT`, menampilkan daftar seluruh satpam yang berstatus `active` saat server menerima laporan (termasuk yang sedang istirahat): status pengiriman FCM (`queued`/`sent`/`failed`) dan timestamp **`acknowledged_at`** per satpam.
3. **Triage, Koreksi Prioritas & Tindak Lanjut**
   - **Ubah Prioritas:** Supervisor dapat menaikkan/menurunkan prioritas dengan **alasan wajib** (`incident_actions`).
   - **Tugaskan Tindak Lanjut:** Membuat `incident_assignments` ke satpam terkait dengan catatan tugas.
   - **Catat Tindakan / Selesaikan Langsung:** Supervisor dapat menambahkan catatan tindak lanjut beserta foto bukti penyelesaian (`resolution_photo`), atau **menyelesaikan/menutup laporan langsung** tanpa harus melewati semua status perantara.
4. **Penerbitan & Riwayat Versi PDF (`features/documents`)**
   - Tombol **Generate Dokumen PDF** memicu Laravel Queue Worker membuat laporan formal terstruktur.
   - Menampilkan daftar versi PDF (`v1`, `v2`, dst.) lengkap dengan nomor dokumen, waktu terbit, pembuat, hash SHA-256, dan tombol unduh aman (*presigned URL*). Revisi pasca-penerbitan membuat versi baru tanpa menimpa dokumen lama.

---

## 3. Acceptance Criteria
- [ ] Daftar penerima broadcast `URGENT` menampilkan secara jelas satpam mana yang sudah dan belum melakukan *acknowledge*.
- [ ] Perubahan prioritas oleh supervisor ditolak form jika kolom alasan kosong.
- [ ] Supervisor dapat menyelesaikan laporan baru langsung maupun melalui penugasan tindak lanjut.
- [ ] Setiap penerbitan ulang dokumen PDF menghasilkan versi baru yang dapat diunduh tanpa menghapus versi sebelumnya.
