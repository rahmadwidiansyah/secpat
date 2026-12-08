# Mobile 02 — Duty Shift & Schedule Management

**Platform:** Android App (`apps/mobile/` — Flutter + Riverpod + Drift)  
**Modul Terkait:** `features/duty/`, `features/schedule/`, `features/dashboard/`  
**Dokumen Acuan:** [PROJECT_PLAN.md](../../prd/PROJECT_PLAN.md) | [02 — Event Model](../../architecture/02_EVENT_IDENTITY_AND_EVENT_MODEL_PLAN.md)

---

## 1. Ringkasan & Tujuan
Menyediakan tampilan jadwal tugas pribadi satpam dan mengelola siklus **Duty Session** (*check-in* shift dan *check-out* shift) sebagai penanda resmi bahwa petugas sedang aktif bertugas (*on-duty*).

---

## 2. Keputusan Operasional Terkait
- **Duty Session vs Patrol Session:** Satu `duty_session` merepresentasikan kehadiran 1 shift dan dapat menampung beberapa `patrol_session`.
- **Mulai Shift Wajib Online:** Check-in (`POST /api/v1/duty-sessions/start`) dijalankan saat koneksi tersedia agar server mencatat status aktif secara real-time untuk kelayakan penerima broadcast `URGENT`.
- **Status Saat Istirahat:** Selama `duty_session` berstatus `active` (termasuk ketika satpam sedang istirahat di dalam shift), perangkat tetap terhitung aktif dan **tetap menerima broadcast laporan `URGENT`**.

---

## 3. Alur Pengguna
1. **Lihat Jadwal (`features/schedule`)**
   - Satpam membuka dashboard aplikasi dan melihat daftar jadwal (`cached_patrol_schedules` & `cached_schedule_assignments`) beserta jam mulai, batas akhir, rute yang ditugaskan (`Fixed`/`Flexible`), dan target jumlah putaran (`expected_patrol_count` / `repeat_count`).
2. **Check-In Shift (`duty.started`)**
   - Aplikasi memvalidasi rentang waktu *check-in* (`check_in_opens_at` / `early_start_minutes`, `late_grace_minutes`) dan memastikan perangkat terhubung ke internet.
   - Mengambil koordinat GPS awal (opsional jika indoor tidak tersedia) lalu memanggil `POST /api/v1/duty-sessions/start`.
   - Menyimpan `local_duty_sessions` (`status: active`) dan mencatat event `duty.started` ke `local_events` + `outbox_operations` dalam satu transaksi Drift.
3. **Monitoring Status Shift Aktif (`features/dashboard`)**
   - Selama shift aktif, layar utama menampilkan badge **Sedang Bertugas (On-Duty)**, daftar putaran patroli yang sudah/belum dijalankan, status antrean sync, dan akses cepat ke laporan insiden.
4. **Check-Out Shift (`duty.end_requested`)**
   - Satpam menekan **Akhiri Shift** setelah seluruh patroli selesai (atau dengan alasan pengecualian jika ada putaran belum tuntas).
   - Mencatat event `duty.end_requested` lokal dan memanggil `POST /api/v1/duty-sessions/{id}/end` (atau masuk antrean outbox jika koneksi terputus sesaat sebelum check-out).

---

## 4. Aturan Bisnis & Validasi
- Maksimal hanya **1 `duty_session` aktif** per satpam pada satu waktu.
- Tidak boleh melakukan *check-out* jika masih ada `patrol_session` berstatus `in_progress` (harus diselesaikan atau dibatalkan beralasan terlebih dahulu).
- Perubahan jadwal oleh supervisor ditarik melalui `GET /api/v1/sync/pull` dan memperbarui tampilan jadwal lokal.

---

## 5. Komponen Kode, Tabel & Endpoint
- **Flutter Layer:** `features/schedule/`, `features/duty/`, `features/dashboard/`.
- **Tabel Lokal (Drift):** `cached_shifts`, `cached_patrol_schedules`, `cached_schedule_assignments`, `local_duty_sessions`, `local_events`, `outbox_operations`.
- **Endpoint API:** `GET /api/v1/schedules`, `POST /api/v1/duty-sessions/start`, `POST /api/v1/duty-sessions/{id}/end`.
- **Event Catalogue:** `duty.started`, `duty.end_requested`, `duty.ended`, `duty.end_conflict_detected`.

---

## 6. Penanganan Edge Case
- **Internet Mati Saat Hendak Check-In:** Tombol check-in menampilkan status tidak dapat memulai shift tanpa koneksi dan menyarankan pindah ke area berjaringan.
- **Konflik Shift Aktif (`duty.end_conflict_detected`):** Jika terdeteksi sesi aktif ganda saat sinkronisasi, aplikasi menampilkan status perlu peninjauan supervisor tanpa menghapus histori patroli yang sudah terekam.

---

## 7. Acceptance Criteria
- [ ] Satpam dapat melihat detail jadwal shift, rute, dan target jumlah putaran patrolinya.
- [ ] Check-in shift gagal apabila perangkat dalam kondisi *offline* atau di luar jendela waktu jadwal tanpa izin.
- [ ] Check-out ditolak secara lokal jika masih terdapat `patrol_session` yang berstatus `in_progress`.
- [ ] Selama `duty_session` aktif (termasuk saat tidak berpatroli/istirahat), indikator *on-duty* tetap aktif.
