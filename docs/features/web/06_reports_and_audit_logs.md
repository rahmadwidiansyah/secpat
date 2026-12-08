# Web 06 — Operational Reports & Audit Logs

**Platform:** Web Supervisor Dashboard (`apps/dashboard/` — Vue 3 SPA + TanStack Query)  
**Feature Modules:** `src/features/reports/`, `src/features/audit-logs/`  
**Dokumen Acuan:** [PROJECT_PLAN.md](../../prd/PROJECT_PLAN.md) | [ERD](../../database/ERD.md)

---

## 1. Ringkasan & Tujuan
Menyediakan rekapitulasi operasional patroli dan insiden untuk evaluasi manajerial serta tampilan *audit log* *read-only* guna menelusuri seluruh perubahan penting dan anomali sistem.

---

## 2. Alur Pengguna
1. **Rekapitulasi & Laporan Operasional (`features/reports`)**
   - Filter periode (harian, mingguan, bulanan), gedung, rute, dan satpam.
   - Menampilkan metrik:
     - Tingkat kepatuhan penyelesaian jadwal & jumlah putaran patroli.
     - Persentase kunjungan *checkpoint* vs titik terlewat/pelanggaran urutan.
     - Ringkasan jumlah insiden per kategori dan prioritas serta rata-rata waktu penyelesaian.
   - Ekspor ringkasan tabel/rekap operasional sesuai kebutuhan arsip supervisor.
2. **Audit Log Sistem (`features/audit-logs`)**
   - Tabel *read-only* (tanpa tombol edit/hapus) yang menampilkan `created_at`, `actor`, `device`, `action`, `subject_type`, `subject_id`, `ip_address`, serta diff `before_values` vs `after_values`.
   - Filter cepat untuk kejadian sensitif: pencabutan perangkat, perubahan jadwal/penugasan, perubahan prioritas/status insiden, penerbitan PDF, dan anomali sinkronisasi (`EVENT_ID_PAYLOAD_MISMATCH` atau deviasi waktu perangkat).

---

## 3. Aturan Bisnis & Privasi
- Seluruh tampilan di modul ini bersifat **read-only**.
- Data yang ditampilkan pada JSON diff audit dipastikan tidak pernah mengandung password, bearer token, kunci QR, atau data biometrik.

---

## 4. Acceptance Criteria
- [ ] Supervisor dapat memfilter rekap kepatuhan patroli per satpam, per rute, dan per rentang tanggal.
- [ ] Audit log bersifat *read-only* dan menampilkan perubahan sebelum/sesudah secara terstruktur.
- [ ] Anomali sinkronisasi dan aksi pencabutan perangkat mudah difilter untuk keperluan investigasi.
