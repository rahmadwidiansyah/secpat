# Web 04 — Duty & Patrol Monitoring

**Platform:** Web Supervisor Dashboard (`apps/dashboard/` — Vue 3 SPA + TanStack Query)  
**Feature Modules:** `src/features/duty-monitoring/`, `src/features/patrol-monitoring/`, `src/features/evidence/`  
**Dokumen Acuan:** [PROJECT_PLAN.md](../../prd/PROJECT_PLAN.md) | [02 — Event Model](../../architecture/02_EVENT_IDENTITY_AND_EVENT_MODEL_PLAN.md)

---

## 1. Ringkasan & Tujuan
Menyediakan pemantauan *duty session* dan histori/progres seluruh sesi patroli secara detail—termasuk titik yang belum dikunjungi, pelanggaran urutan rute, foto lokasi (`checkpoint_photo`), **foto `random_selfie`**, metadata GPS, selisih waktu device vs server, dan hasil verifikasi wajah lokal.

---

## 2. Alur Pengguna
1. **Duty Monitoring (`features/duty-monitoring`)**
   - Tabel daftar shift aktif & selesai: nama satpam, jadwal, jam `check_in_device` vs `check_in_server`, jam `check_out`, perangkat yang dipakai, dan status (`active`, `completed`, `exception`).
   - Menandai satpam dengan status `active` sebagai petugas yang aktif menerima broadcast `URGENT` (termasuk saat istirahat shift).
2. **Patrol Monitoring (`features/patrol-monitoring`)**
   - Filter berdasarkan tanggal, satpam, rute, atau status (`in_progress`, `completed`, `incomplete`, `review_required`).
   - Detail satu sesi patroli menampilkan:
     - Daftar `patrol_session_checkpoints` sesuai *snapshot* saat sesi dimulai (`pending`, `visited`, `skipped`, `exception`).
     - Timeline *append-only* `patrol_events` lengkap dengan waktu kejadian di HP (`occurred_at_device`) vs waktu diterima server (`received_at_server`) sehingga aktivitas yang baru tersinkron dari mode offline terlihat transparan.
     - Hasil `patrol_checklist_results` (`pass`, `fail`, `not_applicable` + catatan).
3. **Inspeksi Bukti Foto & Verifikasi Wajah (`features/evidence`)**
   - Menampilkan galeri foto **`checkpoint_photo`** dan **`random_selfie`** (diambil via *presigned URL* sementara).
   - Setiap foto menampilkan metadata: koordinat GPS + akurasi meter, `captured_at_device`, `received_at_server`, dan `sha256`.
   - Bagian verifikasi wajah menampilkan hasil LiteRT (`passed`, `failed`, `manual_review`), hasil *liveness*, versi model, serta foto `random_selfie` terkait untuk pemeriksaan visual supervisor apabila hasil perlu tinjauan manual.

---

## 3. Acceptance Criteria
- [ ] Supervisor dapat melihat checkpoint mana yang belum dikunjungi, dilewati beralasan, atau melanggar urutan *fixed route*.
- [ ] Timeline sesi menampilkan perbandingan waktu perangkat dan waktu server untuk aktivitas yang disinkronkan dari kondisi *offline*.
- [ ] Supervisor dapat menginspeksi foto `checkpoint_photo` maupun foto `random_selfie` beserta metadata GPS dan hasil verifikasi wajahnya.
- [ ] Foto bukti dengan status verifikasi `failed` / `manual_review` tersorot agar mudah ditinjau supervisor.
