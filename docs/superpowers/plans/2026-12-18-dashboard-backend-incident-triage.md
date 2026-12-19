# Dashboard and Backend Incident Triage Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Memisahkan aksi status dan prioritas, memvalidasi transisi, menyelesaikan A-13, mengamankan tindak lanjut insiden, dan mengunci force-complete patroli pada sesi berjalan dengan alasan yang tersimpan.

**Architecture:** Laravel tetap otoritas transisi, penerima, dan status sesi. Dashboard hanya menampilkan aksi yang didukung kontrak; route yang belum ada tidak boleh dipanggil. Force-complete menutup patroli `in_progress` dan menyimpan jejak alasan di `completion_summary` agar dashboard dan mobile membacanya dari sumber yang sama.

**Tech Stack:** Laravel/PHP, PostgreSQL, Vue 3.5 + Vitest.

**Spec:** `SEC_PAT_UX_BLUEPRINT.md` bagian 6.5, 6.6, 10.3, 10.4, 18, 21.

## Global Constraints

- Hanya supervisor yang dapat melakukan triage, tindak lanjut, dan force-complete.
- Status insiden tetap enam nilai kanonik.
- Tidak ada kolom status eksekusi penugasan manual.
- Patroli tetap individual; satu sesi berjalan per duty.
- Alasan perubahan prioritas wajib; alasan perubahan status hanya bila kebijakan transisi menetapkannya.
- Jangan memanggil route yang tidak terdaftar di `apps/server/routes/api.php`.
- Jangan mengubah aturan transisi sebelum Q-01 diputuskan.
- Jangan menambah field catatan tindak lanjut sebelum Q-03 diputuskan.
- Jangan menampilkan klaim sukses bila salah satu dari dua aksi terpisah gagal.

## Review Focus

- Status berubah tetapi prioritas gagal, atau sebaliknya: UI tidak boleh menampilkan satu pesan sukses gabungan.
- Insiden dibuka kembali dari `resolved`/`closed`: timestamp lama tidak boleh tetap dianggap final.
- Assignment tindak lanjut yang sama dikirim dua kali atau kepada pengguna non-guard.
- Force-complete pada sesi `incomplete`/`cancelled`: tombol dan server harus menolak.
- Alasan force-complete hilang setelah halaman dimuat ulang atau di perangkat petugas.

## Audit Snapshot

| Area | Kondisi blueprint | Bukti saat ini | Verdict |
| --- | --- | --- | --- |
| Aksi status/prioritas | Dua aksi terpisah, alasan hanya untuk prioritas | `IncidentDetailPage.vue:201-226` selalu mewajibkan alasan lalu memanggil prioritas dan status berurutan | GAP |
| Validasi transisi | Hanya transisi valid | `IncidentAdminController.php:37-44` dan `IncidentService.php:342-347` hanya memvalidasi enum | GAP, Q-01 pending |
| Timestamp reopen | Status dibuka kembali tidak menyimpan timestamp final lama | `IncidentService.php:352-358` mengisi `resolved_at`/`closed_at`, tidak membersihkannya saat reopen | GAP |
| A-13 daftar | Baca dari relasi `assignments` | `IncidentService.php:242` memuat relasi; UI memakainya di `IncidentDetailPage.vue:514` | MATCH |
| A-13 update | Jangan memanggil route 404 | `incidents.ts:71-79` dan `IncidentDetailPage.vue:523-540` memanggil `PATCH` yang tidak ada | GAP |
| Judul tindak lanjut | `Tindak lanjut insiden` | `IncidentDetailPage.vue:511` masih `Penugasan satpam` | GAP |
| Label tindak lanjut | Ditugaskan, Diterima, Dikerjakan, Selesai, Dibatalkan | `status.ts:15-21` memetakan `in_progress` ke `Dalam proses` | GAP sebagian |
| Assign tindak lanjut | Petugas aktif, belum ditugaskan pada insiden | `IncidentService.php:381-407` hanya memeriksa ID ada; tidak ada cek peran/duplikat/transaksi | GAP |
| Force-complete status | Hanya sesi berjalan | `PatrolSessionController.php:134-153` hanya menolak `completed`; dashboard `PatrolDetailPage.vue:37` menampilkan untuk semua selain completed | GAP |
| Force-complete alasan | Alasan tampil setelah sukses | Alasan hanya masuk audit log; `completion_summary` hanya menyimpan `forced_by_supervisor` | GAP |
| Force-complete error | Pesan spesifik | `PatrolDetailPage.vue:62-64` memakai pesan generik | GAP |
| Test force-complete | Alasan wajib dan state sesi selesai | Test server memeriksa 422 dan audit; test dashboard hanya pencarian string | GAP sebagian |

## Decision Register

| Item | Status | Dampak ke rencana |
| --- | --- | --- |
| Q-01 matriks transisi | Pending | Task 2 tidak mengaktifkan matriks final sebelum persetujuan |
| Q-03 catatan penyelesaian tindak lanjut | Pending | Task 4 tidak menambah field catatan |
| Q-10 copy lock rute | Verifikasi teknis | Task 1 dan 3 memetakan kode lock yang tersedia |
| A-13 opsi A | Pending | Task 3 menerapkan fallback B lebih dulu |
| A-13 opsi B | Aman untuk implementasi | Task 3 |
| Force-complete | Aturan sudah terverifikasi | Task 5 |

---

### Task 1: Pisahkan aksi status dan prioritas di dashboard

**Files:**
- Modify: `apps/dashboard/src/pages/IncidentDetailPage.vue:73-79,201-226,567-615`
- Modify: `apps/dashboard/src/api/errors.ts`
- Test: `apps/dashboard/tests/unit/incident-detail.spec.ts`

**Interfaces:**
- Produces: form status terpisah (`status`, `triageNote`) dan form prioritas terpisah (`priority`, `reason`).
- `saveStatus()` hanya memanggil `changeStatus`.
- `savePriority()` hanya memanggil `changePriority`.

- [ ] **Step 1: Tulis test yang gagal**

```ts
it('status-only save does not require a priority reason', async () => {
  await openStatusModal();
  await setStatus('verified');
  await submit();
  expect(changeStatus).toHaveBeenCalledWith('inc-1', 'verified', '');
  expect(changePriority).not.toHaveBeenCalled();
});
```

Tambahkan test prioritas-only tidak memanggil `changeStatus`, dan kegagalan salah satu aksi tidak menampilkan `Triage disimpan.`.

- [ ] **Step 2: Jalankan test untuk memastikan gagal**

Run: `cd apps/dashboard && npm test -- incident-detail`
Expected: FAIL karena satu modal selalu memanggil keduanya.

- [ ] **Step 3: Pisahkan modal**

Gunakan tombol `Ubah status` dan `Ubah prioritas`. Jangan tampilkan field alasan di modal status. Jangan tampilkan pilihan status di modal prioritas.

- [ ] **Step 4: Tangani kegagalan parsial**

Bila pengguna memilih dua aksi, konfirmasikan bahwa keduanya terpisah. Setelah satu gagal, tampilkan aksi mana yang berhasil dan mana yang gagal. Jangan menutup modal dengan pesan sukses gabungan.

- [ ] **Step 5: Petakan kode lock dan validasi**

Tambahkan copy Indonesia untuk `ASSIGNMENT_ROUTES_LOCKED`, `ASSIGNMENT_HAS_ACTIVE_WORK`, `PATROL_SESSION_IN_PROGRESS`, `GUARD_ALREADY_ASSIGNED`, `INVALID_STATUS`, dan `PRIORITY_REASON_REQUIRED` bila belum ada.

- [ ] **Step 6: Jalankan test**

Run: `cd apps/dashboard && npm test -- incident-detail && npm run build`
Expected: PASS.

- [ ] **Step 7: Commit**

```bash
git add apps/dashboard/src/pages/IncidentDetailPage.vue apps/dashboard/src/api/errors.ts apps/dashboard/tests/unit/incident-detail.spec.ts
git commit -m "fix(dashboard): split incident status and priority actions"
```

---

### Task 2: Matriks transisi status dan timestamp reopen

**Files:**
- Modify: `apps/server/app/Services/Mobile/IncidentService.php:342-375`
- Modify: `apps/server/app/Http/Controllers/Api/V1/Admin/IncidentAdminController.php:37-44`
- Modify: `apps/dashboard/src/pages/IncidentDetailPage.vue:583-592`
- Test: `apps/server/tests/Feature/Admin/IncidentDetailTest.php`
- Test: `apps/dashboard/tests/unit/incident-detail.spec.ts`

**Interfaces:**
- Produces: `IncidentService::TRANSITIONS` (usulan, menunggu Q-01).
- Produces: `ApiException('INVALID_STATUS_TRANSITION', 422)` setelah Q-01 disetujui.
- `resolved_at` dan `closed_at` dibersihkan ketika status kembali ke state non-final.

- [ ] **Step 1: Tulis matriks usulan di test, bukan di produksi**

Usulan dari diagram blueprint:

```text
submitted -> verified, rejected
verified -> in_progress, rejected
in_progress -> resolved
resolved -> closed, in_progress
closed -> in_progress
rejected -> submitted
```

Test ditandai menunggu Q-01 dan tidak boleh mengubah perilaku server sebelum persetujuan.

- [ ] **Step 2: Tulis test timestamp reopen yang dapat dijalankan sekarang**

```php
$incident->forceFill(['status' => 'resolved', 'resolved_at' => now()])->save();
$this->patchJson("/api/v1/admin/incidents/{$incident->id}/status", ['status' => 'in_progress'])
    ->assertOk();
$this->assertNull($incident->fresh()->resolved_at);
```

- [ ] **Step 3: Jalankan test untuk memastikan gagal**

Run: `cd apps/server && php artisan test --filter=IncidentDetailTest`
Expected: FAIL karena timestamp lama tidak dibersihkan.

- [ ] **Step 4: Bersihkan timestamp saat reopen**

Saat status menjadi `submitted`, `verified`, atau `in_progress`, set `resolved_at = null` dan `closed_at = null` bila status sebelumnya final.

- [ ] **Step 5: Setelah Q-01 disetujui, terapkan matriks**

Tambahkan validasi terpusat di service, bukan controller. UI hanya menawarkan transisi yang diizinkan. Sampai Q-01 dijawab, pertahankan pilihan status dengan peringatan `Perubahan status akan divalidasi server`.

- [ ] **Step 6: Jalankan test**

Run: `cd apps/server && php artisan test --filter=IncidentDetailTest && cd ../dashboard && npm test -- incident-detail`
Expected: PASS untuk test timestamp; test matriks lulus setelah keputusan.

- [ ] **Step 7: Commit**

```bash
git add apps/server/app/Services/Mobile/IncidentService.php apps/server/app/Http/Controllers/Api/V1/Admin/IncidentAdminController.php apps/server/tests/Feature/Admin/IncidentDetailTest.php apps/dashboard/src/pages/IncidentDetailPage.vue apps/dashboard/tests/unit/incident-detail.spec.ts
git commit -m "fix(incident): clear final timestamps on reopen and prepare transition policy"
```

---

### Task 3: A-13 fallback B tanpa route 404

**Files:**
- Modify: `apps/dashboard/src/api/incidents.ts:65-79`
- Modify: `apps/dashboard/src/pages/IncidentDetailPage.vue:509-544`
- Modify: `apps/dashboard/src/lib/status.ts:15-21`
- Test: `apps/dashboard/tests/unit/incident-detail.spec.ts`

**Interfaces:**
- Menghapus pemanggilan `updateIncidentAssignment`.
- Daftar tindak lanjut dibaca dari `inc.assignments`.
- Aksi `Tandai selesai` dan `Batalkan` disembunyikan.

- [ ] **Step 1: Tulis test yang gagal**

```ts
it('does not call missing follow-up update routes', async () => {
  await renderDetailWithAssignments();
  expect(api.patch).not.toHaveBeenCalledWith(expect.stringContaining('/assignments/'));
  expect(screen.getByText('Pembaruan status tindak lanjut belum tersedia')).toBeInTheDocument();
});
```

- [ ] **Step 2: Jalankan test untuk memastikan gagal**

Run: `cd apps/dashboard && npm test -- incident-detail`
Expected: FAIL karena tombol masih memanggil route.

- [ ] **Step 3: Hapus aksi yang tidak didukung**

Jangan hapus helper API lama sebelum route resmi diputuskan; tandai sebagai tidak dipakai atau hapus dari UI. Judul bagian menjadi `Tindak lanjut insiden`.

- [ ] **Step 4: Selaraskan label state**

Map `assigned` ke `Ditugaskan`, `accepted` ke `Diterima`, `in_progress` ke `Dikerjakan`, `completed` ke `Selesai`, `cancelled` ke `Dibatalkan`.

- [ ] **Step 5: Jalankan test**

Run: `cd apps/dashboard && npm test -- incident-detail && npm run build`
Expected: PASS.

- [ ] **Step 6: Commit**

```bash
git add apps/dashboard/src/api/incidents.ts apps/dashboard/src/pages/IncidentDetailPage.vue apps/dashboard/src/lib/status.ts apps/dashboard/tests/unit/incident-detail.spec.ts
git commit -m "fix(dashboard): apply safe A-13 fallback without missing routes"
```

---

### Task 4: A-13 opsi A, kontrak tindak lanjut insiden

**Files:**
- Modify: `apps/server/routes/api.php:164-172`
- Modify: `apps/server/app/Http/Controllers/Api/V1/Admin/IncidentAdminController.php`
- Modify: `apps/server/app/Services/Mobile/IncidentService.php:381-407`
- Modify: `apps/server/app/Models/IncidentAssignment.php`
- Create: `apps/server/database/migrations/<timestamp>_harden_incident_assignments.php`
- Modify: `apps/dashboard/src/api/incidents.ts`
- Modify: `apps/dashboard/src/pages/IncidentDetailPage.vue`
- Test: `apps/server/tests/Feature/Admin/IncidentAssignmentTest.php`
- Test: `apps/dashboard/tests/unit/incident-detail.spec.ts`

**Interfaces:**
- `GET /admin/incidents/{incident}/assignments`
- `PATCH /admin/incidents/{incident}/assignments/{assignment}`
- Body update: `{ status: 'accepted'|'in_progress'|'completed'|'cancelled', note?: string }`
- Assignment harus milik insiden pada path.

- [ ] **Step 1: Tulis feature test yang gagal**

Uji supervisor dapat membaca daftar, memperbarui status assignment milik insiden, dan ditolak untuk assignment insiden lain. Uji guard nonaktif dan duplikat.

- [ ] **Step 2: Jalankan test untuk memastikan gagal**

Run: `cd apps/server && php artisan test --filter=IncidentAssignmentTest`
Expected: FAIL karena route belum ada.

- [ ] **Step 3: Tambah route admin**

Daftarkan dua route di grup supervisor, bukan sebagai resource publik.

- [ ] **Step 4: Implementasikan service**

`assign()` memvalidasi pengguna berperan guard dan aktif, menolak duplikat assignment aktif pada insiden yang sama, memakai transaksi, mencatat `IncidentAction`, dan audit. `updateAssignment()` memvalidasi transisi assignment dan mengisi `completed_at` saat selesai.

- [ ] **Step 5: Tambah constraint database**

Partial unique index pada `(incident_id, assigned_to_user_id)` untuk status selain `cancelled`, bila migrasi disetujui.

- [ ] **Step 6: Hubungkan dashboard setelah Q-03/A-13 disetujui**

Tampilkan aksi hanya bila route tersedia. Bila Q-03 belum disetujui, jangan tampilkan field catatan.

- [ ] **Step 7: Jalankan test**

Run: `cd apps/server && php artisan test --filter=IncidentAssignmentTest && cd ../dashboard && npm test -- incident-detail`
Expected: PASS.

- [ ] **Step 8: Commit**

```bash
git add apps/server/routes/api.php apps/server/app/Http/Controllers/Api/V1/Admin/IncidentAdminController.php apps/server/app/Services/Mobile/IncidentService.php apps/server/app/Models/IncidentAssignment.php apps/server/database/migrations apps/server/tests/Feature/Admin/IncidentAssignmentTest.php apps/dashboard/src/api/incidents.ts apps/dashboard/src/pages/IncidentDetailPage.vue apps/dashboard/tests/unit/incident-detail.spec.ts
git commit -m "feat(incident): add validated follow-up assignment contract"
```

---

### Task 5: Hardening force-complete patroli

**Files:**
- Modify: `apps/server/app/Http/Controllers/Api/V1/Admin/PatrolSessionController.php:134-167`
- Modify: `apps/dashboard/src/pages/admin/PatrolDetailPage.vue:35-67,269-279,700-723`
- Modify: `apps/dashboard/src/api/patrol.ts:62-65`
- Test: `apps/server/tests/Feature/Admin/DutyPatrolIncidentListTest.php:90-144`
- Test: `apps/dashboard/tests/unit/patrol-detail.spec.ts:36-40`

**Interfaces:**
- Hanya patroli berstatus `in_progress` yang dapat di-force-complete.
- `completion_summary.force_completed = { reason, by_user_id, at }`.
- Dashboard menampilkan alasan dan waktu setelah sesi ditutup.

- [ ] **Step 1: Tulis test server yang gagal**

```php
$this->postJson("/api/v1/admin/patrol-sessions/{$patrol->id}/force-complete", [
    'reason' => 'Aplikasi satpam force close saat scan checkpoint terakhir.',
])->assertOk();

$this->assertSame(
    'Aplikasi satpam force close saat scan checkpoint terakhir.',
    $patrol->fresh()->completion_summary['force_completed']['reason'],
);
```

Tambahkan test force-complete ditolak untuk sesi `incomplete` dan `cancelled`.

- [ ] **Step 2: Jalankan test untuk memastikan gagal**

Run: `cd apps/server && php artisan test --filter=DutyPatrolIncidentListTest`
Expected: FAIL karena alasan belum disimpan dan status selain completed masih diterima.

- [ ] **Step 3: Batasi status di server**

Tolak semua status selain `in_progress` dengan kode stabil. Jangan hanya memeriksa `completed`.

- [ ] **Step 4: Simpan jejak alasan**

Masukkan `reason`, `by_user_id`, dan `at` ke `completion_summary`. Pertahankan audit log.

- [ ] **Step 5: Perbaiki dashboard**

`canForceComplete` hanya benar untuk `in_progress`. Tampilkan alasan force-complete dari payload setelah selesai. Petakan error server spesifik, bukan pesan generik.

- [ ] **Step 6: Jalankan test**

Run: `cd apps/server && php artisan test --filter=DutyPatrolIncidentListTest && cd ../dashboard && npm test -- patrol-detail && npm run build`
Expected: PASS.

- [ ] **Step 7: Commit**

```bash
git add apps/server/app/Http/Controllers/Api/V1/Admin/PatrolSessionController.php apps/server/tests/Feature/Admin/DutyPatrolIncidentListTest.php apps/dashboard/src/pages/admin/PatrolDetailPage.vue apps/dashboard/src/api/patrol.ts apps/dashboard/tests/unit/patrol-detail.spec.ts
git commit -m "fix(patrol): restrict force-complete and persist supervisor reason"
```

---

### Task 6: Verifikasi kontrak dan E2E

**Files:**
- Modify: `apps/dashboard/tests/e2e/functional-redesign.mjs`
- Modify: fixture kontrak insiden yang ada
- Test: suite server, dashboard, mobile

- [ ] **Step 1: Tambah asersi E2E**

Asersi: status-only tidak meminta alasan prioritas; prioritas-only meminta alasan; aksi tindak lanjut yang tidak didukung tidak tampil; force-complete hanya muncul pada patroli berjalan; alasan terlihat setelah sukses.

- [ ] **Step 2: Jalankan verifikasi penuh**

```bash
cd apps/server && php artisan test
cd ../dashboard && npm test && npm run build
cd ../mobile && flutter test && flutter analyze
```

Expected: semua lulus. Mobile tidak berubah kecuali fixture kontrak.

- [ ] **Step 3: Catat bukti**

Simpan output test, screenshot state triage, dan hasil E2E. Jangan menandai Q-01 atau Q-03 selesai.

## Self-Review

- **Spec coverage:** Detail insiden (Task 1, 3), aksi status/prioritas (Task 1), validasi transisi (Task 2), tindak lanjut (Task 3, 4), force-complete (Task 5), A-13 (Task 3, 4), verifikasi (Task 6).
- **Gate check:** Q-01 tetap pending; matriks hanya diimplementasikan setelah persetujuan. Q-03 tetap pending; tidak ada field catatan baru.
- **Type consistency:** `IncidentAssignment.status`, `INVALID_STATUS_TRANSITION`, `completion_summary.force_completed`, dan `assignment_id` dipakai konsisten.
- **No fake availability:** A-13 opsi A dan matriks transisi ditandai gated; fallback B aman lebih dulu.
- **Business rules preserved:** Supervisor-only, derived assignment execution, individual patrol, dan satu sesi berjalan per duty tidak berubah.
