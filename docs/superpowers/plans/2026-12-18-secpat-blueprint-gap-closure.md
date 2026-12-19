# SecPat Blueprint Gap Closure Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Menutup gap antara `SEC_PAT_UX_BLUEPRINT.md` dan kondisi repository saat ini tanpa mengubah aturan bisnis yang sudah diverifikasi.

**Architecture:** Pertahankan Laravel/PostgreSQL sebagai otoritas status, penugasan turunan, sesi, dan penerima siaran; Vue dashboard dan Flutter mobile hanya menampilkan kontrak yang tersedia. Kerjakan kontrak dan fallback lebih dulu, lalu keselamatan insiden, visibilitas operasional, dan perlindungan bukti offline.

**Tech Stack:** Laravel/PHP, PostgreSQL, Vue 3.5 + Vitest, Flutter + Drift/SQLite.

**Spec:** `SEC_PAT_UX_BLUEPRINT.md`

## Global Constraints

- Jangan menambah dependensi UI, mengganti framework, atau mengubah sistem visual glass.
- Jangan menambah kolom status eksekusi manual pada penugasan.
- Patroli tetap individual per petugas; satu pusat supervisor.
- Presence, sesi duty, dan patroli adalah tiga konsep terpisah.
- Penerima urgent berasal dari sesi duty aktif; penerima SOS berasal dari presence online segar maksimal 10 menit; keduanya mengecualikan pelapor.
- Jangan memakai status patroli sebagai syarat penerima siaran.
- Jangan menghapus bukti outbox diam-diam saat logout, clear cache, atau migrasi.
- Jangan memanggil route yang tidak ada. A-13 harus memakai fallback aman sampai kontrak baru disetujui.
- Batch penugasan bukan transaksi atomik dan tidak memiliki idempotency key saat ini.
- Semua keputusan produk Q-01 sampai Q-13 tetap pending sampai pemilik produk mencatat jawabannya.
- Jangan mengklaim fitur arsip, retensi, transisi status, atau batch atomik sebagai sudah tersedia sebelum disetujui.

## Review Focus

- Respons penugasan hilang setelah server berhasil: supervisor tidak boleh melihat `gagal` lalu mengulang seluruh batch.
- Satu file media dipakai beberapa item outbox: menghapus satu arsip tidak boleh menghapus bukti item lain.
- Petugas dengan duty aktif tetapi presence tidak segar: UI tidak boleh menampilkan `Online` sebagai `Sedang bertugas`.
- Petugas non-penerima membuka inbox urgent: tombol `Konfirmasi` tidak boleh muncul.
- Copy `Siaga` muncul sebelum Q-12 disetujui: pengguna melihat label yang belum diputuskan.

## Audit Snapshot

| Area | Klaim blueprint | Bukti repository saat ini | Verdict |
| --- | --- | --- | --- |
| Penerima urgent/SOS | Urgent memakai sesi duty aktif; SOS memakai presence segar | `IncidentService.php:471-500` dan `:156-188` | MATCH |
| Presence dan duty | Presence terpisah dari duty; mulai duty memerlukan presence segar | `DutySessionService.php:76-85`, `PresenceController.php:28-57` | MATCH |
| Penugasan per petugas | Satu `guard_user_id` per request; tanpa batch atomik | `AssignmentController.php:63-141`, `admin.ts:58-80`; `POST /admin/schedules` juga menerima `guard_user_ids[]` dan membuat penugasan dalam satu transaksi (`ScheduleController.php:81-147`) | MATCH untuk penambahan penugasan; jalur pembuatan jadwal atomik harus dibedakan |
| Overlap dan duplikat | Constraint DB dan kode konflik | `2026_12_06_100300_create_scheduling_tables.php:60-67`, `2026_12_17_000000_add_assignment_routes_and_shift_routes.php:73-78`, `AssignmentController.php:125-139` | MATCH |
| Ack mobile | Ack tidak boleh menjadi status insiden | `incident_repository_impl.dart:245-254`, `incident_feed_screen.dart:31`, `incident_status_pill.dart:11` | GAP |
| Ack server | `can_acknowledge` hanya urgent submitted bukan pelapor | `IncidentService.php:258-268` membatasi `can_acknowledge` ke urgent + `submitted`; `acknowledge()` `:273-293` hanya memeriksa baris penerima | GAP kontrak: satu aturan harus dipilih |
| Inbox urgent | Aksi hanya untuk penerima pending | `urgent_inbox_screen.dart:219-227` selalu menampilkan `Konfirmasi`; detail sheet memakai `canAcknowledge` | GAP sebagian |
| Q-01 transisi | Matriks transisi valid | `IncidentAdminController.php:37-44` dan `IncidentService.php:342-347` hanya memvalidasi enum | GAP |
| Q-04 field list | Ringkasan penerima/ack di daftar | `IncidentService::list()` `:196-210` dan `urgent()` `:212-229` tidak memuat recipients/can_acknowledge | GAP |
| A-13 tindak lanjut | Jangan memanggil route 404 | `incidents.ts:66-78` menyediakan helper daftar/update; UI memanggil update di `IncidentDetailPage.vue:523-540`; route hanya `POST` | GAP pada update; helper daftar tidak dipakai |
| A-01 ringkasan Beranda | `assignment_summary` tersedia | `OverviewController.php:61-101`, `overview.ts`, dan `OverviewPage.vue` hanya memuat presence/patroli/urgent | GAP |
| Q-11 rekonsiliasi batch | Hasil per petugas dan retry selektif | `admin.ts:64-79` hanya `succeeded`/`failed`; tidak ada rekonsiliasi | GAP |
| Ringkasan eksekusi | Tujuh status turunan terpisah | `AssignmentProgressService.php:58-78` menggabungkan beberapa status; label masih `Tidak dikerjakan`/`Patroli berjalan` | GAP |
| Personel & Tugas | Presence + konteks duty/patroli | `DutyMonitorPage.vue:34-68` hanya memuat `/admin/presences` dan menyaring online | GAP |
| Modal penugasan adaptif | Lembar penuh pada <=768 px | `styles.css:1043-1061` hanya mengubah padding pada <=640 px; `ModalDialog.vue` tanpa footer aksi | GAP |
| Aksi jadwal | Konfirmasi terbit, filter status eksekusi, validasi target 1-50 | `ScheduleAdmin.vue:366-379` menerbitkan langsung; tidak ada filter eksekusi; validasi hanya >=1 | GAP |
| Navigasi dan label | Beranda, Personel & Tugas, Peta lokasi & gedung | `navigation.ts:4-8`, `AppShell.vue:186-200`, `OverviewPage.vue:35`, `MapPage.vue:143-146` masih memakai label lama | GAP |
| Test dan E2E | Menguji perilaku dan IA terkini | `functional-redesign.mjs:183-258` masih menguji halaman penugasan lama; beberapa unit test mengunci label lama | STALE |
| Q-12 copy presence | `Siaga` hanya setelah disetujui | `main_drawer.dart:123-133`, `presence_repository.dart:83-104` masih memakai `On Duty` | PENDING, default lama benar |
| Q-02 default mobile | Offline start tidak membuat sesi aktif palsu | `duty_repository_impl.dart:48-76` menyisipkan duty `active` lokal dan mengantrekan outbox tanpa cek koneksi; `patrol_repository_impl.dart:56-128` memulai patroli lokal tanpa duty diterima server | GAP |
| Header dan drawer | Presence + duty terpisah; drawer membuka tab Tugas | `identity_header.dart:103-142` hanya `On`/`Off`; `main_drawer.dart:153-154` membuka `TaskHistoryScreen`; tidak ada `Status Sinkronisasi` | GAP |
| Status eksekusi mobile | `incomplete`/`missed` dan putaran server tampil | `sync_pull_processor.dart:552-632` tidak memuat `execution_status`; `round_progress_panel.dart:7-42` tidak menampilkan nomor putaran | GAP |
| Jalur legacy mobile | Satu jalur tugas | `main_shell.dart:254-261` masih memetakan index 0 ke `DutyHomeScreen`, tetapi tidak ada UI pengguna saat ini yang memanggilnya | MATCH dengan residual wiring; GAP pada drawer |
| GPS laporan teks | Lokasi dicoba untuk semua laporan | `incident_report_screen.dart:180` hanya mengambil lokasi bila ada foto | GAP |
| Validasi laporan | Prioritas wajib; simpan nonaktif bila data belum ada | `incident_report_screen.dart:324-429` tidak memvalidasi prioritas kosong | GAP |
| Copy feed | `Laporan insiden yang dapat Anda lihat` | `incident_feed_screen.dart:110-113` masih `Riwayat laporan di perangkat ini` | GAP |
| Outbox arsip/retensi | Aksi arsip dan hapus permanen aman | `app_database.dart:343-365` belum punya `error_code`, `archived_at`, atau metadata retensi | GAP, menunggu Q-13/A-07 |
| Dua dimensi sinkron | `connection_state` + `sync_state` | `sync_state.dart:3` memakai satu enum `SyncStatus` | GAP |

## Decision Register

| Q | Status dokumen | Bukti teknis saat ini | Pemilik / gerbang |
| --- | --- | --- | --- |
| Q-01 | Pending | Enum status divalidasi; matriks transisi belum ada; eligibility ack setelah status berubah belum konsisten | Product owner; Task 3 |
| Q-02 | Pending | Server memerlukan koneksi dan presence; mobile masih membuat sesi duty aktif lokal saat offline | Product owner; Task 8A |
| Q-03 | Pending | Kolom catatan penyelesaian belum terverifikasi | Product owner; Task 3 |
| Q-04 | Verifikasi teknis + kesadaran produk | List tidak memuat ack; detail memuat `can_acknowledge` | Tech lead; Task 2 |
| Q-05 | Verifikasi teknis, persetujuan bila endpoint baru | Presence/duty/patrol endpoint tersedia; komposisi belum dibuat | Tech lead + product bila endpoint; Task 6 |
| Q-06 | Verifikasi teknis | `last_error` dan `attempts` ada; `error_code` belum | Tech lead; Task 7B |
| Q-07 | Pending | Beranda 30 detik, insiden 15 detik | Product owner; Task 5 |
| Q-08 | Pending | Belum ada sinyal rejected outbox di server | Product owner; tidak ada task sampai sinyal disetujui |
| Q-09 | Pending | Filter mobile memuat `acknowledged`/`in_progress`, bukan `verified` | Product owner; Task 1 |
| Q-10 | Verifikasi teknis | Hanya `GUARD_SCHEDULE_OVERLAP` dipetakan di dashboard | Tech lead; Task 4 |
| Q-11 | Pending, default A | Fan-out per petugas ada; tanpa idempotency key | Product owner; Task 4 |
| Q-12 | Pending | Label lama `On Duty`/`Off Duty` masih aktif | Product owner; Task 8B |
| Q-13 | Pending | Tanpa arsip/retensi; media dan outbox memiliki relasi lokal | Product owner; Task 7B |

## File Structure

- `apps/server/app/Services/Mobile/IncidentService.php`: guard ack dan kontrak penerima.
- `apps/server/app/Http/Controllers/Api/V1/Admin/OverviewController.php`: payload ringkasan Beranda.
- `apps/server/app/Services/Admin/AssignmentProgressService.php`: hitungan tujuh status dan label.
- `apps/server/app/Services/Admin/OperationsReportService.php`: bagian eksekusi penugasan dan CSV.
- `apps/dashboard/src/api/incidents.ts`: hapus panggilan route 404.
- `apps/dashboard/src/api/admin.ts`: hasil batch per petugas dan rekonsiliasi.
- `apps/dashboard/src/pages/IncidentDetailPage.vue`: triage terpisah dan fallback A-13.
- `apps/dashboard/src/pages/admin/ScheduleAdmin.vue`: ringkasan hasil batch dan retry selektif.
- `apps/dashboard/src/pages/admin/DutyMonitorPage.vue`: presence + duty + patroli.
- `apps/dashboard/src/pages/OverviewPage.vue`: strip eksekusi dan KPI terpisah.
- `apps/mobile/lib/core/database/app_database.dart`: migrasi ack/outbox.
- `apps/mobile/lib/core/database/dao/outbox_dao.dart`: query arsip, retensi, referensi media.
- `apps/mobile/lib/features/incident/data/repositories/incident_repository_impl.dart`: ack tanpa menulis status.
- `apps/mobile/lib/features/incident/presentation/screens/urgent_inbox_screen.dart`: state penerima.
- `apps/mobile/lib/features/sync/presentation/bloc/sync_state.dart`: dua dimensi.
- `apps/mobile/lib/features/shell/presentation/screens/main_shell.dart`: pensiun legacy.

---

### Task 1: Pisahkan status insiden dan acknowledgement di mobile

**Files:**
- Modify: `apps/mobile/lib/core/database/app_database.dart:314-340`
- Modify: `apps/mobile/lib/core/database/dao/incidents_dao.dart:42-54`
- Modify: `apps/mobile/lib/features/incident/domain/entities/incident.dart:6`
- Modify: `apps/mobile/lib/features/incident/data/repositories/incident_repository_impl.dart:234-257`
- Modify: `apps/mobile/lib/features/incident/presentation/screens/incident_feed_screen.dart:13-38`
- Modify: `apps/mobile/lib/features/incident/presentation/widgets/incident_status_pill.dart:9-25`
- Test: `apps/mobile/test/core/database/schema_migration_test.dart`, `apps/mobile/test/features/incident/data/repositories/`

**Interfaces:**
- Produces: `Incident.acknowledgementState` (`none`, `pending`, `syncing`, `acknowledged`, `rejected`) terpisah dari `Incident.status`.
- Consumes: enam status kanonik server.

- [ ] **Step 1: Tulis test migrasi dan repository yang gagal**

```dart
test('acknowledgement tidak mengubah status insiden', () async {
  await repository.acknowledgeIncident('inc-1');
  final row = await dao.getIncident('inc-1');
  expect(row.status, 'submitted');
  expect(row.acknowledgementState, 'syncing');
});
```

- [ ] **Step 2: Jalankan test untuk memastikan gagal**

Run: `cd apps/mobile && flutter test test/features/incident/data/repositories/`
Expected: FAIL karena `acknowledgementState` belum ada.

- [ ] **Step 3: Tambah kolom ack terpisah dan migrasi dari v7**

Tambahkan `acknowledgement_state` dengan default `none`, migrasikan baris lama berstatus `acknowledged` menjadi `status` kanonik dari pull terakhir atau `submitted` plus `acknowledgement_state = acknowledged`. Jangan menghapus baris.

- [ ] **Step 4: Hentikan penulisan status `acknowledged`**

`acknowledgeIncident()` hanya memperbarui `acknowledgement_state`, `acknowledgedAtDevice`, dan mengantrekan event. Jangan memanggil `copyWith(status: 'acknowledged')`.

- [ ] **Step 5: Perbaiki filter dan pill**

`Diproses` default sementara hanya `in_progress`; `verified` tidak digabung sampai Q-09 disetujui. Hapus `acknowledged` dari label status insiden.

- [ ] **Step 6: Jalankan test dan analyze**

Run: `cd apps/mobile && flutter test test/core/database/schema_migration_test.dart test/features/incident/ && flutter analyze`
Expected: PASS.

- [ ] **Step 7: Commit**

```bash
git add apps/mobile/lib/core/database apps/mobile/lib/features/incident apps/mobile/test/core/database apps/mobile/test/features/incident
git commit -m "fix(mobile): separate incident acknowledgement from status"
```

---

### Task 2: Inbox urgent sadar penerima dan penolakan terminal

**Files:**
- Modify: `apps/mobile/lib/features/incident/presentation/screens/urgent_inbox_screen.dart:164-234`
- Modify: `apps/mobile/lib/features/incident/presentation/widgets/incident_detail_sheet.dart:61-286`
- Modify: `apps/mobile/lib/features/incident/data/repositories/incident_repository_impl.dart`
- Test: `apps/mobile/test/features/incident/presentation/`

**Interfaces:**
- Consumes: `IncidentDetail.canAcknowledge` dan `acknowledgement_state`.
- Produces: tiga state tile: `Penerima belum konfirmasi`, `Sudah dikonfirmasi`, `Bukan penerima`.

- [ ] **Step 1: Tulis widget test tiga state**

```dart
testWidgets('non-penerima tidak melihat Konfirmasi', (tester) async {
  await tester.pumpWidget(inboxWith(canAcknowledge: false));
  expect(find.text('Konfirmasi'), findsNothing);
  expect(find.text('Bukan penerima · hanya dapat melihat'), findsOneWidget);
});
```

- [ ] **Step 2: Jalankan test untuk memastikan gagal**

Run: `cd apps/mobile && flutter test test/features/incident/presentation/`
Expected: FAIL karena tombol selalu tampil.

- [ ] **Step 3: Ambil detail sebelum menampilkan aksi**

Bila payload daftar belum memuat `can_acknowledge`, buka detail item atau gunakan data detail yang sudah dimuat. Jangan menampilkan `Konfirmasi` berdasarkan asumsi.

- [ ] **Step 4: Tangani 4xx terminal**

Tampilkan `Konfirmasi tidak dapat dilakukan: Anda bukan penerima siaran ini.` dan state `rejected`; jangan retry loop.

- [ ] **Step 5: Jalankan test dan analyze**

Run: `cd apps/mobile && flutter test test/features/incident/presentation/ && flutter analyze`
Expected: PASS.

- [ ] **Step 6: Commit**

```bash
git add apps/mobile/lib/features/incident apps/mobile/test/features/incident
git commit -m "fix(mobile): make urgent inbox recipient-aware"
```

---

### Task 3: Guard ack server dan triage dashboard tanpa route 404

**Files:**
- Modify: `apps/server/app/Services/Mobile/IncidentService.php:273-293`
- Modify: `apps/dashboard/src/api/incidents.ts:65-78`
- Modify: `apps/dashboard/src/pages/IncidentDetailPage.vue:203-266,509-541,583-607`
- Test: `apps/server/tests/Feature/Mobile/IncidentTest.php`, `apps/dashboard/tests/unit/incident-detail.spec.ts`

**Interfaces:**
- Produces: `acknowledge()` menolak non-penerima dan state yang tidak memenuhi `can_acknowledge`.
- Consumes: `GET /incidents/{incident}` relasi `assignments`; `POST /admin/incidents/{incident}/assignments`.

- [ ] **Step 1: Tulis test server ack yang gagal**

```php
it('rejects acknowledgement for a non-recipient', function () {
    $this->actingAs($guard)->postJson("/api/v1/incidents/{$incident->id}/acknowledge")
        ->assertForbidden();
});
```

- [ ] **Step 2: Jalankan test untuk memastikan gagal**

Run: `cd apps/server && php artisan test --filter=IncidentTest`
Expected: FAIL bila guard belum menolak state yang salah.

- [ ] **Step 3: Catat dan uji satu aturan ack**

Saat ini `can_acknowledge` mensyaratkan urgent + `submitted`, sedangkan endpoint hanya mensyaratkan baris penerima. Pilih satu aturan bersama sebelum mengubah guard: (A) ack hanya saat `can_acknowledge`, atau (B) ack selama penerima belum ack tanpa syarat status. Ini keputusan kontrak, bukan perubahan bisnis diam-diam. Default aman sampai Q-01 dijawab: jangan ubah perilaku server; UI tetap memakai `can_acknowledge`; test mendokumentasikan perbedaan. Setelah produk memilih, selaraskan server, UI, dan fixture.

- [ ] **Step 4: Ganti panggilan route 404 dengan fallback A-13 B**

`listIncidentAssignments()` membaca `inc.assignments` dari `GET /incidents/{id}`. Hapus `updateIncidentAssignment()` dari UI sampai route update tervalidasi tersedia. Sembunyikan `Tandai selesai` dan `Batalkan`, tampilkan `Pembaruan status tindak lanjut belum tersedia`.

- [ ] **Step 5: Pisahkan alasan prioritas dari catatan status dan rapikan tindak lanjut**

Alasan hanya diwajibkan saat prioritas berubah. Simpan status dan prioritas sebagai dua aksi terpisah; jangan menampilkan sukses gabungan bila salah satu gagal. Sampai Q-01 dijawab, tampilkan semua status dengan peringatan `Perubahan status akan divalidasi server`. Ganti judul bagian menjadi `Tindak lanjut insiden` dan gunakan state `Ditugaskan`, `Diterima`, `Dikerjakan`, `Selesai`, `Dibatalkan`.

- [ ] **Step 6: Jalankan test**

Run: `cd apps/server && php artisan test --filter=IncidentTest && cd ../dashboard && npm test -- incident-detail`
Expected: PASS.

- [ ] **Step 7: Commit**

```bash
git add apps/server/app/Services/Mobile/IncidentService.php apps/server/tests/Feature/Mobile/IncidentTest.php apps/dashboard/src/api/incidents.ts apps/dashboard/src/pages/IncidentDetailPage.vue apps/dashboard/tests/unit/incident-detail.spec.ts
git commit -m "fix(incident): guard acknowledgement and remove missing assignment routes"
```

---

### Task 4: Hasil batch penugasan per petugas dan rekonsiliasi retry

**Files:**
- Modify: `apps/dashboard/src/api/admin.ts:58-80`
- Modify: `apps/dashboard/src/pages/admin/ScheduleAdmin.vue:530-575`
- Modify: `apps/dashboard/src/api/errors.ts`
- Test: `apps/dashboard/tests/unit/schedule-admin.spec.ts`, `apps/dashboard/tests/unit/admin-workflows.spec.ts`

**Interfaces:**
- Produces: `AssignmentBatchOutcome = { guard_user_id, outcome: 'created'|'exists'|'failed', assignment_id?: string, message?: string }`.
- Consumes: `GET /admin/assignments?schedule_id=...` untuk rekonsiliasi.

- [ ] **Step 1: Tulis test rekonsiliasi yang gagal**

```ts
it('treats a lost response as existing after reload', async () => {
  createAssignment.mockRejectedValueOnce(new Error('timeout'));
  listAssignments.mockResolvedValueOnce([{ id: 'a-1', guard_user_id: 'g-1' }]);
  const result = await bulkCreateAssignments('s-1', ['g-1'], routes);
  expect(result[0]).toMatchObject({ outcome: 'exists', assignment_id: 'a-1' });
});
```

- [ ] **Step 2: Jalankan test untuk memastikan gagal**

Run: `cd apps/dashboard && npm test -- schedule-admin`
Expected: FAIL karena hasil saat ini hanya `succeeded`/`failed`.

- [ ] **Step 3: Kirim satu request per petugas**

Pertahankan `Promise.all` hanya untuk permintaan independen. Jangan menambahkan header idempotency karena endpoint belum mendukungnya.

- [ ] **Step 4: Rekonsiliasi sebelum retry**

Setelah error network/timeout, muat daftar penugasan jadwal dan cocokkan `guard_user_id`. Bila ada, tandai `exists`; bila tidak, `failed`. Retry hanya guard `failed`.

- [ ] **Step 5: Petakan error kunci dan batalkan**

Tambahkan `ASSIGNMENT_ROUTES_LOCKED`, `ASSIGNMENT_HAS_ACTIVE_WORK`, `PATROL_SESSION_IN_PROGRESS`, dan `GUARD_ALREADY_ASSIGNED` ke copy Indonesia. Tampilkan ringkasan `n dibuat · n sudah ada · n gagal` dengan nama petugas.

- [ ] **Step 6: Jalankan test**

Run: `cd apps/dashboard && npm test -- schedule-admin admin-workflows`
Expected: PASS.

- [ ] **Step 7: Commit**

```bash
git add apps/dashboard/src/api/admin.ts apps/dashboard/src/api/errors.ts apps/dashboard/src/pages/admin/ScheduleAdmin.vue apps/dashboard/tests/unit/schedule-admin.spec.ts apps/dashboard/tests/unit/admin-workflows.spec.ts
git commit -m "fix(dashboard): reconcile assignment batch outcomes before retry"
```

---

### Task 4B: Permukaan workspace Jadwal sesuai blueprint

**Files:**
- Modify: `apps/dashboard/src/pages/admin/ScheduleAdmin.vue`
- Modify: `apps/dashboard/src/components/ui/ModalDialog.vue`
- Modify: `apps/dashboard/src/styles.css:1043-1061`
- Modify: `apps/dashboard/src/lib/scheduleRoutes.ts:28-31`
- Test: `apps/dashboard/tests/unit/schedule-admin.spec.ts`

**Interfaces:**
- Tidak ada endpoint baru. Filter eksekusi memakai query string yang sudah dibaca halaman.
- Modal penugasan tetap memakai `AssignmentForm` yang ada.

- [ ] **Step 1: Tulis test komponen yang gagal**

Uji: modal menjadi lembar penuh pada 768 px; submit sebagian gagal tidak menutup modal; tombol edit berubah menjadi chip kunci dan field read-only setelah duty dimulai; target 51 ditolak; tombol terbit meminta konfirmasi; filter status mengisi query string.

- [ ] **Step 2: Jalankan test untuk memastikan gagal**

Run: `cd apps/dashboard && npm test -- schedule-admin`
Expected: FAIL pada semua asersi baru.

- [ ] **Step 3: Buat modal adaptif**

Tambahkan aturan viewport <=768 px menjadi lembar penuh dengan header dan footer aksi tetap terlihat. Jangan mengubah gaya desktop.

- [ ] **Step 4: Pertahankan modal saat kegagalan sebagian dapat diperbaiki**

Tampilkan hasil per petugas, biarkan modal terbuka, dan sediakan retry hanya untuk petugas gagal. Tutup hanya bila semua berhasil atau pengguna membatalkan.

- [ ] **Step 5: Tampilkan lock read-only dan validasi yang benar**

Saat `assignmentEditLocked`, tampilkan chip kunci dan field rute/target read-only, bukan menyembunyikan tombol edit tanpa penjelasan. Validasi target di klien harus menolak di luar 1 sampai 50. Gunakan `ValidationSummary` selain pesan ringkas.

- [ ] **Step 6: Tambah konfirmasi terbit dan filter eksekusi**

Konfirmasi menyebut jumlah petugas yang akan menerima jadwal. Filter `Belum mulai`, `Sedang bertugas`, `Sedang patroli`, `Selesai`, `Terlewat`, `Tidak lengkap`, `Dibatalkan` mengisi query string agar tautan dari Beranda/Laporan membuka daftar yang sama.

- [ ] **Step 7: Jalankan test**

Run: `cd apps/dashboard && npm test -- schedule-admin && npm run build`
Expected: PASS.

- [ ] **Step 8: Commit**

```bash
git add apps/dashboard/src/pages/admin/ScheduleAdmin.vue apps/dashboard/src/components/ui/ModalDialog.vue apps/dashboard/src/styles.css apps/dashboard/src/lib/scheduleRoutes.ts apps/dashboard/tests/unit/schedule-admin.spec.ts
git commit -m "fix(dashboard): align schedule workspace with blueprint"
```

---

### Task 5: Ringkasan eksekusi penugasan di Beranda dan Laporan

**Files:**
- Modify: `apps/server/app/Services/Admin/AssignmentProgressService.php:20-78`
- Modify: `apps/server/app/Http/Controllers/Api/V1/Admin/OverviewController.php:61-101`
- Modify: `apps/dashboard/src/api/overview.ts`, `apps/dashboard/src/pages/OverviewPage.vue`
- Modify: `apps/server/app/Services/Admin/OperationsReportService.php:18-48,278-284`
- Test: `apps/server/tests/Feature/Admin/OverviewTest.php`, `ReportsTest.php`, `apps/dashboard/tests/unit/overview.spec.ts`

**Interfaces:**
- Produces: `assignment_summary.by_execution_status` dengan tujuh kunci: `not_started`, `on_duty`, `patrolling`, `completed`, `incomplete`, `missed`, `cancelled`.
- Mempertahankan kunci agregat lama untuk kompatibilitas ScheduleAdmin.

- [ ] **Step 1: Tulis test payload overview dan CSV**

```php
$response->assertJsonStructure(['data' => ['assignment_summary' => ['by_execution_status' => [
    'not_started', 'on_duty', 'patrolling', 'completed', 'incomplete', 'missed', 'cancelled',
]]]]);
```

- [ ] **Step 2: Jalankan test untuk memastikan gagal**

Run: `cd apps/server && php artisan test --filter=OverviewTest`
Expected: FAIL karena field belum ada.

- [ ] **Step 3: Tambah hitungan tanpa menghapus kontrak lama**

Hitung dari data turunan yang sudah ada. Jangan menambah kolom status manual.

- [ ] **Step 4: Tampilkan dua KPI terpisah**

Beranda menampilkan `Petugas online` dari presence dan `Petugas bertugas` dari duty/assignment. Jangan memetakan payload `on_duty` presence ke kartu `Petugas bertugas`.

- [ ] **Step 5: Tambah bagian laporan dan kolom CSV additive**

Tambahkan target, selesai, dan status turunan per petugas/rute tanpa menghapus kolom lama.

- [ ] **Step 6: Jalankan test dan build**

Run: `cd apps/server && php artisan test --filter='OverviewTest|ReportsTest' && cd ../dashboard && npm test -- overview reports && npm run build`
Expected: PASS.

- [ ] **Step 7: Commit**

```bash
git add apps/server/app/Services/Admin apps/server/app/Http/Controllers/Api/V1/Admin/OverviewController.php apps/server/tests/Feature/Admin apps/dashboard/src/api/overview.ts apps/dashboard/src/pages/OverviewPage.vue apps/dashboard/tests/unit
git commit -m "feat(overview): expose assignment execution summary"
```

---

### Task 6: Personel & Tugas dengan presence dan konteks duty

**Files:**
- Modify: `apps/dashboard/src/pages/admin/DutyMonitorPage.vue:15-121`
- Modify: `apps/dashboard/src/api/admin.ts`
- Test: `apps/dashboard/tests/unit/duty-and-modal.spec.ts`

**Interfaces:**
- Consumes: `GET /admin/presences`, `GET /admin/duty-sessions`, `GET /admin/patrol-sessions`.
- Produces: baris `{ presence, dutySession?, patrolSession?, assignment? }` atau state `Konteks tugas belum tersedia`.

- [ ] **Step 1: Tulis test tiga kasus**

```ts
it('renders online without duty', async () => {
  renderWith({ presence: online, duty: null });
  expect(screen.getByText('Online, belum mulai tugas')).toBeInTheDocument();
});
```

Kasus kedua: duty aktif tanpa presence segar menampilkan `Sedang bertugas · presence tidak segar`. Kasus ketiga: patroli aktif menampilkan rute dan putaran.

- [ ] **Step 2: Jalankan test untuk memastikan gagal**

Run: `cd apps/dashboard && npm test -- duty-and-modal`
Expected: FAIL karena halaman masih presence-only.

- [ ] **Step 3: Compose endpoint yang ada lebih dulu**

Gabungkan di klien. Bila jumlah request atau konsistensi waktu tidak memadai, tandai endpoint additive Q-05 sebagai pending, bukan fitur aktif.

- [ ] **Step 4: Ganti judul dan state**

Judul `Personel & Tugas`; kolom Presence, Status tugas, Rute aktif, Aktivitas terakhir. Tampilkan `Konteks tugas belum tersedia` bila payload tidak ada.

- [ ] **Step 5: Jalankan test**

Run: `cd apps/dashboard && npm test -- duty-and-modal`
Expected: PASS.

- [ ] **Step 6: Commit**

```bash
git add apps/dashboard/src/pages/admin/DutyMonitorPage.vue apps/dashboard/src/api/admin.ts apps/dashboard/tests/unit/duty-and-modal.spec.ts
git commit -m "feat(dashboard): separate presence from duty context"
```

---

### Task 6B: Label informasi arsitektur dashboard dan peta statis

**Files:**
- Modify: `apps/dashboard/src/lib/navigation.ts:4-8`
- Modify: `apps/dashboard/src/layouts/AppShell.vue:186-200`
- Modify: `apps/dashboard/src/pages/OverviewPage.vue:35,208-219`
- Modify: `apps/dashboard/src/pages/MapPage.vue:143-146`
- Test: `apps/dashboard/tests/unit/app-shell.spec.ts`, `map-page.spec.ts`

**Interfaces:**
- Mempertahankan path yang ada; hanya label dan caption yang berubah.

- [ ] **Step 1: Tulis test label**

Assert `Beranda`, `Personel & Tugas`, `Jadwal`, `Patroli`, `Insiden`, `Peta lokasi & gedung`, dan caption `bukan pelacakan langsung`.

- [ ] **Step 2: Jalankan test untuk memastikan gagal**

Run: `cd apps/dashboard && npm test -- app-shell map-page`
Expected: FAIL karena label lama.

- [ ] **Step 3: Perbarui label tanpa mengubah route**

Ganti label sidebar, judul Beranda, akses cepat, dan judul peta. Jangan menambah overlay petugas atau insiden langsung.

- [ ] **Step 4: Jalankan test**

Run: `cd apps/dashboard && npm test -- app-shell map-page`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add apps/dashboard/src/lib/navigation.ts apps/dashboard/src/layouts/AppShell.vue apps/dashboard/src/pages/OverviewPage.vue apps/dashboard/src/pages/MapPage.vue apps/dashboard/tests/unit
git commit -m "fix(dashboard): align navigation labels and static map copy"
```

---

### Task 7A: Dua dimensi sinkron mobile

**Files:**
- Modify: `apps/mobile/lib/features/sync/presentation/bloc/sync_state.dart:1-66`
- Modify: `apps/mobile/lib/features/sync/presentation/bloc/sync_bloc.dart:118-202`
- Modify: `apps/mobile/lib/features/shell/presentation/widgets/sync_banner.dart`, `sync_status_action.dart`
- Test: `apps/mobile/test/features/sync/`

**Interfaces:**
- Produces: `ConnectionState { connected, disconnected }` dan `SyncDataState { synced, pending, syncing, retrying, needsReview }`.
- Tidak pernah menggabungkan keduanya menjadi tujuh state saling eksklusif.

- [ ] **Step 1: Tulis test mapping dua dimensi**

```dart
test('offline with rejected item keeps needsReview visible', () {
  final state = SyncState(connection: disconnected, data: needsReview);
  expect(state.connectionLabel, 'Tidak ada koneksi');
  expect(state.dataLabel, 'Perlu tindak lanjut');
});
```

- [ ] **Step 2: Jalankan test untuk memastikan gagal**

Run: `cd apps/mobile && flutter test test/features/sync/`
Expected: FAIL karena state masih satu enum.

- [ ] **Step 3: Pisahkan state koneksi dari state data**

`needsReview` selalu diprioritaskan pada dimensi data. Banner koneksi tidak boleh menutupi `Perlu tindak lanjut`.

- [ ] **Step 4: Jalankan test dan analyze**

Run: `cd apps/mobile && flutter test test/features/sync/ && flutter analyze`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add apps/mobile/lib/features/sync apps/mobile/lib/features/shell/presentation/widgets/sync_banner.dart apps/mobile/lib/features/shell/presentation/widgets/sync_status_action.dart apps/mobile/test/features/sync
git commit -m "fix(mobile): separate connection and sync data state"
```

---

### Task 7B: Arsip, retensi, dan integritas referensi media outbox

**Files:**
- Modify: `apps/mobile/lib/core/database/app_database.dart:343-425,549-590`
- Modify: `apps/mobile/lib/core/database/dao/outbox_dao.dart`
- Modify: `apps/mobile/lib/core/database/dao/outbox_uploads_dao.dart`, `media_assets_dao.dart`
- Create: `apps/mobile/lib/features/sync/presentation/screens/sync_center_screen.dart`
- Create: `apps/mobile/lib/features/sync/presentation/widgets/sync_item_tile.dart`
- Test: `apps/mobile/test/core/database/schema_migration_test.dart`, `apps/mobile/test/features/sync/`

**Interfaces:**
- Produces: `archiveOutbox(id, reason)`, `deleteArchivedMetadata(id)`, `mediaReferenceCount(mediaAssetId)`, `deleteMediaFileIfUnreferenced(mediaAssetId)`.
- Mempertahankan `status`, `attempts`, `last_error`, `payload_json`, `archived_at`, dan referensi media.

- [ ] **Step 1: Tulis test dua item berbagi media**

```dart
test('media file survives until the last outbox reference is removed', () async {
  await archive(itemA);
  await deleteArchivedMetadata(itemA);
  expect(File(mediaPath).existsSync(), isTrue); // itemB masih merujuk
  await archive(itemB);
  await deleteArchivedMetadata(itemB);
  expect(File(mediaPath).existsSync(), isFalse);
});
```

- [ ] **Step 2: Jalankan test untuk memastikan gagal**

Run: `cd apps/mobile && flutter test test/features/sync/`
Expected: FAIL karena API arsip belum ada.

- [ ] **Step 3: Tambah kolom additive setelah v7**

Tambahkan `archived_at`, `archive_reason`, dan `error_code` bila Q-06/Q-13 disetujui. Jangan menghapus baris saat migrasi.

- [ ] **Step 4: Pisahkan hapus metadata dan hapus file**

Hapus metadata outbox hanya dari arsip setelah retensi. Sebelum menghapus file fisik, hitung referensi dari seluruh `outbox_uploads` dan item aktif/arsip. Bila tersisa, pertahankan file dan jelaskan di UI.

- [ ] **Step 5: Bangun pusat sinkronisasi read-only sampai keputusan**

Tampilkan `connection_state`, `sync_state`, daftar menunggu, perlu tindak lanjut, arsip, alasan dari `last_error`, `attempts`, waktu, status pengiriman asli, dan aksi yang disetujui. Jangan menampilkan arsip/hapus permanen sebagai fitur aktif sebelum Q-13 dan A-07 disetujui.

- [ ] **Step 6: Jalankan test migrasi dan analyze**

Run: `cd apps/mobile && flutter test test/core/database/schema_migration_test.dart test/features/sync/ && flutter analyze`
Expected: PASS.

- [ ] **Step 7: Commit**

```bash
git add apps/mobile/lib/core/database apps/mobile/lib/features/sync apps/mobile/test/core/database apps/mobile/test/features/sync
git commit -m "feat(mobile): protect outbox evidence across archive and retention"
```

---

### Task 8A: Keselamatan mulai duty/patroli dan state kartu tugas

**Files:**
- Modify: `apps/mobile/lib/features/duty/data/repositories/duty_repository_impl.dart:48-76`
- Modify: `apps/mobile/lib/features/patrol/data/repositories/patrol_repository_impl.dart:56-128`
- Modify: `apps/mobile/lib/features/tasks/presentation/screens/tasks_tab.dart:161-215,658-666`
- Modify: `apps/mobile/lib/features/tasks/presentation/widgets/round_progress_panel.dart`
- Test: `apps/mobile/test/features/duty/`, `apps/mobile/test/features/patrol/`, `apps/mobile/test/features/tasks/`

**Interfaces:**
- Tidak ada sesi duty `active` lokal sebelum server menerima `duty.started`; state lokal sementara adalah `pendingServer`.
- Tidak ada patroli aktif lokal sebelum duty server diterima.
- Menampilkan alasan blokir, konfirmasi konsekuensi check-out, dan teks kunci rute.

- [ ] **Step 1: Tulis test yang gagal**

```dart
test('offline duty start does not create an active local session', () async {
  when(connectivity.isOnline).thenReturn(false);
  await repository.checkIn(assignment);
  expect(await dutyDao.activeSession(), isNull);
});
```

Tambahkan test: patrol start ditolak bila duty belum diterima server; check-out di bawah target menampilkan konsekuensi `Tidak lengkap`; tombol mulai nonaktif menampilkan alasan; kartu tugas menampilkan kunci rute.

- [ ] **Step 2: Jalankan test untuk memastikan gagal**

Run: `cd apps/mobile && flutter test test/features/duty/ test/features/patrol/ test/features/tasks/`
Expected: FAIL karena sesi aktif lokal dibuat lebih dulu dan teks alasan belum ada.

- [ ] **Step 3: Tegakkan default Q-02**

Sampai Q-02 diputuskan, `Mulai tugas` memerlukan koneksi. Jangan menampilkan sesi duty aktif sebelum server menerima. Bila antrean offline dipertahankan sebagai usulan, gunakan state `Menunggu sinkronisasi` dan larang patroli dimulai.

- [ ] **Step 4: Blokir patroli sebelum duty diterima**

`startPatrolSession` harus memeriksa duty server-confirmed, bukan hanya baris lokal.

- [ ] **Step 5: Lengkapi state kartu tugas**

Tambahkan alasan blokir spesifik, dialog konsekuensi check-out di bawah target, helper `Selesaikan putaran atau hubungi supervisor` bila check-out tertahan, dan chip/teks `Rute dan target dikunci karena tugas sudah dimulai`.

- [ ] **Step 6: Jalankan test dan analyze**

Run: `cd apps/mobile && flutter test test/features/duty/ test/features/patrol/ test/features/tasks/ && flutter analyze`
Expected: PASS.

- [ ] **Step 7: Commit**

```bash
git add apps/mobile/lib/features/duty apps/mobile/lib/features/patrol apps/mobile/lib/features/tasks apps/mobile/test/features/duty apps/mobile/test/features/patrol apps/mobile/test/features/tasks
git commit -m "fix(mobile): enforce server-confirmed duty and task states"
```

---

### Task 8B: Shell, drawer, presence header, dan residual legacy

**Files:**
- Modify: `apps/mobile/lib/features/shell/presentation/screens/main_shell.dart:250-267,717-818`
- Modify: `apps/mobile/lib/features/shell/presentation/widgets/main_drawer.dart:120-175`
- Modify: `apps/mobile/lib/features/shell/presentation/widgets/identity_header.dart:44,103-206`
- Modify: `apps/mobile/lib/features/presence/data/presence_repository.dart:36-51`
- Test: `apps/mobile/test/features/shell/`, `apps/mobile/test/features/presence/`

**Interfaces:**
- Drawer `Jadwal & Tugas` membuka tab `Tugas`, bukan `TaskHistoryScreen`.
- Drawer memuat `Status Sinkronisasi` setelah Task 7A/7B tersedia.
- Header menampilkan `Online · <waktu>` dan indikator duty/patroli terpisah.

- [ ] **Step 1: Tulis test navigasi dan header**

```dart
testWidgets('Jadwal & Tugas opens the Tasks tab', (tester) async {
  await openDrawer(tester);
  await tester.tap(find.text('Jadwal & Tugas'));
  expect(find.byType(TasksTab), findsOneWidget);
  expect(find.byType(TaskHistoryScreen), findsNothing);
});
```

Tambahkan test bahwa header menampilkan waktu presence dan status duty terpisah, serta tidak ada entry pengguna ke `DutyHomeScreen`.

- [ ] **Step 2: Jalankan test untuk memastikan gagal**

Run: `cd apps/mobile && flutter test test/features/shell/ test/features/presence/`
Expected: FAIL karena drawer membuka `TaskHistoryScreen` dan header hanya `On`/`Off`.

- [ ] **Step 3: Perbaiki drawer dan mapping legacy**

Arahkan `Jadwal & Tugas` ke tab `Tugas`; tambahkan `Status Sinkronisasi` hanya jika layarnya ada. Hapus mapping pengguna ke `DutyHomeScreen`; file legacy tetap sampai referensi internal aman.

- [ ] **Step 4: Pisahkan presence dan duty di header**

Tampilkan freshness presence dan indikator `Belum mulai tugas`, `Sedang bertugas`, `Sedang patroli`, atau `Selesai`. Jangan memakai presence sebagai status tugas.

- [ ] **Step 5: Pertahankan label presence lama**

`On Duty`/`Off Duty` tetap default sampai Q-12 disetujui. Jangan menambahkan `Siaga` sebagai label aktif.

- [ ] **Step 6: Jalankan test dan analyze**

Run: `cd apps/mobile && flutter test test/features/shell/ test/features/presence/ && flutter analyze`
Expected: PASS.

- [ ] **Step 7: Commit**

```bash
git add apps/mobile/lib/features/shell apps/mobile/lib/features/presence apps/mobile/test/features/shell apps/mobile/test/features/presence
git commit -m "fix(mobile): align shell navigation and presence header"
```

---

### Task 8C: GPS semua laporan, validasi prioritas, dan copy feed

**Files:**
- Modify: `apps/mobile/lib/features/incident/presentation/screens/incident_report_screen.dart:144-181,324-429`
- Modify: `apps/mobile/lib/features/incident/presentation/screens/incident_feed_screen.dart:110-113`
- Test: `apps/mobile/test/features/incident/`

**Interfaces:**
- `_captureLocation()` dipanggil untuk laporan teks saja dan gagal secara best-effort.
- Simpan dinonaktifkan bila prioritas wajib tidak tersedia.

- [ ] **Step 1: Tulis test yang gagal**

Uji laporan tanpa foto tetap mencoba lokasi; izin gagal tidak memblokir simpan; daftar prioritas kosong menonaktifkan simpan dengan pesan jelas; subjudul feed adalah `Laporan insiden yang dapat Anda lihat`.

- [ ] **Step 2: Jalankan test untuk memastikan gagal**

Run: `cd apps/mobile && flutter test test/features/incident/`
Expected: FAIL.

- [ ] **Step 3: Ambil lokasi tanpa syarat foto**

Panggil `_captureLocation()` untuk semua laporan. Bila gagal, simpan dengan `Lokasi tidak tersedia`.

- [ ] **Step 4: Validasi prioritas dan perbaiki copy feed**

Tampilkan pesan `Prioritas belum tersinkron. Tarik data saat online.` dan nonaktifkan simpan bila prioritas wajib tidak tersedia.

- [ ] **Step 5: Jalankan test dan analyze**

Run: `cd apps/mobile && flutter test test/features/incident/ && flutter analyze`
Expected: PASS.

- [ ] **Step 6: Commit**

```bash
git add apps/mobile/lib/features/incident apps/mobile/test/features/incident
git commit -m "fix(mobile): capture report location and validate priority"
```

---

### Task 9: Kontrak fixture lintas platform dan pembaruan E2E

**Files:**
- Create: `apps/dashboard/tests/fixtures/incident-status-ack.json`, `apps/mobile/test/fixtures/incident-status-ack.json`
- Modify: `apps/dashboard/tests/e2e/functional-redesign.mjs`
- Modify: `apps/dashboard/tests/unit/*`, `apps/mobile/test/**/*`, `apps/server/tests/**/*`
- Test: seluruh suite

**Interfaces:**
- Fixture berisi enam status kanonik, label Indonesia, ikon, dan aturan ack. Kedua klien membaca salinan yang diverifikasi test paritas.

- [ ] **Step 1: Tulis test paritas fixture**

Assert bahwa kedua fixture memiliki kunci dan nilai yang sama, dan tidak memuat `acknowledged` sebagai status insiden.

- [ ] **Step 2: Jalankan test untuk memastikan gagal**

Run: `cd apps/dashboard && npm test -- fixture`
Expected: FAIL karena fixture belum ada.

- [ ] **Step 3: Perbarui E2E ke label dan IA terkini**

Ganti asersi halaman penugasan lama dengan alur `Jadwal` inline dan modal adaptif. Jangan mengubah copy aplikasi agar cocok dengan E2E lama.

- [ ] **Step 4: Jalankan verifikasi penuh**

Run:
```bash
cd apps/server && php artisan test
cd ../dashboard && npm test && npm run build
cd ../mobile && flutter test && flutter analyze
```
Expected: semua lulus; simpan output sebagai bukti.

- [ ] **Step 5: Commit**

```bash
git add apps/dashboard/tests apps/mobile/test apps/server/tests
git commit -m "test: add cross-platform incident contract fixtures"
```

## Self-Review

- **Spec coverage:** Setiap temuan P0/P1 di blueprint memiliki task atau gerbang eksplisit: status/ack (Task 1-3), batch Q-11 dan Q-10 (Task 4), permukaan Jadwal (Task 4B), ringkasan Beranda/Laporan (Task 5), Personel & Tugas dan IA (Task 6/6B), dua dimensi sinkron dan bukti outbox (Task 7A/7B), keselamatan duty/patroli, shell, dan laporan mobile (Task 8A/8B/8C), fixture/E2E (Task 9). Q-08 tidak memiliki task karena belum ada sinyal server yang disetujui.
- **Gate check:** Q-01, Q-02, Q-03, Q-07, Q-09, Q-11, Q-12, Q-13 tetap pending. Task yang menyentuhnya harus berhenti pada fallback aman atau menunggu keputusan tercatat.
- **Type consistency:** `assignment_id`, `guard_user_id`, `acknowledgement_state`, `connection_state`, `sync_state`, dan `archived_at` dipakai konsisten.
- **No fake availability:** Aksi arsip/hapus permanen, transisi status penuh, batch atomik, dan idempotency key tetap ditandai sebagai usulan atau pending.
- **Proportion:** Plan ini hanya memuat kontrak, test, dan perubahan minimum; tidak mendesain ulang blueprint atau memperluas fitur.
