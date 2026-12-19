# Flutter Incident Status and Acknowledgement Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Menyatukan enam status insiden kanonik, memisahkan acknowledgement dari status, membatasi konfirmasi ke penerima yang berhak, memperbaiki feed/filter, dan memigrasikan SQLite v7 tanpa kehilangan data.

**Architecture:** `incidents.status` tetap berisi status kanonik dari server. State acknowledgement disimpan di kolom terpisah pada baris insiden lokal dan hanya berubah melalui alur ack, bukan melalui `status`. `can_acknowledge` dari detail server menjadi satu-satunya dasar tombol konfirmasi. Migrasi v8 bersifat additive dan mempertahankan semua baris.

**Tech Stack:** Flutter, Dart, Drift/SQLite, flutter_test.

**Spec:** `SEC_PAT_UX_BLUEPRINT.md` bagian 10.1, 10.6, 10.7, 12.1, dan 21.

## Global Constraints

- Enam status insiden: `submitted`, `verified`, `in_progress`, `resolved`, `closed`, `rejected`.
- `acknowledged` tidak pernah menjadi nilai `incidents.status`.
- Acknowledgement tidak mengubah status insiden.
- Hanya penerima yang berhak dapat melihat aksi konfirmasi.
- Label `Siaga` menunggu Q-12; jangan mengubah copy presence dalam pekerjaan ini.
- Q-04 dan Q-09 tetap pending. Jangan menambah field list atau menggabungkan `verified` ke `Diproses` tanpa keputusan.
- Jangan menghapus atau menulis ulang baris bukti saat migrasi.
- Jangan mengubah payload server atau endpoint pada lingkup Flutter ini.

## Review Focus

- Baris lama dengan `status = acknowledged`: setelah migrasi harus menjadi status kanonik plus state ack, bukan hilang atau tetap `acknowledged`.
- Database v6 tanpa tabel `incidents`: langkah migrasi v8 tidak boleh gagal.
- Detail dari cache tanpa `can_acknowledge`: tombol konfirmasi tidak boleh muncul berdasarkan asumsi.
- Konfirmasi ganda: satu event outbox saja sampai state berubah.
- Penolakan 4xx terminal: state ack menjadi `rejected` dengan alasan, bukan retry loop.

---

### Task 1: Modul status kanonik dan pemetaan UI

**Files:**
- Create: `apps/mobile/lib/features/incident/domain/incident_status.dart`
- Modify: `apps/mobile/lib/features/incident/domain/entities/incident.dart:6`
- Modify: `apps/mobile/lib/features/incident/presentation/widgets/incident_status_pill.dart:9-25`
- Modify: `apps/mobile/lib/core/database/dao/incidents_dao.dart:42-54`
- Test: `apps/mobile/test/features/incident/domain/incident_status_test.dart`

**Interfaces:**
- Produces: `enum IncidentStatus { submitted, verified, inProgress, resolved, closed, rejected }`
- Produces: `IncidentStatus.fromWire(String)`, `wire`, `label`, dan `isOpen`.
- `Incident.status` tetap `String` untuk kompatibilitas database; UI wajib memakai modul ini.

- [ ] **Step 1: Tulis test pemetaan yang gagal**

```dart
test('acknowledged bukan status insiden', () {
  expect(IncidentStatus.fromWire('acknowledged'), isNull);
});
test('enam status kanonik dipetakan', () {
  expect(IncidentStatus.values.map((s) => s.wire).toSet(), {
    'submitted', 'verified', 'in_progress', 'resolved', 'closed', 'rejected',
  });
});
```

- [ ] **Step 2: Jalankan test untuk memastikan gagal**

Run: `cd apps/mobile && flutter test test/features/incident/domain/incident_status_test.dart`
Expected: FAIL karena modul belum ada.

- [ ] **Step 3: Implementasikan modul status**

`fromWire` mengembalikan `null` untuk nilai tidak dikenal, termasuk `acknowledged`. `isOpen` bernilai benar untuk `submitted`, `verified`, dan `in_progress`.

- [ ] **Step 4: Ganti literal status di pill dan DAO**

Pill memakai `IncidentStatus`. DAO `getOpenIncidents` dan `getOpenIncidentsForPriority` memakai tiga status aktif, sehingga `verified` tidak hilang. Hapus semua cabang `acknowledged` dari pemetaan status.

- [ ] **Step 5: Jalankan test**

Run: `cd apps/mobile && flutter test test/features/incident/domain/incident_status_test.dart && flutter analyze`
Expected: PASS.

- [ ] **Step 6: Commit**

```bash
git add apps/mobile/lib/features/incident/domain/incident_status.dart apps/mobile/lib/features/incident/domain/entities/incident.dart apps/mobile/lib/features/incident/presentation/widgets/incident_status_pill.dart apps/mobile/lib/core/database/dao/incidents_dao.dart apps/mobile/test/features/incident/domain/incident_status_test.dart
git commit -m "refactor(mobile): centralize canonical incident statuses"
```

---

### Task 2: Migrasi SQLite v7 ke v8 untuk acknowledgement

**Files:**
- Modify: `apps/mobile/lib/core/database/app_database.dart:314-340,548-641`
- Modify: `apps/mobile/lib/features/incident/data/datasources/incident_local_datasource.dart`
- Test: `apps/mobile/test/core/database/schema_migration_test.dart:17-18`
- Test: `apps/mobile/test/core/database/incident_schema_v7_test.dart` (baru)
- Test: `apps/mobile/test/core/database/assignment_routes_schema_v7_test.dart` (regresi v6)

**Interfaces:**
- Adds to `Incidents`: `acknowledgementState` (default `none`), `canAcknowledge` (default false), `acknowledgedAtDevice` (nullable), `acknowledgementError` (nullable).
- Produces: `IncidentLocalDataSource.updateAcknowledgement(...)`.
- `schemaVersion` menjadi `8`.

- [ ] **Step 1: Tulis test migrasi v7 ke v8 yang gagal**

Buat database minimal v7 dengan tabel `incidents` berbentuk v7, satu baris `status = acknowledged` dan satu baris `submitted`, lalu set `PRAGMA user_version = 7`.

```dart
final ack = await database.incidentsDao.getIncident('old-ack');
expect(ack!.status, 'submitted');
expect(ack.acknowledgementState, 'none');
final normal = await database.incidentsDao.getIncident('old-normal');
expect(normal!.status, 'submitted');
expect(normal.acknowledgementState, 'none');
```

Tambahkan kasus kedua: baris `acknowledged` dengan outbox `incident.acknowledged` berstatus `pending` harus bermigrasi ke `syncing`, dan kasus `synced` ke `acknowledged`.

- [ ] **Step 2: Jalankan test untuk memastikan gagal**

Run: `cd apps/mobile && flutter test test/core/database/incident_schema_v7_test.dart`
Expected: FAIL karena kolom ack belum ada dan `schemaVersion` masih 7.

- [ ] **Step 3: Tambah kolom additive dan bump versi**

Tambahkan empat kolom pada `Incidents`, lalu `if (from < 8)` di `onUpgrade`. Sebelum `m.addColumn`, periksa `sqlite_master` bahwa tabel `incidents` ada, mengikuti pola migrasi v7. Ini menjaga test v6 yang tidak membuat tabel incidents.

- [ ] **Step 4: Migrasikan baris acknowledged tanpa kehilangan data**

Jangan menebak hasil ack. Gunakan baris outbox terakhir untuk insiden tersebut:

- event `incident.acknowledged` berstatus `pending`: `acknowledgement_state = 'syncing'`
- event berstatus `synced`: `acknowledgement_state = 'acknowledged'`
- event berstatus `rejected`: `acknowledgement_state = 'rejected'` dan salin `last_error`
- tidak ada event: `acknowledgement_state = 'none'`

Pada semua baris `status = 'acknowledged'`, set `status = 'submitted'` sebagai fallback aman dan `can_acknowledge = 0`. Pull berikutnya merekonsiliasi status kanonik dari server. Jangan mengubah baris lain.

- [ ] **Step 5: Tambah method update ack pada local datasource**

```dart
Future<void> updateAcknowledgement(
  String incidentId, {
  required String state,
  bool? canAcknowledge,
  DateTime? acknowledgedAtDevice,
  String? error,
});
```

- [ ] **Step 6: Jalankan test migrasi dan regresi**

Run: `cd apps/mobile && flutter test test/core/database/ && flutter analyze`
Expected: PASS, termasuk test v4 ke v5, v6 ke v7, dan v7 ke v8.

- [ ] **Step 7: Commit**

```bash
git add apps/mobile/lib/core/database/app_database.dart apps/mobile/lib/features/incident/data/datasources/incident_local_datasource.dart apps/mobile/test/core/database
git commit -m "feat(mobile): migrate sqlite v7 to v8 for acknowledgement state"
```

---

### Task 3: Repository ack tanpa menulis status

**Files:**
- Modify: `apps/mobile/lib/features/incident/data/repositories/incident_repository_impl.dart:234-257`
- Modify: `apps/mobile/lib/features/sync/data/repositories/sync_repository_impl.dart:757-800`
- Test: `apps/mobile/test/features/incident/data/repositories/incident_repository_ack_test.dart`

**Interfaces:**
- `acknowledgeIncident(String incidentId)` tidak mengubah `status`.
- State lokal: `syncing` setelah event masuk outbox, `acknowledged` setelah server menerima, `rejected` setelah 4xx terminal.

- [ ] **Step 1: Tulis test repository yang gagal**

```dart
test('ack hanya mengubah acknowledgement state', () async {
  await repository.acknowledgeIncident('inc-1');
  final row = await local.getIncident('inc-1');
  expect(row!.status, 'submitted');
  expect(row.acknowledgementState, 'syncing');
  expect(await outboxDao.getPendingOutbox(), hasLength(1));
});
```

- [ ] **Step 2: Jalankan test untuk memastikan gagal**

Run: `cd apps/mobile && flutter test test/features/incident/data/repositories/incident_repository_ack_test.dart`
Expected: FAIL karena status lokal menjadi `acknowledged`.

- [ ] **Step 3: Ubah `acknowledgeIncident`**

Hapus `status: 'acknowledged'`. Panggil `updateAcknowledgement(state: 'syncing', acknowledgedAtDevice: now)`, lalu enqueue `incident.acknowledged`. Tolak ack ganda bila state sudah `syncing` atau `acknowledged`.

- [ ] **Step 4: Perbarui state setelah hasil sync**

Saat event ack sukses, set `acknowledged`. Saat 4xx terminal, set `rejected` dan simpan alasan. Jangan mengubah status insiden pada kedua jalur.

- [ ] **Step 5: Jalankan test**

Run: `cd apps/mobile && flutter test test/features/incident/data/repositories/ && flutter analyze`
Expected: PASS.

- [ ] **Step 6: Commit**

```bash
git add apps/mobile/lib/features/incident/data/repositories/incident_repository_impl.dart apps/mobile/lib/features/sync/data/repositories/sync_repository_impl.dart apps/mobile/test/features/incident/data/repositories
git commit -m "fix(mobile): keep acknowledgement separate from incident status"
```

---

### Task 4: Hak konfirmasi penerima di detail dan inbox urgent

**Files:**
- Modify: `apps/mobile/lib/features/incident/presentation/widgets/incident_detail_sheet.dart:61-286`
- Modify: `apps/mobile/lib/features/incident/presentation/screens/urgent_inbox_screen.dart:128-234`
- Modify: `apps/mobile/lib/features/incident/presentation/bloc/incident_bloc.dart`
- Test: `apps/mobile/test/features/incident/presentation/urgent_inbox_recipient_test.dart`
- Test: `apps/mobile/test/features/incident/presentation/incident_detail_sheet_test.dart`

**Interfaces:**
- Detail menampilkan chip status kanonik dan chip ack terpisah.
- Inbox tidak menampilkan `Konfirmasi` langsung; item membuka detail sampai `canAcknowledge` diketahui.
- State non-penerima: `Bukan penerima · hanya dapat melihat`.

- [ ] **Step 1: Tulis widget test yang gagal**

```dart
testWidgets('non-recipient sees no confirm action', (tester) async {
  await pumpDetail(canAcknowledge: false);
  expect(find.text('Konfirmasi'), findsNothing);
  expect(find.text('Bukan penerima · hanya dapat melihat'), findsOneWidget);
});
```

Tambahkan test inbox: tile tidak memiliki tombol konfirmasi sebelum detail dimuat.

- [ ] **Step 2: Jalankan test untuk memastikan gagal**

Run: `cd apps/mobile && flutter test test/features/incident/presentation/`
Expected: FAIL karena inbox selalu menampilkan `Konfirmasi`.

- [ ] **Step 3: Pisahkan dua chip di detail**

Tampilkan status insiden dari `IncidentStatus` dan ack dari `acknowledgementState`. Tombol hanya muncul bila `canAcknowledge` benar dan state belum ack.

- [ ] **Step 4: Ubah inbox menjadi detail-first**

Hapus tombol konfirmasi dari tile. Tap membuka detail. Bila detail gagal dimuat, tampilkan alasan dan jangan tampilkan aksi konfirmasi.

- [ ] **Step 5: Tangani penolakan terminal**

Untuk `NOT_A_RECIPIENT`, tampilkan `Konfirmasi tidak dapat dilakukan: Anda bukan penerima siaran ini.` dan state `rejected`. Jangan retry loop.

- [ ] **Step 6: Jalankan test**

Run: `cd apps/mobile && flutter test test/features/incident/presentation/ && flutter analyze`
Expected: PASS.

- [ ] **Step 7: Commit**

```bash
git add apps/mobile/lib/features/incident/presentation apps/mobile/test/features/incident/presentation
git commit -m "fix(mobile): gate incident confirmation on recipient rights"
```

---

### Task 5: Feed, filter Diproses, dan copy state

**Files:**
- Modify: `apps/mobile/lib/features/incident/presentation/screens/incident_feed_screen.dart:13-38,110-213`
- Test: `apps/mobile/test/features/incident/presentation/incident_feed_filter_test.dart`

**Interfaces:**
- `applyIncidentFilter(..., {bool includeVerifiedInProgress = false})`.
- Default sampai Q-09: `Diproses` hanya `in_progress`.
- Setelah Q-09 disetujui: `verified` dan `in_progress`.

- [ ] **Step 1: Tulis test filter yang gagal**

```dart
test('Diproses tidak memuat acknowledged atau verified secara default', () {
  final result = applyIncidentFilter(items, IncidentFilter.inProgress);
  expect(result.map((i) => i.id), ['in-progress']);
});
```

Tambahkan test bahwa `includeVerifiedInProgress: true` memasukkan `verified` setelah keputusan.

- [ ] **Step 2: Jalankan test untuk memastikan gagal**

Run: `cd apps/mobile && flutter test test/features/incident/presentation/incident_feed_filter_test.dart`
Expected: FAIL karena filter memakai `acknowledged`.

- [ ] **Step 3: Perbaiki filter**

Gunakan `IncidentStatus`. Jangan pernah memakai `acknowledged` sebagai status.

- [ ] **Step 4: Perbaiki copy feed**

Subjudul menjadi `Laporan insiden yang dapat Anda lihat`; banner cache menjadi `Data tersimpan di perangkat · dapat belum terbaru`.

- [ ] **Step 5: Jalankan test**

Run: `cd apps/mobile && flutter test test/features/incident/presentation/incident_feed_filter_test.dart && flutter analyze`
Expected: PASS.

- [ ] **Step 6: Commit**

```bash
git add apps/mobile/lib/features/incident/presentation/screens/incident_feed_screen.dart apps/mobile/test/features/incident/presentation/incident_feed_filter_test.dart
git commit -m "fix(mobile): align incident feed filters with canonical statuses"
```

---

### Task 6: Verifikasi terpadu

**Files:**
- Test: seluruh test Flutter yang tersentuh

- [ ] **Step 1: Jalankan seluruh test dan analyze**

```bash
cd apps/mobile
flutter test
flutter analyze
```

Expected: semua lulus, tidak ada warning analyzer.

- [ ] **Step 2: Periksa bukti migrasi**

Pastikan test v7 ke v8 membuktikan: jumlah baris tidak berkurang, baris `acknowledged` menjadi status kanonik + ack `syncing`, kolom baru memiliki default, dan test v6 tanpa tabel incidents tetap lulus.

- [ ] **Step 3: Perbarui laporan bukti**

Catat perintah, hasil, dan file test yang menangani masing-masing dari lima fokus. Jangan menandai Q-04 atau Q-09 selesai; keduanya tetap pending.

## Self-Review

- **Spec coverage:** Enam status (Task 1), ack terpisah (Task 2-3), hak penerima (Task 4), feed/filter (Task 5), migrasi v7 (Task 2), verifikasi (Task 6).
- **Gate check:** Q-04 dan Q-09 tetap pending. Filter memakai default aman; field list tidak ditambah.
- **Type consistency:** `IncidentStatus`, `acknowledgementState`, `canAcknowledge`, dan `acknowledgedAtDevice` dipakai konsisten.
- **No fake availability:** Tidak ada klaim bahwa arsip outbox, field ack di list, atau penggabungan `verified` sudah tersedia.
- **Migration safety:** Langkah v8 memeriksa keberadaan tabel `incidents` sebelum `addColumn`; tidak ada baris yang dihapus.
