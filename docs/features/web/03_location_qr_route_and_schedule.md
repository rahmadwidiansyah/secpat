# Web 03 — Location, QR, Route & Schedule Management

**Platform:** Web Supervisor Dashboard (`apps/dashboard/` — Vue 3 SPA + TanStack Query)  
**Feature Modules:** `src/features/buildings/`, `src/features/zones/`, `src/features/checkpoints/`, `src/features/routes/`, `src/features/schedules/`  
**Dokumen Acuan:** [PROJECT_PLAN.md](../../prd/PROJECT_PLAN.md) | [ERD](../../database/ERD.md)

---

## 1. Ringkasan & Tujuan
Memberikan antarmuka terpusat bagi supervisor untuk mengonfigurasi struktur lokasi (2–3 gedung kompleks kantor), menerbitkan/mencetak QR *checkpoint*, menyusun rute patroli **Fixed** maupun **Flexible**, serta menjadwalkan shift dan penugasan satpam individu.

---

## 2. Alur Pengguna
1. **Master Gedung, Zona & Checkpoint (`buildings`, `zones`, `checkpoints`)**
   - CRUD gedung dan zona (lantai/area).
   - CRUD checkpoint: kode, nama, deskripsi lokasi, koordinat opsional + radius GPS (untuk titik outdoor), toggle **Wajib Foto (`requires_photo`)**, serta manajemen **Checklist Item** (`item_key`, `label`, `is_required`, `sort_order`).
2. **Manajemen QR Code (`checkpoints`)**
   - Tombol **Terbitkan QR Baru** untuk checkpoint terkait (menghasilkan QR bertanda tangan digital dari backend) dengan pratinjau & unduh siap cetak (PNG/PDF stiker).
   - Tombol **Revoke / Rotasi QR** untuk mengganti QR rusak tanpa menghapus riwayat versi lama.
3. **Builder Rute Patroli (`routes`)**
   - Pilih `sequence_mode`: **Fixed** (urutan *drag-and-drop* / `sequence_order` mengikat) atau **Flexible** (urutan bebas).
   - Tambah/hapus checkpoint ke rute, atur `is_required`, override `photo_required`, `minimum_dwell_seconds`, serta rentang **`selfie_min` – `selfie_max`**.
   - Peringatan jelas bahwa perubahan rute menaikkan versi rute dan hanya berlaku untuk sesi patroli baru.
4. **Shift & Penjadwalan (`schedules`)**
   - Kelola master `shifts` (jam mulai, selesai, lintas tengah malam).
   - Buat jadwal per tanggal (`patrol_schedules`), tentukan jendela waktu, toleransi keterlambatan, dan tugaskan satpam individu ke rute tertentu (`schedule_assignments` + `expected_patrol_count`).

---

## 3. Acceptance Criteria
- [ ] Supervisor dapat mengelola gedung → zona → checkpoint beserta setting `requires_photo` dan item checklist-nya.
- [ ] QR Code bertanda tangan dapat diterbitkan, diunduh untuk dicetak, dan dirotasi versinya.
- [ ] Rute mendukung mode `fixed` dan `flexible` serta konfigurasi jumlah *random selfie*.
- [ ] Penjadwalan mencegah 1 satpam ditugaskan ganda pada jadwal yang sama (`UNIQUE(schedule_id, guard_user_id)`).
