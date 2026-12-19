# Flutter Field, Sync, and Legacy Retirement Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Menjadikan tab Tugas satu jalur duty/patroli yang server-confirmed, memisahkan status koneksi dari status sinkronisasi, melindungi bukti outbox, mengambil GPS secara best-effort, dan memensiunkan navigasi legacy tanpa menghapus bukti atau file yang masih direferensikan.

**Architecture:** Sesi lokal tidak boleh terlihat aktif sebelum server menerima duty atau patroli. `connection_state` dan `sync_state` adalah dua dimensi terpisah. Pusat sinkronisasi membaca outbox dari SQLite, bukan hanya hasil push terakhir. Arsip adalah state non-destruktif; file media hanya dihapus setelah tidak ada referensi dari item aktif maupun arsip.

**Tech Stack:** Flutter, Dart, Drift/SQLite, flutter_bloc, flutter_test.

**Spec:** `SEC_PAT_UX_BLUEPRINT.md` bagian 7, 9, 11, 16, dan 21.

## Global Constraints

- Jangan menambah dependensi UI atau mengganti sistem visual glass.
- Status eksekusi penugasan tetap turunan server dan read-only.
- Patroli individual; satu patroli berjalan per duty.
- Jangan menampilkan sesi duty atau patroli aktif sebelum server menerima.
- Jangan menghapus bukti outbox saat logout, clear cache, atau migrasi.
- Jangan menghapus file media yang masih direferensikan item outbox lain.
- GPS best-effort tidak boleh memblokir simpan laporan.
- Label presence `Siaga` menunggu Q-12; pertahankan label lama.
- Q-02, Q-06, Q-12, dan Q-13 tetap pending sampai keputusan tercatat.

## Review Focus

- Mulai tugas offline membuat kartu tugas terlihat aktif padahal server belum menerima.
- Patroli dimulai sebelum duty start diterima.
- Item outbox ditolak hilang dari header setelah aplikasi restart.
- Satu file media dipakai dua item: menghapus satu arsip memutus bukti item lain.
- Laporan teks saja tidak mencoba GPS.
- Drawer atau fallback shell masih membuka layar legacy.

## Audit Snapshot

| Area | Kondisi blueprint | Bukti saat ini | Verdict |
| --- | --- | --- | --- |
| Mulai duty offline | Wajib koneksi sampai Q-02 diputuskan; tidak ada sesi aktif palsu | `duty_repository_impl.dart:48-76` menyisipkan duty `active` lokal dan mengantrekan outbox tanpa cek koneksi | GAP |
| Mulai patroli | Hanya setelah duty diterima | `patrol_repository_impl.dart:56-128` membuat sesi patroli lokal tanpa memastikan duty server-confirmed | GAP |
| Tab Tugas state | Alasan blokir, kunci rute, konsekuensi check-out, nomor putaran | `tasks_tab.dart:161-215,658-666` belum menampilkan alasan/konsekuensi; `round_progress_panel.dart:7-42` belum menampilkan nomor putaran | GAP |
| Dua dimensi sinkron | 2 label koneksi + 5 label data | `sync_state.dart:3` memakai satu enum `SyncStatus`; `sync_bloc.dart:180-202` menimpa state data dengan `offline` | GAP |
| Pusat sinkronisasi | Layar pusat dari header/drawer | Tidak ada layar pusat; `main_drawer.dart:153-175` tanpa entry; header memicu sync langsung | GAP |
| Item ditolak setelah restart | Tetap terlihat di `Perlu tindak lanjut` | `outbox_dao.dart:67-73` menghitung hanya `pending`; state `needsReview` berasal dari hasil push terakhir | GAP |
| Attempt item ditolak | Jumlah percobaan akurat | `outbox_dao.dart:46-53` tidak menambah `attempts` saat rejected; `:55-65` hanya untuk retry | GAP |
| Kolom arsip/retensi | Arsip, alasan, retensi setelah A-07/Q-13 | `app_database.dart:343-365` belum punya `archived_at`, `archive_reason`, atau `error_code` | GAP |
| Referensi media | Jangan hapus file yang masih dipakai | `app_database.dart:369-425` memiliki `media_assets.file_path` dan `outbox_uploads.media_asset_id`; belum ada pemeriksaan referensi | GAP untuk hapus aman |
| Penghapusan outbox | Tidak ada penghapusan diam-diam | `outbox_dao.dart:9-109` hanya insert, query, dan update | MATCH |
| GPS laporan | Best-effort untuk semua laporan | `incident_report_screen.dart:180` hanya mengambil lokasi bila ada foto | GAP |
| Pensiun legacy | Tidak ada akses pengguna ke legacy | `main_shell.dart:254-261` masih memetakan index 0 ke `DutyHomeScreen`; `duty_home_screen.dart:66,327` masih membuka layar lama | GAP residual |
| Drawer | `Jadwal & Tugas` membuka tab Tugas | `main_drawer.dart:153-154` membuka `TaskHistoryScreen` | GAP |

## Decision Register

| Item | Status | Dampak ke rencana |
| --- | --- | --- |
| Q-02 mulai tugas offline | Pending | Task 1 memakai default wajib koneksi |
| Q-06 persistensi alasan outbox | Verifikasi teknis | Task 5 memakai `last_error` yang ada |
| Q-12 copy presence | Pending | Task 7 mempertahankan label lama |
| Q-13 retensi dan hapus permanen | Pending | Task 5 menyediakan arsip/retensi hanya setelah disetujui |
| A-07 migrasi lokal arsip | Pending | Task 5 |
| A-11 status `incomplete`/`missed` di mobile | Additive | Task 2 |

---

### Task 1: Duty dan patroli hanya aktif setelah server menerima

**Files:**
- Modify: `apps/mobile/lib/features/duty/data/repositories/duty_repository_impl.dart:48-76`
- Modify: `apps/mobile/lib/features/patrol/data/repositories/patrol_repository_impl.dart:56-128`
- Modify: `apps/mobile/lib/features/tasks/presentation/screens/tasks_tab.dart:658-666`
- Test: `apps/mobile/test/features/duty/data/repositories/duty_repository_test.dart`
- Test: `apps/mobile/test/features/patrol/data/repositories/patrol_repository_outbox_test.dart`
- Test: `apps/mobile/test/features/tasks/presentation/tasks_tab_test.dart`

**Interfaces:**
- Produces: state duty lokal `pendingServer` sebelum receipt server; tidak ada baris `active` sebelum `duty.started` diterima.
- Produces: `startPatrolSession` menolak bila duty belum server-confirmed.

- [ ] **Step 1: Tulis test yang gagal**

```dart
test('offline duty start does not create an active local session', () async {
  when(connectivity.isOnline).thenReturn(false);
  await repository.checkIn(assignment);
  expect(await dutyDao.activeSession(), isNull);
});
```

Tambahkan test patroli ditolak saat duty masih `pendingServer`.

- [ ] **Step 2: Jalankan test untuk memastikan gagal**

Run: `cd apps/mobile && flutter test test/features/duty/data/repositories/ test/features/patrol/data/repositories/`
Expected: FAIL karena sesi aktif lokal dibuat lebih dulu.

- [ ] **Step 3: Tegakkan default Q-02**

Tombol `Mulai tugas` nonaktif tanpa koneksi dengan alasan `Mulai tugas memerlukan koneksi internet`. Jangan membuat duty `active` lokal. Bila antrean offline dipertahankan sebagai usulan, gunakan state `Menunggu sinkronisasi` dan jangan izinkan patroli dimulai.

- [ ] **Step 4: Blokir patroli sebelum duty diterima**

Periksa status duty server-confirmed, bukan hanya keberadaan baris lokal.

- [ ] **Step 5: Jalankan test dan analyze**

Run: `cd apps/mobile && flutter test test/features/duty/ test/features/patrol/ test/features/tasks/ && flutter analyze`
Expected: PASS.

- [ ] **Step 6: Commit**

```bash
git add apps/mobile/lib/features/duty apps/mobile/lib/features/patrol apps/mobile/lib/features/tasks apps/mobile/test/features/duty apps/mobile/test/features/patrol apps/mobile/test/features/tasks
git commit -m "fix(mobile): require server-confirmed duty before patrol"
```

---

### Task 2: State kartu Tugas dan keselamatan check-out

**Files:**
- Modify: `apps/mobile/lib/features/tasks/presentation/screens/tasks_tab.dart:161-215`
- Modify: `apps/mobile/lib/features/tasks/presentation/widgets/round_progress_panel.dart`
- Modify: `apps/mobile/lib/features/tasks/domain/schedule_status.dart`
- Modify: `apps/mobile/lib/features/sync/data/repositories/sync_pull_processor.dart:552-632`
- Test: `apps/mobile/test/features/tasks/presentation/tasks_tab_test.dart`

**Interfaces:**
- Produces: status turunan read-only `not_started`, `on_duty`, `patrolling`, `completed`, `incomplete`, `missed`, `cancelled` pada data penugasan lokal bila payload tersedia.
- Produces: dialog check-out yang menyebut konsekuensi `Tidak lengkap`.

- [ ] **Step 1: Tulis widget test yang gagal**

Uji: alasan blokir tampil; `Tidak lengkap` dan `Terlewat` tampil; dialog check-out di bawah target tampil; panel menampilkan `Putaran n dari target`; chip kunci rute tampil setelah duty dimulai.

- [ ] **Step 2: Jalankan test untuk memastikan gagal**

Run: `cd apps/mobile && flutter test test/features/tasks/presentation/tasks_tab_test.dart`
Expected: FAIL.

- [ ] **Step 3: Pull status turunan**

Baca `execution_status` additive dari payload penugasan bila tersedia. Jangan menghitung status manual di klien.

- [ ] **Step 4: Tampilkan alasan dan konsekuensi**

Gunakan copy spesifik: `Aktifkan presence terlebih dahulu`, `Di luar jendela waktu`, `Jadwal belum diterbitkan`, `Mulai tugas memerlukan koneksi`, `Selesaikan putaran atau hubungi supervisor`.

- [ ] **Step 5: Lengkapi panel putaran**

Tampilkan nomor putaran dari server atau state sesi yang tersinkron. Jangan mengarang nomor bila belum tersedia; tampilkan state belum tersedia.

- [ ] **Step 6: Jalankan test dan analyze**

Run: `cd apps/mobile && flutter test test/features/tasks/ && flutter analyze`
Expected: PASS.

- [ ] **Step 7: Commit**

```bash
git add apps/mobile/lib/features/tasks apps/mobile/lib/features/sync/data/repositories/sync_pull_processor.dart apps/mobile/test/features/tasks
git commit -m "fix(mobile): surface derived task states and checkout consequences"
```

---

### Task 3: Pisahkan koneksi dari status sinkronisasi

**Files:**
- Modify: `apps/mobile/lib/features/sync/presentation/bloc/sync_state.dart:1-66`
- Modify: `apps/mobile/lib/features/sync/presentation/bloc/sync_bloc.dart:118-202`
- Modify: `apps/mobile/lib/features/shell/presentation/widgets/sync_banner.dart:15-110`
- Modify: `apps/mobile/lib/features/shell/presentation/widgets/sync_status_action.dart:11-95`
- Test: `apps/mobile/test/features/sync/presentation/sync_state_test.dart`

**Interfaces:**
- Produces: `ConnectionState { connected, disconnected }`
- Produces: `SyncDataState { synced, pending, syncing, retrying, needsReview }`
- Tidak ada enum gabungan tujuh state.

- [ ] **Step 1: Tulis test dua dimensi**

```dart
test('offline with rejected item keeps needsReview visible', () {
  const state = SyncState(connection: disconnected, data: needsReview);
  expect(state.connectionLabel, 'Tidak ada koneksi');
  expect(state.dataLabel, 'Perlu tindak lanjut');
});
```

- [ ] **Step 2: Jalankan test untuk memastikan gagal**

Run: `cd apps/mobile && flutter test test/features/sync/presentation/sync_state_test.dart`
Expected: FAIL karena state masih satu enum.

- [ ] **Step 3: Pisahkan state**

Perbarui event connectivity agar hanya mengubah dimensi koneksi. `needsReview` selalu bertahan di dimensi data.

- [ ] **Step 4: Render dua label**

Banner dan header menampilkan koneksi lalu data. Jangan menutupi `Perlu tindak lanjut` dengan banner offline.

- [ ] **Step 5: Jalankan test dan analyze**

Run: `cd apps/mobile && flutter test test/features/sync/ && flutter analyze`
Expected: PASS.

- [ ] **Step 6: Commit**

```bash
git add apps/mobile/lib/features/sync apps/mobile/lib/features/shell/presentation/widgets/sync_banner.dart apps/mobile/lib/features/shell/presentation/widgets/sync_status_action.dart apps/mobile/test/features/sync
git commit -m "fix(mobile): separate connection and sync data state"
```

---

### Task 4: Pusat sinkronisasi dan visibilitas item ditolak

**Files:**
- Create: `apps/mobile/lib/features/sync/presentation/screens/sync_center_screen.dart`
- Create: `apps/mobile/lib/features/sync/presentation/widgets/sync_item_tile.dart`
- Modify: `apps/mobile/lib/features/shell/presentation/screens/main_shell.dart:815-817`
- Modify: `apps/mobile/lib/features/shell/presentation/widgets/main_drawer.dart:153-175`
- Modify: `apps/mobile/lib/core/database/dao/outbox_dao.dart:67-79`
- Test: `apps/mobile/test/features/sync/presentation/sync_center_test.dart`

**Interfaces:**
- Produces: daftar menunggu, perlu tindak lanjut, arsip, dan selesai terbaru.
- `rejectedCount` dihitung dari tabel outbox, bukan hanya hasil push terakhir.

- [ ] **Step 1: Tulis widget test yang gagal**

Uji item `rejected` tetap tampil setelah restart state bloc, alasan `last_error` terlihat, dan nonaktifnya aksi arsip sebelum migrasi.

- [ ] **Step 2: Jalankan test untuk memastikan gagal**

Run: `cd apps/mobile && flutter test test/features/sync/presentation/sync_center_test.dart`
Expected: FAIL karena layar belum ada.

- [ ] **Step 3: Tambah query rejected dan pending**

Hitung kedua kategori dari database. Jangan menyimpulkan rejected dari `SyncResult` terakhir.

- [ ] **Step 4: Buat layar pusat**

Tampilkan ringkasan dua dimensi, waktu sinkron terakhir, alasan, `attempts`, referensi entitas, dan aksi aman yang tersedia.

- [ ] **Step 5: Hubungkan header dan drawer**

Header membuka pusat, bukan langsung memaksa sync. Drawer menambahkan `Status Sinkronisasi`.

- [ ] **Step 6: Jalankan test dan analyze**

Run: `cd apps/mobile && flutter test test/features/sync/ && flutter analyze`
Expected: PASS.

- [ ] **Step 7: Commit**

```bash
git add apps/mobile/lib/features/sync apps/mobile/lib/features/shell apps/mobile/lib/core/database/dao/outbox_dao.dart apps/mobile/test/features/sync
git commit -m "feat(mobile): add sync center with durable rejected items"
```

---

### Task 5: Perlindungan bukti outbox, arsip, dan retensi media

**Files:**
- Modify: `apps/mobile/lib/core/database/app_database.dart:343-425,549-641`
- Modify: `apps/mobile/lib/core/database/dao/outbox_dao.dart:37-65`
- Modify: `apps/mobile/lib/core/database/dao/outbox_uploads_dao.dart`
- Modify: `apps/mobile/lib/core/database/dao/media_assets_dao.dart`
- Modify: `apps/mobile/lib/features/sync/presentation/screens/sync_center_screen.dart`
- Test: `apps/mobile/test/core/database/schema_migration_test.dart`, `apps/mobile/test/features/sync/presentation/outbox_archive_test.dart`

**Interfaces:**
- Produces: `archiveOutbox(id, reason)`
- Produces: `deleteArchivedMetadata(id)`
- Produces: `mediaReferenceCount(mediaAssetId)`
- Produces: `deleteMediaFileIfUnreferenced(mediaAssetId)`
- `markOutboxRejected` menambah `attempts` dengan benar.

- [ ] **Step 1: Tulis test dua item berbagi media**

```dart
test('media survives until the last outbox reference is removed', () async {
  await archive(itemA);
  await deleteArchivedMetadata(itemA);
  expect(File(mediaPath).existsSync(), isTrue);
  await archive(itemB);
  await deleteArchivedMetadata(itemB);
  expect(File(mediaPath).existsSync(), isFalse);
});
```

- [ ] **Step 2: Jalankan test untuk memastikan gagal**

Run: `cd apps/mobile && flutter test test/features/sync/presentation/outbox_archive_test.dart`
Expected: FAIL karena API arsip belum ada.

- [ ] **Step 3: Tambah kolom additive**

Setelah Q-06/Q-13 disetujui, tambah `archived_at`, `archive_reason`, dan `error_code` bila diperlukan. Jangan menghapus baris saat migrasi.

- [ ] **Step 4: Pisahkan metadata dari file fisik**

Hapus metadata hanya dari arsip sesuai retensi. Hitung referensi `outbox_uploads` ke `media_assets` dari seluruh item aktif dan arsip sebelum menghapus file.

- [ ] **Step 5: Tampilkan aksi sesuai keputusan**

Sebelum A-07/Q-13 disetujui, tampilkan `Lihat alasan` dan `Coba lagi` yang aman saja. Jangan tampilkan `Arsipkan bukti` atau `Hapus permanen` sebagai fitur aktif.

- [ ] **Step 6: Jalankan test migrasi dan analyze**

Run: `cd apps/mobile && flutter test test/core/database/ test/features/sync/ && flutter analyze`
Expected: PASS.

- [ ] **Step 7: Commit**

```bash
git add apps/mobile/lib/core/database apps/mobile/lib/features/sync apps/mobile/test/core/database apps/mobile/test/features/sync
git commit -m "feat(mobile): protect outbox evidence across archive and retention"
```

---

### Task 6: GPS best-effort untuk semua laporan insiden

**Files:**
- Modify: `apps/mobile/lib/features/incident/presentation/screens/incident_report_screen.dart:144-181`
- Modify: `apps/mobile/lib/features/incident/presentation/screens/incident_report_screen.dart:324-429`
- Test: `apps/mobile/test/features/incident/presentation/incident_report_screen_test.dart`

**Interfaces:**
- `_captureLocation()` dipanggil untuk laporan teks saja.
- Simpan nonaktif bila prioritas wajib tidak tersedia.

- [ ] **Step 1: Tulis test yang gagal**

Uji laporan tanpa foto tetap mencoba lokasi; izin gagal tidak memblokir simpan; prioritas kosong menonaktifkan simpan dengan pesan jelas.

- [ ] **Step 2: Jalankan test untuk memastikan gagal**

Run: `cd apps/mobile && flutter test test/features/incident/presentation/incident_report_screen_test.dart`
Expected: FAIL.

- [ ] **Step 3: Panggil lokasi tanpa syarat foto**

Bila gagal, simpan dengan `Lokasi tidak tersedia`.

- [ ] **Step 4: Validasi prioritas**

Tampilkan `Prioritas belum tersinkron. Tarik data saat online.` dan nonaktifkan simpan bila prioritas wajib tidak tersedia.

- [ ] **Step 5: Jalankan test dan analyze**

Run: `cd apps/mobile && flutter test test/features/incident/ && flutter analyze`
Expected: PASS.

- [ ] **Step 6: Commit**

```bash
git add apps/mobile/lib/features/incident/presentation/screens/incident_report_screen.dart apps/mobile/test/features/incident/presentation/incident_report_screen_test.dart
git commit -m "fix(mobile): capture incident location without requiring photos"
```

---

### Task 7: Pensiun navigasi legacy dan copy presence kondisional

**Files:**
- Modify: `apps/mobile/lib/features/shell/presentation/screens/main_shell.dart:250-267`
- Modify: `apps/mobile/lib/features/shell/presentation/widgets/main_drawer.dart:120-175`
- Modify: `apps/mobile/lib/features/shell/presentation/widgets/identity_header.dart:103-142`
- Test: `apps/mobile/test/features/shell/presentation/screens/main_shell_test.dart`

**Interfaces:**
- Drawer `Jadwal & Tugas` membuka tab `Tugas`.
- Tidak ada entry pengguna ke `DutyHomeScreen` atau `PatrolScreen`.
- Header menampilkan presence dengan waktu dan status duty terpisah.

- [ ] **Step 1: Tulis test navigasi yang gagal**

```dart
testWidgets('Jadwal & Tugas opens the Tasks tab', (tester) async {
  await openDrawer(tester);
  await tester.tap(find.text('Jadwal & Tugas'));
  expect(find.byType(TasksTab), findsOneWidget);
  expect(find.byType(TaskHistoryScreen), findsNothing);
});
```

Tambahkan test tidak ada `DutyHomeScreen` dari shell.

- [ ] **Step 2: Jalankan test untuk memastikan gagal**

Run: `cd apps/mobile && flutter test test/features/shell/`
Expected: FAIL.

- [ ] **Step 3: Hapus mapping pengguna ke legacy**

Arahkan drawer ke tab Tugas. Jangan hapus file legacy sebelum referensi internal dan test bersih.

- [ ] **Step 4: Pisahkan header presence dan duty**

Tampilkan `Online · <waktu>` dan indikator tugas terpisah. Pertahankan label `On Duty`/`Off Duty` sampai Q-12 disetujui.

- [ ] **Step 5: Jalankan test dan analyze**

Run: `cd apps/mobile && flutter test test/features/shell/ && flutter analyze`
Expected: PASS.

- [ ] **Step 6: Commit**

```bash
git add apps/mobile/lib/features/shell apps/mobile/test/features/shell
git commit -m "fix(mobile): retire legacy shell navigation"
```

---

### Task 8: Verifikasi terpadu

**Files:**
- Test: seluruh suite mobile

- [ ] **Step 1: Jalankan suite penuh**

```bash
cd apps/mobile
flutter test
flutter analyze
```

Expected: semua lulus dan analyzer bersih.

- [ ] **Step 2: Periksa bukti kunci**

Pastikan test membuktikan: tidak ada duty aktif lokal saat offline; patroli diblokir sebelum duty diterima; item rejected tetap terlihat setelah restart; media bersama tidak terhapus; GPS dicoba tanpa foto; legacy tidak dapat diakses pengguna.

- [ ] **Step 3: Catat hasil**

Catat perintah, output, dan file test per fokus. Jangan menandai Q-02, Q-06, Q-12, atau Q-13 selesai.

## Self-Review

- **Spec coverage:** Tab Tugas dan duty/patroli (Task 1, 2), pusat sinkronisasi dan dua dimensi (Task 3, 4), perlindungan outbox (Task 5), GPS (Task 6), legacy dan presence (Task 7), verifikasi (Task 8).
- **Gate check:** Q-02, Q-06, Q-12, dan Q-13 tetap pending. Task memakai default aman.
- **Type consistency:** `connection_state`, `sync_state`, `pendingServer`, `archived_at`, `mediaReferenceCount`, dan `acknowledgement_state` dari rencana insiden tidak digabung.
- **No fake availability:** Arsip/hapus permanen dan antrean duty offline tidak diklaim tersedia sebelum disetujui.
- **Business rules preserved:** Patroli individual, satu sesi berjalan, status turunan server, supervisor tunggal, dan tidak ada pelacakan live.
