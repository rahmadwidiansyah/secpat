# Dashboard Operational Visibility Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Menyamakan informasi operasional di Beranda, Jadwal, Personel & Tugas, Laporan, dan Peta, dengan filter status turunan serta modal penugasan individual yang jujur terhadap hasil per petugas.

**Architecture:** Server tetap menghitung status eksekusi dari sesi duty/patroli. Dashboard hanya mengonsumsi payload turunan, menggunakan satu modul label dan satu fixture kontrak. Setiap angka dapat ditelusuri ke daftar terfilter yang sama. Tidak ada status manual baru atau overlay pelacakan langsung.

**Tech Stack:** Vue 3.5, TypeScript, Vitest, Laravel/PHP, PostgreSQL.

**Spec:** `SEC_PAT_UX_BLUEPRINT.md` bagian 5, 6, 8, dan 21.

## Global Constraints

- Jangan mengganti sistem visual glass, font, palet, atau menambah dependensi UI.
- Jangan menambah kolom status eksekusi manual.
- Status turunan tetap read-only dari server.
- Patroli individual; satu pusat supervisor.
- Tidak ada peta live, pin petugas, atau overlay insiden langsung.
- Batch penugasan bukan transaksi atomik dan tidak memiliki idempotency key.
- Q-05, Q-07, Q-10, dan Q-11 tetap pending atau menunggu verifikasi sesuai statusnya.
- Jangan menampilkan field atau endpoint additive sebagai sudah tersedia sebelum disetujui.

## Review Focus

- Angka `Terlewat` di Beranda berbeda dari `Jadwal` dan `Laporan` untuk tanggal yang sama.
- Petugas yang online tetapi belum mulai tugas ditampilkan seolah sedang bertugas.
- Satu permintaan batch gagal: modal menutup dan supervisor mengulang semua petugas.
- Modal penugasan tidak dapat dipakai pada lebar 768 px.
- Peta menampilkan pin petugas atau menyiratkan pelacakan langsung.

## Audit Snapshot

| Area | Kondisi blueprint | Bukti saat ini | Verdict |
| --- | --- | --- | --- |
| Beranda ringkasan eksekusi | Strip tujuh status dan drill-down | `OverviewController.php:61-101` tidak memiliki `assignment_summary`; `overview.ts` dan `OverviewPage.vue` hanya presence/patroli/urgent | GAP |
| Beranda KPI | `Petugas online` dan `Petugas bertugas` terpisah | `OverviewPage.vue:48-69` hanya `Satpam online` | GAP |
| Beranda label | `Beranda`, akses cepat baru, baris penugasan prioritas | `OverviewPage.vue:35,169-219` masih `Overview`, `Peta`, `Satpam Duty` | GAP |
| Ringkasan turunan | Tujuh hitungan terpisah | `AssignmentProgressService.php:58-83` menggabungkan `on_duty`+`patrolling` dan `missed`+`not_started` | GAP |
| Label turunan | `Terlewat`, `Sedang patroli` | `assignmentStatus.ts:3-11` dan service memakai `Tidak dikerjakan`, `Patroli berjalan` | GAP |
| Jadwal filter | Filter status turunan dengan query string | `ScheduleAdmin.vue:657-713` tidak memiliki filter eksekusi atau query string | GAP |
| Jadwal modal adaptif | Lembar penuh pada <=768 px | `styles.css:1043-1061` hanya mengubah padding pada <=640 px | GAP |
| Jadwal batch | Hasil per petugas, rekonsiliasi, retry selektif | `admin.ts:64-79` hanya `succeeded`/`failed`; `ScheduleAdmin.vue:556-575` menutup modal saat sebagian gagal | GAP |
| Jadwal lock | Chip kunci dan field read-only | `ScheduleAdmin.vue:436-438,779-790` menyembunyikan tombol edit tanpa chip/read-only | GAP |
| Jadwal terbit | Konfirmasi dan dampak | `ScheduleAdmin.vue:366-379` menerbitkan langsung | GAP |
| Jadwal target | Validasi 1 sampai 50 | `scheduleRoutes.ts:28-31` hanya >=1; batas atas hanya atribut HTML | GAP |
| Personel & Tugas | Presence + duty + patroli | `DutyMonitorPage.vue:34-68` hanya `/admin/presences`, judul `Satpam Duty`, filter online-only | GAP |
| Laporan bagian eksekusi | Target vs selesai dan status turunan | `OperationsReportService.php:18-48` tidak memiliki bagian eksekusi penugasan; CSV tanpa kolom target/putaran/status | GAP |
| Peta | Label `Peta lokasi & gedung`, caption statis | `MapPage.vue:143-146` masih `Peta` tanpa disclaimer; tidak ada overlay petugas | GAP label, MATCH keamanan |
| Konsistensi antarlayar | Angka dan label sama | Tidak ada fixture bersama; test overview/reports mengunci token lama | GAP |

## Decision Register

| Item | Status | Dampak ke rencana |
| --- | --- | --- |
| Q-05 konteks Personel & Tugas | Verifikasi teknis, persetujuan bila endpoint baru | Task 5 memakai komposisi endpoint lebih dulu |
| Q-07 refresh Beranda | Pending | Task 2 mempertahankan polling yang ada sampai keputusan |
| Q-10 copy lock rute | Verifikasi teknis | Task 3 memetakan kode server yang ada |
| Q-11 batch multi-petugas | Pending, default A | Task 4 memakai fan-out individual dan rekonsiliasi |
| A-01 ringkasan Beranda | Additive | Task 1 dan 2 |
| A-09 bagian eksekusi Laporan | Additive | Task 6 |
| A-13 tindak lanjut insiden | Pending | Tidak termasuk fokus dashboard ini; gunakan fallback aman di Task 3 |

---

### Task 1: Satu kontrak status turunan untuk semua halaman

**Files:**
- Modify: `apps/server/app/Services/Admin/AssignmentProgressService.php:19-83`
- Modify: `apps/dashboard/src/lib/assignmentStatus.ts`
- Create: `apps/dashboard/tests/fixtures/assignment-execution.json`
- Test: `apps/server/tests/Feature/Admin/OverviewTest.php`, `apps/dashboard/tests/unit/assignment-status.spec.ts`

**Interfaces:**
- Produces: `by_execution_status` dengan tujuh kunci: `not_started`, `on_duty`, `patrolling`, `completed`, `incomplete`, `missed`, `cancelled`.
- Mempertahankan kunci agregat lama (`total`, `completed`, `in_progress`, `not_started`, `incomplete`, `cancelled`) untuk kompatibilitas.
- Label target: `Belum mulai`, `Sedang bertugas`, `Sedang patroli`, `Selesai`, `Tidak lengkap`, `Terlewat`, `Dibatalkan`.

- [ ] **Step 1: Tulis test hitungan yang gagal**

Assert bahwa fixture dengan satu `on_duty`, satu `patrolling`, dan satu `missed` menghasilkan tiga hitungan terpisah, bukan dua hitungan gabungan.

- [ ] **Step 2: Jalankan test untuk memastikan gagal**

Run: `cd apps/server && php artisan test --filter=OverviewTest`
Expected: FAIL karena `by_execution_status` belum ada.

- [ ] **Step 3: Tambah hitungan additive**

Hitung dari `execution_status` yang sudah diturunkan. Jangan mengubah sumber status atau menambah kolom database.

- [ ] **Step 4: Perbarui label bersama**

Ganti `Tidak dikerjakan` menjadi `Terlewat` dan `Patroli berjalan` menjadi `Sedang patroli` pada level penugasan. Pertahankan `Berjalan` untuk level rute bila itu label yang ada.

- [ ] **Step 5: Jalankan test**

Run: `cd apps/server && php artisan test --filter=OverviewTest && cd ../dashboard && npm test -- assignment-status`
Expected: PASS.

- [ ] **Step 6: Commit**

```bash
git add apps/server/app/Services/Admin/AssignmentProgressService.php apps/server/tests/Feature/Admin/OverviewTest.php apps/dashboard/src/lib/assignmentStatus.ts apps/dashboard/tests/fixtures/assignment-execution.json apps/dashboard/tests/unit/assignment-status.spec.ts
git commit -m "feat(assignment): expose seven derived execution counts"
```

---

### Task 2: Beranda operasional dengan KPI dan drill-down

**Files:**
- Modify: `apps/server/app/Http/Controllers/Api/V1/Admin/OverviewController.php:61-101`
- Modify: `apps/dashboard/src/api/overview.ts`
- Modify: `apps/dashboard/src/pages/OverviewPage.vue:35-219`
- Test: `apps/server/tests/Feature/Admin/OverviewTest.php`, `apps/dashboard/tests/unit/overview.spec.ts`

**Interfaces:**
- Produces: `assignment_summary` pada payload overview untuk tanggal hari ini.
- Memakai `on_duty` presence hanya untuk kartu `Petugas online`.
- Kartu `Petugas bertugas` berasal dari sesi duty/assignment.

- [ ] **Step 1: Tulis test payload dan UI**

```ts
expect(overview.assignment_summary.by_execution_status.missed).toBe(1);
expect(screen.getByText('Terlewat')).toBeInTheDocument();
expect(screen.getByText('Petugas online')).toBeInTheDocument();
expect(screen.getByText('Petugas bertugas')).toBeInTheDocument();
```

Tambahkan test setiap angka membuka `/admin/schedules` dengan query tanggal dan status yang sama.

- [ ] **Step 2: Jalankan test untuk memastikan gagal**

Run: `cd apps/dashboard && npm test -- overview`
Expected: FAIL karena field dan UI belum ada.

- [ ] **Step 3: Tambah payload additive**

Panggil `AssignmentProgressService` untuk penugasan hari ini dan sertakan tujuh hitungan. Jangan menamai presence sebagai duty.

- [ ] **Step 4: Render strip dan KPI terpisah**

Tampilkan tujuh hitungan, termasuk nol dengan gaya redup. Tambahkan state `Ringkasan penugasan belum tersedia` bila payload tidak ada, dengan tautan ke Jadwal.

- [ ] **Step 5: Tambah baris perhatian penugasan**

Setelah urgent, tampilkan `Terlewat` dan `Tidak lengkap` dengan tautan filter. Jangan menampilkan nol palsu.

- [ ] **Step 6: Perbarui label Beranda**

Gunakan `Beranda`, `Peta lokasi & gedung`, dan `Personel & Tugas`. Pertahankan polling sampai Q-07 diputuskan.

- [ ] **Step 7: Jalankan test**

Run: `cd apps/server && php artisan test --filter=OverviewTest && cd ../dashboard && npm test -- overview && npm run build`
Expected: PASS.

- [ ] **Step 8: Commit**

```bash
git add apps/server/app/Http/Controllers/Api/V1/Admin/OverviewController.php apps/server/tests/Feature/Admin/OverviewTest.php apps/dashboard/src/api/overview.ts apps/dashboard/src/pages/OverviewPage.vue apps/dashboard/tests/unit/overview.spec.ts
git commit -m "feat(dashboard): add assignment summary and separate presence KPIs"
```

---

### Task 3: Jadwal dengan filter turunan dan state penugasan yang jelas

**Files:**
- Modify: `apps/dashboard/src/pages/admin/ScheduleAdmin.vue:135-158,366-379,415-438,657-790,945`
- Modify: `apps/dashboard/src/lib/scheduleRoutes.ts:28-31`
- Modify: `apps/dashboard/src/api/errors.ts`
- Test: `apps/dashboard/tests/unit/schedule-admin.spec.ts`

**Interfaces:**
- Query string: `date`, `status` (salah satu dari tujuh status turunan).
- Filter chip memakai `assignmentStatus.ts`.
- Target divalidasi bilangan bulat 1 sampai 50 di klien dan server.

- [ ] **Step 1: Tulis test filter dan validasi**

```ts
it('reads execution status from the query string', async () => {
  await mountWithRoute('/admin/schedules?date=2026-12-18&status=missed');
  expect(activeFilter.value).toBe('missed');
});
```

Tambahkan test target 51 ditolak dan chip `Terlewat` memakai label baru.

- [ ] **Step 2: Jalankan test untuk memastikan gagal**

Run: `cd apps/dashboard && npm test -- schedule-admin`
Expected: FAIL karena filter dan batas atas belum ada.

- [ ] **Step 3: Tambah filter dan sinkronisasi query string**

Setiap chip memperbarui URL. Tautan dari Beranda dan Laporan harus membuka daftar yang sama. Tampilkan state kosong yang menjelaskan cara menghapus filter.

- [ ] **Step 4: Perbaiki validasi target**

Tolak kurang dari 1 atau lebih dari 50, non-integer, dan daftar rute kosong. Tampilkan `ValidationSummary` selain pesan ringkas.

- [ ] **Step 5: Tampilkan lock read-only**

Bila `assignmentEditLocked`, tampilkan chip kunci dan field rute/target read-only dengan teks `Rute dan target dikunci karena tugas sudah dimulai`. Petakan `ASSIGNMENT_ROUTES_LOCKED`.

- [ ] **Step 6: Tambah konfirmasi terbit**

Dialog menyebut jumlah petugas yang akan menerima jadwal dan aksi `Terbitkan`. Setelah sukses tampilkan jumlah tersebut.

- [ ] **Step 7: Jalankan test**

Run: `cd apps/dashboard && npm test -- schedule-admin && npm run build`
Expected: PASS.

- [ ] **Step 8: Commit**

```bash
git add apps/dashboard/src/pages/admin/ScheduleAdmin.vue apps/dashboard/src/lib/scheduleRoutes.ts apps/dashboard/src/api/errors.ts apps/dashboard/tests/unit/schedule-admin.spec.ts
git commit -m "feat(dashboard): add derived assignment filters and schedule states"
```

---

### Task 4: Modal penugasan individual, hasil per petugas, dan retry selektif

**Files:**
- Modify: `apps/dashboard/src/api/admin.ts:58-80`
- Modify: `apps/dashboard/src/pages/admin/ScheduleAdmin.vue:530-575,882-958`
- Modify: `apps/dashboard/src/components/ui/ModalDialog.vue`
- Modify: `apps/dashboard/src/styles.css:1043-1061`
- Test: `apps/dashboard/tests/unit/schedule-admin.spec.ts`, `apps/dashboard/tests/unit/admin-workflows.spec.ts`

**Interfaces:**
- Produces: `AssignmentBatchOutcome = { guard_user_id, outcome: 'created'|'exists'|'failed', assignment_id?: string, message?: string }`.
- Rekonsiliasi memakai `GET /admin/assignments?schedule_id=...`.
- Tidak ada header idempotency.

- [ ] **Step 1: Tulis test rekonsiliasi dan modal**

```ts
it('marks a lost response as existing after reconciliation', async () => {
  createAssignment.mockRejectedValueOnce(new Error('timeout'));
  listAssignments.mockResolvedValueOnce([{ id: 'a-1', guard_user_id: 'g-1' }]);
  const result = await bulkCreateAssignments('s-1', ['g-1'], routes);
  expect(result[0]).toMatchObject({ outcome: 'exists', assignment_id: 'a-1' });
});
```

Tambahkan test modal tetap terbuka saat sebagian gagal, dan lembar penuh pada 768 px.

- [ ] **Step 2: Jalankan test untuk memastikan gagal**

Run: `cd apps/dashboard && npm test -- schedule-admin admin-workflows`
Expected: FAIL karena hasil masih `succeeded`/`failed` dan modal menutup.

- [ ] **Step 3: Kirim satu request per petugas**

Pertahankan `Promise.all` untuk permintaan independen. Jangan menambahkan idempotency header.

- [ ] **Step 4: Rekonsiliasi sebelum retry**

Setelah timeout atau error jaringan, muat daftar penugasan jadwal dan cocokkan `guard_user_id`. Bila ditemukan, tandai `exists`. Retry hanya petugas `failed`.

- [ ] **Step 5: Tampilkan ringkasan per petugas**

Ringkasan: `n dibuat · n sudah ada · n gagal`, dengan nama petugas untuk kegagalan. Modal tetap terbuka bila masih ada kegagalan yang dapat diperbaiki.

- [ ] **Step 6: Buat modal adaptif**

Pada <=768 px, modal menjadi lembar penuh dengan header dan footer aksi tetap terlihat. Jangan mengubah tampilan desktop.

- [ ] **Step 7: Jalankan test**

Run: `cd apps/dashboard && npm test -- schedule-admin admin-workflows && npm run build`
Expected: PASS.

- [ ] **Step 8: Commit**

```bash
git add apps/dashboard/src/api/admin.ts apps/dashboard/src/pages/admin/ScheduleAdmin.vue apps/dashboard/src/components/ui/ModalDialog.vue apps/dashboard/src/styles.css apps/dashboard/tests/unit/schedule-admin.spec.ts apps/dashboard/tests/unit/admin-workflows.spec.ts
git commit -m "feat(dashboard): reconcile individual assignment batch outcomes"
```

---

### Task 5: Personel & Tugas dengan konteks presence dan duty

**Files:**
- Modify: `apps/dashboard/src/pages/admin/DutyMonitorPage.vue:12-121`
- Modify: `apps/dashboard/src/api/admin.ts`
- Modify: `apps/dashboard/src/lib/navigation.ts`, `apps/dashboard/src/layouts/AppShell.vue`
- Test: `apps/dashboard/tests/unit/duty-and-modal.spec.ts`

**Interfaces:**
- Consumes: `/admin/presences`, `/admin/duty-sessions`, `/admin/patrol-sessions`.
- Produces: baris dengan presence, status tugas turunan, rute aktif, aktivitas terakhir, atau state `Konteks tugas belum tersedia`.

- [ ] **Step 1: Tulis test tiga kasus**

Online tanpa tugas menampilkan `Online, belum mulai tugas`. Duty aktif tanpa presence segar menampilkan `Sedang bertugas · presence tidak segar`. Patroli aktif menampilkan rute dan putaran.

- [ ] **Step 2: Jalankan test untuk memastikan gagal**

Run: `cd apps/dashboard && npm test -- duty-and-modal`
Expected: FAIL karena halaman masih presence-only.

- [ ] **Step 3: Compose endpoint lebih dulu**

Gabungkan tiga endpoint di klien. Bila Q-05 memerlukan endpoint additive, tandai sebagai pending dan tampilkan state belum tersedia.

- [ ] **Step 4: Ubah tabel dan filter**

Judul `Personel & Tugas`; filter `Semua`, `Online`, `Sedang bertugas`, `Sedang patroli`, `Perlu perhatian`. Tampilkan semua petugas relevan, bukan hanya online.

- [ ] **Step 5: Jaga privacy**

Jangan tampilkan koordinat presence sebagai pelacakan. Tautkan ke detail patroli untuk konteks rute.

- [ ] **Step 6: Jalankan test**

Run: `cd apps/dashboard && npm test -- duty-and-modal && npm run build`
Expected: PASS.

- [ ] **Step 7: Commit**

```bash
git add apps/dashboard/src/pages/admin/DutyMonitorPage.vue apps/dashboard/src/api/admin.ts apps/dashboard/src/lib/navigation.ts apps/dashboard/src/layouts/AppShell.vue apps/dashboard/tests/unit/duty-and-modal.spec.ts
git commit -m "feat(dashboard): show presence and duty context together"
```

---

### Task 6: Laporan eksekusi penugasan dan CSV additive

**Files:**
- Modify: `apps/server/app/Services/Admin/OperationsReportService.php:18-48,134-284`
- Modify: `apps/dashboard/src/api/reports.ts`
- Modify: `apps/dashboard/src/pages/admin/ReportsPage.vue:171-311`
- Test: `apps/server/tests/Feature/Admin/ReportsTest.php`, `apps/dashboard/tests/unit/reports.spec.ts`

**Interfaces:**
- Produces: `assignment_execution.by_guard[]` dan `by_route[]` dengan `target`, `completed_runs`, `execution_status`, `patrol_sessions`, `force_complete_reason`.
- CSV menambah kolom tersebut tanpa menghapus kolom lama.

- [ ] **Step 1: Tulis test JSON dan CSV**

Assert kolom lama tetap ada dan kolom baru memuat target, putaran selesai, status turunan, serta alasan force-complete bila ada.

- [ ] **Step 2: Jalankan test untuk memastikan gagal**

Run: `cd apps/server && php artisan test --filter=ReportsTest`
Expected: FAIL karena kolom belum ada.

- [ ] **Step 3: Tambah metrik additive**

Gunakan `AssignmentProgressService` dan sesi patroli. Jangan menghitung ulang status di dashboard.

- [ ] **Step 4: Render bagian eksekusi**

Letakkan setelah KPI dan sebelum rincian insiden. Filter yang sama harus berlaku ke semua bagian.

- [ ] **Step 5: Bandingkan angka lintas layar**

Untuk fixture tanggal yang sama, angka Beranda, Jadwal, dan Laporan harus identik.

- [ ] **Step 6: Jalankan test**

Run: `cd apps/server && php artisan test --filter=ReportsTest && cd ../dashboard && npm test -- reports && npm run build`
Expected: PASS.

- [ ] **Step 7: Commit**

```bash
git add apps/server/app/Services/Admin/OperationsReportService.php apps/server/tests/Feature/Admin/ReportsTest.php apps/dashboard/src/api/reports.ts apps/dashboard/src/pages/admin/ReportsPage.vue apps/dashboard/tests/unit/reports.spec.ts
git commit -m "feat(reports): add assignment execution section and CSV columns"
```

---

### Task 7: Peta lokasi dan gedung yang jujur

**Files:**
- Modify: `apps/dashboard/src/pages/MapPage.vue:143-163`
- Modify: `apps/dashboard/src/lib/navigation.ts`
- Test: `apps/dashboard/tests/unit/map-page.spec.ts`

**Interfaces:**
- Judul `Peta lokasi & gedung`.
- Caption tetap `Menampilkan lokasi gedung dan denah lantai. Bukan pelacakan petugas langsung.`

- [ ] **Step 1: Tulis test label**

Assert judul dan caption baru, dan tidak ada teks `Peta` polos di navigasi.

- [ ] **Step 2: Jalankan test untuk memastikan gagal**

Run: `cd apps/dashboard && npm test -- map-page`
Expected: FAIL karena label lama.

- [ ] **Step 3: Ubah label dan caption**

Jangan menambah overlay petugas atau insiden. Pertahankan peta referensi statis.

- [ ] **Step 4: Jalankan test**

Run: `cd apps/dashboard && npm test -- map-page && npm run build`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add apps/dashboard/src/pages/MapPage.vue apps/dashboard/src/lib/navigation.ts apps/dashboard/tests/unit/map-page.spec.ts
git commit -m "fix(dashboard): label map as static location reference"
```

---

### Task 8: Konsistensi lintas halaman dan pembaruan E2E

**Files:**
- Modify: `apps/dashboard/tests/e2e/functional-redesign.mjs`
- Modify: `apps/dashboard/tests/unit/overview.spec.ts`, `reports.spec.ts`, `schedule-admin.spec.ts`, `duty-and-modal.spec.ts`
- Create: `apps/dashboard/tests/fixtures/operations-summary.json`

**Interfaces:**
- Fixture yang sama dipakai Beranda, Jadwal, dan Laporan untuk membuktikan paritas angka dan label.

- [ ] **Step 1: Tulis test paritas lintas halaman**

```ts
expect(overview.missed).toBe(schedule.missed);
expect(report.byGuard[0].execution_status).toBe(schedule.rows[0].execution_status);
```

- [ ] **Step 2: Jalankan test untuk memastikan gagal**

Run: `cd apps/dashboard && npm test`
Expected: FAIL sampai semua halaman memakai fixture dan kontrak yang sama.

- [ ] **Step 3: Perbarui E2E ke IA baru**

Ganti asersi halaman penugasan lama dengan alur `Jadwal` inline, filter query string, modal adaptif, dan label Beranda/Personel/Peta baru.

- [ ] **Step 4: Jalankan verifikasi penuh**

```bash
cd apps/dashboard && npm test && npm run build
cd ../server && php artisan test
cd ../mobile && flutter test && flutter analyze
```

Expected: semua lulus. Mobile hanya boleh berubah bila fixture bersama menuntutnya.

- [ ] **Step 5: Catat bukti**

Simpan output test dan screenshot viewport 320, 360, 768, 960, 1280 px.

- [ ] **Step 6: Commit**

```bash
git add apps/dashboard/tests apps/dashboard/tests/fixtures
git commit -m "test(dashboard): assert cross-page operational consistency"
```

## Self-Review

- **Spec coverage:** Beranda (Task 2), Jadwal (Task 3), Personel & Tugas (Task 5), Laporan (Task 6), Peta (Task 7), filter turunan (Task 1, 3), modal penugasan (Task 4), konsistensi antarhalaman (Task 8).
- **Gate check:** Q-05, Q-07, Q-10, Q-11 tetap dicatat sebagai pending atau verifikasi teknis; tidak ada field atau kontrak baru yang diklaim tersedia.
- **Type consistency:** `by_execution_status`, `AssignmentBatchOutcome`, `execution_status`, dan query `date`/`status` dipakai konsisten.
- **No fake availability:** Endpoint additive dan batch atomik tetap ditandai gate. A-13 tidak diperluas ke fokus ini.
- **Business rules preserved:** Status turunan read-only, patroli individual, supervisor tunggal, dan peta statis tidak berubah.
