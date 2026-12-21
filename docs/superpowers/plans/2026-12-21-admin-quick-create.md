# Optimasi Input Master Data Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Mempercepat input master data dengan kode otomatis, checkpoint room-first dan batch create, default foto/selfie aktif, serta info versi/kedaluwarsa QR di daftar ceklis.

**Architecture:** Semua perubahan ada di dashboard Vue 3 + TypeScript. Logika murni (generator kode, pencocokan zona, draf checkpoint, label status QR) diletakkan di `src/lib/` agar bisa diuji unit; halaman admin hanya merangkai state, watch, dan UI. Batch create memakai loop klien ke `POST /admin/checkpoints` yang sudah ada, tanpa perubahan backend.

**Tech Stack:** Vue 3 `<script setup>`, TypeScript, Vitest, Vite, Playwright (verifikasi browser), Laravel hanya untuk regresi kontrak API.

**Spec:** `docs/superpowers/specs/2026-12-21-admin-quick-create-design.md`

## Global Constraints

- Tidak ada perubahan backend, migrasi database, endpoint batch baru, atau perubahan payload QR/mobile.
- Kode checkpoint unik global; kode ruangan unik per lantai; kode zona unik per gedung; kode gedung, shift, rute unik global. Validasi server tetap sumber kebenaran.
- Kode tetap bisa diedit manual dan punya tombol "Buat ulang"; form create auto-update selama kode belum disentuh manual, form edit tidak auto-update.
- Default create checkpoint: `requires_photo=true`, `selfie_eligible=true`, `gps_required=false`, `gps_radius_m=50`, `is_active=true`.
- Checkpoint nonaktif tidak bisa dipilih untuk terbit QR (`CHECKPOINT_INACTIVE`); "Pilih yang belum punya QR" hanya untuk checkpoint aktif tanpa QR aktif.
- Batch create menghitung kode unik terhadap checkpoint yang sudah ada + item yang sudah berhasil dibuat dalam batch yang sama; kegagalan satu item tidak menghentikan item lain.
- Jangan commit `apps/server/storage`, `.env*`, keys, `google-services.json`, atau artefak build.

## Review Focus

- Admin mengetik kode manual lalu mengubah nama/gedung/lantai: kode manual harus tetap dipertahankan sampai menekan "Buat ulang".
- Ruangan dipilih di gedung yang tidak punya zona cocok: `zone_id` harus kosong, form menampilkan petunjuk pilih zona manual, dan submit ditolak sampai zona dipilih.
- Batch berisi ruangan dengan `room_code`/nama sama atau beberapa ruangan tanpa zona: kode harus tetap unik, item tanpa zona gagal dengan pesan jelas, item lain tetap dibuat, dan item gagal tetap terceklis.
- QR aktif yang sudah lewat `expires_at` atau sisa ≤ 7 hari harus tampil sebagai peringatan, bukan status normal; QR tanpa `expires_at` tampil "tanpa kedaluwarsa".
- Checkpoint nonaktif di daftar QR harus terlihat "Nonaktif", tidak bisa dicek, dan tidak ikut terpilih oleh tombol pilih cepat.

---

### Task 1: Library kode otomatis, pencocokan zona, dan draf checkpoint

**Files:**
- Create: `apps/dashboard/src/lib/codegen.ts`
- Modify: `apps/dashboard/src/lib/roomScope.ts`
- Create: `apps/dashboard/src/lib/checkpointDraft.ts`
- Create: `apps/dashboard/tests/unit/codegen.spec.ts`
- Create: `apps/dashboard/tests/unit/checkpoint-draft.spec.ts`
- Modify: `apps/dashboard/tests/unit/room-scope.spec.ts`

**Interfaces:**
- Consumes: tidak ada.
- Produces:
  - `slugifyCode(value: string, max = 40): string`
  - `uniqueCode(base: string, existing: Iterable<string>, max = 40): string`
  - `buildingSlug(code: string): string`
  - `floorSlug(label: string): string`
  - `buildingCode(name: string, existing?: Iterable<string>, max = 30): string`
  - `floorCode(floorNumber: number | string | null | undefined, existing?: Iterable<string>, max = 30): string`
  - `zoneCode(buildingCode: string, floorLabelOrName: string, existing?: Iterable<string>, max = 30): string`
  - `roomCode(name: string, existing?: Iterable<string>, max = 40): string`
  - `checkpointCode(input: { buildingCode?: string | null; roomCode?: string | null; name?: string | null }, existing?: Iterable<string>, max = 40): string`
  - `shiftCode(name: string, existing?: Iterable<string>, max = 30): string`
  - `routeCode(name: string, existing?: Iterable<string>, max = 40): string`
  - `zoneForRoom<T extends RoomScopeZone>(room: RoomScopeRoom, zones: T[]): T | null`
  - `CHECKPOINT_DEFAULTS: { gps_required: false; gps_radius_m: 50; requires_photo: true; selfie_eligible: true; is_active: true }`
  - `checkpointDraft(room: CheckpointRoomInput, zones: CheckpointZoneInput[], existingCodes?: Iterable<string>): { zone_id: string | null; code: string; name: string }`
  - `sortRoomsForBatch<T extends CheckpointRoomInput>(rooms: T[]): T[]`

- [ ] **Step 1: Write failing tests**

`tests/unit/codegen.spec.ts` assertions:
- `slugifyCode('Ruang Kepala Sub Bagian Tata Usaha')` → `RUANG-KEPALA-SUB-BAGIAN-TATA-USAHA`; `slugifyCode('Café / Lobby__Utama', 16)` tidak melebihi 16 dan tidak berakhir `-`; `slugifyCode('   ')` → `BARU`.
- `uniqueCode('CP-A', [])` → `CP-A`; `uniqueCode('CP-A', ['CP-A', 'CP-A-2'])` → `CP-A-3`; `uniqueCode('ABCDEF', ['ABCDEF'], 8)` → `ABCDEF-2` (tetap ≤ 8).
- `buildingSlug('TVRI-GPO')` → `GPO`; `buildingSlug('BLD-CHECK')` → `CHECK`; `buildingSlug('TVRI-GEDUNG_3')` → `GEDUNG-3`.
- `floorSlug('Lantai 2')` → `L2`; `floorSlug('Basement')` → `BASEMENT`.
- `buildingCode('Gedung Utama')` → `BLD-GEDUNG-UTAMA`; dengan existing `['BLD-GEDUNG-UTAMA']` → `BLD-GEDUNG-UTAMA-2`; panjang ≤ 30.
- `floorCode(1)` → `L1`; `floorCode(2, ['L2'])` → `L2-2`; `floorCode(null)` → `L-BARU`.
- `zoneCode('TVRI-GPO', 'Lantai 1')` → `Z-GPO-L1`; dengan existing `['Z-GPO-L1']` → `Z-GPO-L1-2`; panjang ≤ 30.
- `roomCode('Ruang Rapat')` → `RUANG-RAPAT`; existing `['RUANG-RAPAT']` → `RUANG-RAPAT-2`; panjang ≤ 40.
- `checkpointCode({ buildingCode: 'TVRI-GPO', roomCode: 'SEKRE', name: 'Ruang Sekretariat' })` → `CP-GPO-SEKRE`; mode area `checkpointCode({ buildingCode: 'TVRI-KANTIN', name: 'Kantin & Parkir Barat' })` → `CP-KANTIN-KANTIN-PARKIR-BARAT`; dengan existing kode yang sama → sufiks `-2`; panjang ≤ 40.
- `shiftCode('Shift Pagi')` → `SH-PAGI`; `shiftCode('Pagi')` → `SH-PAGI`; existing `['SH-PAGI']` → `SH-PAGI-2`.
- `routeCode('Rute Patroli TVRI')` → `R-PATROLI-TVRI`; existing `['R-PATROLI-TVRI']` → `R-PATROLI-TVRI-2`.

`tests/unit/room-scope.spec.ts` tambahan:
- `zoneForRoom` mengembalikan zona gedung + `floor_label` yang cocok case-insensitive/trim.
- Jika gedung hanya punya satu zona dan `floor_label` tidak cocok, pakai zona itu.
- Jika gedung punya beberapa zona dan tidak ada yang cocok, atau gedung berbeda, `null`.

`tests/unit/checkpoint-draft.spec.ts` assertions:
- `CHECKPOINT_DEFAULTS` bernilai `{ gps_required: false, gps_radius_m: 50, requires_photo: true, selfie_eligible: true, is_active: true }`.
- `checkpointDraft(room, zones)` mengembalikan `{ zone_id: 'z-gpo-l1', code: 'CP-GPO-SEKRE', name: 'Ruang Sekretariat' }`.
- Ruangan tanpa zona cocok → `zone_id: null` tetapi kode tetap dihitung dari gedung/ruangan.
- Dua ruangan dengan kode sama dalam satu batch: panggil `checkpointDraft` berurutan dengan `existingCodes` yang sudah ditambah kode pertama → kode kedua bersufiks `-2`.
- `sortRoomsForBatch` mengurutkan berdasarkan kode gedung, nomor lantai, lalu kode ruangan.

- [ ] **Step 2: Run tests to verify they fail**

Run: `cd apps/dashboard && npx vitest run tests/unit/codegen.spec.ts tests/unit/room-scope.spec.ts tests/unit/checkpoint-draft.spec.ts`
Expected: FAIL karena file/fungsi belum ada.

- [ ] **Step 3: Implement libraries**

`codegen.ts`: normalisasi NFD + buang diakritik, uppercase, run non-alfanumerik → `-`, trim, potong ke `max` lalu trim `-`, fallback `BARU`. `uniqueCode` membandingkan uppercase, selalu memotong base ke `max`, menambah `-2`, `-3`, ... dengan `max` tetap dipatuhi. Generator memakai prefiks yang ditetapkan di test; `buildingSlug` membuang prefiks `TVRI-`/`BLD-`; `floorSlug` memetakan `/^lantai\s+(-?\d+)$/i` ke `L<angka>`, selain itu `slugifyCode`; `checkpointCode` memakai segmen gedung hanya jika ada, lalu `roomCode` atau `slugifyCode(name)`; `shiftCode`/`routeCode` membuang awalan `Shift`/`Rute` (case-insensitive, opsional spasi/strip).

`roomScope.ts`: perluas tipe `RoomScopeRoom`/`RoomScopeZone` dengan `id`, `name`, `room_code`, `floor_number`, `building`, `is_active` opsional; tambah `zoneForRoom` sesuai aturan desain. `roomsForZone` tidak berubah perilakunya.

`checkpointDraft.ts`: implementasikan `CHECKPOINT_DEFAULTS`, `checkpointDraft`, `sortRoomsForBatch` memakai `zoneForRoom` dan `checkpointCode`; `buildingCode` diambil dari `room.floor.building.code` lalu fallback `zone.building.code`.

- [ ] **Step 4: Run tests to verify they pass**

Run: `cd apps/dashboard && npx vitest run tests/unit/codegen.spec.ts tests/unit/room-scope.spec.ts tests/unit/checkpoint-draft.spec.ts`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add apps/dashboard/src/lib/codegen.ts apps/dashboard/src/lib/roomScope.ts apps/dashboard/src/lib/checkpointDraft.ts apps/dashboard/tests/unit/codegen.spec.ts apps/dashboard/tests/unit/room-scope.spec.ts apps/dashboard/tests/unit/checkpoint-draft.spec.ts
git commit -m "feat(dashboard): add code generators and checkpoint draft helpers"
```

---

### Task 2: Auto-fill kode di Gedung, Zona, Shift, dan Rute

**Files:**
- Modify: `apps/dashboard/src/styles.css` (kelas `.code-input-row`, `.code-regen`)
- Modify: `apps/dashboard/src/pages/admin/BuildingAdmin.vue`
- Modify: `apps/dashboard/src/pages/admin/ZoneAdmin.vue`
- Modify: `apps/dashboard/src/pages/admin/ShiftAdmin.vue`
- Modify: `apps/dashboard/src/pages/admin/RouteAdmin.vue`
- Modify: `apps/dashboard/tests/unit/master-data-admin.spec.ts`
- Modify: `apps/dashboard/tests/unit/route-admin.spec.ts`

**Interfaces:**
- Consumes: generator dari Task 1.
- Produces: semua form create master data tersebut mengisi kode otomatis saat field sumber berubah, punya tombol "Buat ulang", dan mempertahankan kode manual.

- [ ] **Step 1: Add failing contract tests**

Di `master-data-admin.spec.ts` tambah test yang memastikan tiap halaman memuat generator masing-masing (`buildingCode`, `zoneCode`, `shiftCode`), `regenerateCode`, `codeTouched`, dan `code-input-row`. Di `route-admin.spec.ts` pastikan `RouteAdmin.vue` memuat `routeCode`, `regenerateCode`, `codeTouched`, `code-input-row`.

- [ ] **Step 2: Run tests to verify they fail**

Run: `cd apps/dashboard && npx vitest run tests/unit/master-data-admin.spec.ts tests/unit/route-admin.spec.ts`
Expected: FAIL karena token baru belum ada.

- [ ] **Step 3: Implement auto-fill**

- `styles.css`: tambah `.code-input-row` (flex, gap 6px, align stretch, min-width 0), `.code-input-row input` (flex 1, min-width 0), `.code-regen` (flex-shrink 0, padding 0 10px, inline-flex, align center).
- Tiap halaman: import `watch`, `RefreshCw`, generator; tambah `codeTouched = ref(false)`, `existingCodes` (kecualikan row yang sedang diedit), `generatedCode()` yang mengembalikan `''` bila field sumber wajib masih kosong, `watch` sumber yang hanya mengisi kode saat create dan `!codeTouched`, `regenerateCode()` yang mereset `codeTouched` lalu mengisi ulang, `ensureCode()` sebelum validasi submit. `startCreate` reset `codeTouched=false`; `startEdit` set `codeTouched=true`.
- Input kode: hapus atribut `required`, pasang `@input="codeTouched = true"`, bungkus dengan `.code-input-row` dan tombol `type="button"` berikon `RefreshCw` dengan `title="Buat ulang kode"` + `aria-label="Buat ulang kode"`.
- `BuildingAdmin.vue`: sumber `form.name`, maxlength 30.
- `ZoneAdmin.vue`: sumber `form.building_id`, `form.floor_label`, `form.name`; ambil kode gedung dari `buildings`; existing difilter per `building_id`; maxlength 30.
- `ShiftAdmin.vue`: sumber `form.name`, maxlength 30.
- `RouteAdmin.vue`: sumber `form.name`, maxlength 40.

- [ ] **Step 4: Run tests and build**

Run: `cd apps/dashboard && npx vitest run tests/unit/master-data-admin.spec.ts tests/unit/route-admin.spec.ts && npm run build`
Expected: PASS dan build sukses.

- [ ] **Step 5: Commit**

```bash
git add apps/dashboard/src/styles.css apps/dashboard/src/pages/admin/BuildingAdmin.vue apps/dashboard/src/pages/admin/ZoneAdmin.vue apps/dashboard/src/pages/admin/ShiftAdmin.vue apps/dashboard/src/pages/admin/RouteAdmin.vue apps/dashboard/tests/unit/master-data-admin.spec.ts apps/dashboard/tests/unit/route-admin.spec.ts
git commit -m "feat(dashboard): auto-generate master data codes"
```

---

### Task 3: Auto-fill kode lantai dan ruangan di Direktori

**Files:**
- Modify: `apps/dashboard/src/pages/admin/BuildingDirectoryAdmin.vue`
- Modify: `apps/dashboard/tests/unit/master-data-admin.spec.ts`

**Interfaces:**
- Consumes: `floorCode`, `roomCode` dari Task 1; `.code-input-row` dari Task 2.
- Produces: form tambah lantai/ruangan dan modal edit lantai/ruangan punya kode otomatis + tombol buat ulang; kode edit tidak berubah otomatis.

- [ ] **Step 1: Add failing contract test**

Di `master-data-admin.spec.ts`, baca `BuildingDirectoryAdmin.vue` dan pastikan memuat `floorCode`, `roomCode`, `regenerateFloorCode`, `regenerateRoomCode`, `roomCodeTouched`, `code-input-row`.

- [ ] **Step 2: Run test to verify it fails**

Run: `cd apps/dashboard && npx vitest run tests/unit/master-data-admin.spec.ts`
Expected: FAIL karena token belum ada.

- [ ] **Step 3: Implement floor/room code auto-fill**

- Tambah `floorCodeTouched = ref(false)` dan `roomCodeTouched = reactive<Record<string, boolean>>({})`; `newFloor` tetap reactive; `floorDraft`/`roomDraft` tambah `code`.
- `selectBuilding`: saat gedung berubah reset form lantai/ruangan; setelah `loadRooms` selesai, isi `newFloor.floor_code` dari `floorCode(newFloor.floor_number, floors.map(...))` bila belum disentuh, dan isi kode ruangan kosong bila belum disentuh. `addFloor`/`addRoom` mereset touched dan field setelah sukses.
- `watch(() => newFloor.floor_number)` mengisi ulang kode lantai bila belum disentuh. `watch` daftar nama `newRoom` mengisi ulang kode tiap lantai yang belum disentuh; kode kosong bila nama ruangan kosong.
- Form tambah lantai: input kode tanpa `required`, `@input="floorCodeTouched = true"`, tombol regen `regenerateFloorCode`. Form tambah ruangan per lantai: input kode tanpa `required`, `@input="roomCodeTouched[floor.id] = true"`, tombol regen `regenerateRoomCode(floor.id)`.
- Sebelum submit `addFloor`/`addRoom`, jika kode kosong generate dari field saat ini.
- Modal edit lantai: tambah input `Kode lantai` (`floorDraft.code`) + tombol `regenerateFloorDraftCode()`; `saveFloor` mengirim `floor_code`.
- Modal edit ruangan: tambah input `Kode ruangan` (`roomDraft.code`) + tombol `regenerateRoomDraftCode()`; `saveRoom` mengirim `room_code`. Kode edit tidak berubah otomatis saat nama diubah.
- `interior.updateFloor`/`updateRoom` sudah menerima `floor_code`/`room_code` lewat `Partial<FloorPayload>`/`Partial<RoomPayload>`.

- [ ] **Step 4: Run test and build**

Run: `cd apps/dashboard && npx vitest run tests/unit/master-data-admin.spec.ts && npm run build`
Expected: PASS dan build sukses.

- [ ] **Step 5: Commit**

```bash
git add apps/dashboard/src/pages/admin/BuildingDirectoryAdmin.vue apps/dashboard/tests/unit/master-data-admin.spec.ts
git commit -m "feat(dashboard): auto-generate floor and room codes"
```

---

### Task 4: Form checkpoint dari ruangan + default foto/selfie aktif

**Files:**
- Modify: `apps/dashboard/src/pages/admin/CheckpointAdmin.vue`
- Modify: `apps/dashboard/tests/unit/checkpoint-admin.spec.ts`

**Interfaces:**
- Consumes: `checkpointDraft`, `CHECKPOINT_DEFAULTS`, `zoneForRoom` dari Task 1; `checkpointCode` dari Task 1; `.code-input-row` dari Task 2.
- Produces: create checkpoint default mode "Dari ruangan" (pilih ruangan → nama, zona, kode terisi), mode "Checkpoint area", default `requires_photo=true`/`selfie_eligible=true`, kode otomatis + tombol buat ulang; edit tetap memuat data apa adanya dan tidak mengubah kode otomatis.

- [ ] **Step 1: Add failing contract test**

Di `checkpoint-admin.spec.ts` tambah assertions untuk `checkpointDraft`, `CHECKPOINT_DEFAULTS`, `Dari ruangan`, `Checkpoint area`, `roomGroups`, `@change="onRoomChange"`, `regenerateCode`, `codeTouched`, `code-input-row`, `v-for="room in group.rooms"`. Perbarui assertion lama `v-for="room in roomOptions"` menjadi `roomGroups`/`group.rooms`, tetap pertahankan `roomsForZone` dan `@change="onZoneChange"`.

- [ ] **Step 2: Run test to verify it fails**

Run: `cd apps/dashboard && npx vitest run tests/unit/checkpoint-admin.spec.ts`
Expected: FAIL karena token baru belum ada.

- [ ] **Step 3: Implement room-first checkpoint form**

- `emptyForm` memakai `CHECKPOINT_DEFAULTS` untuk `gps_required`, `gps_radius_m`, `requires_photo`, `selfie_eligible`, `is_active`.
- State `createMode = ref<'room' | 'area'>('room')`, `codeTouched = ref(false)`, `roomQuery = ref('')`; `isCreate = computed(() => editor.value === null)`.
- `existingCodes` = kode `rows` kecuali checkpoint yang sedang diedit.
- `generatedCode()`: mode ruangan → `checkpointDraft(room, zones, existingCodes).code` (kosong bila belum pilih ruangan); mode area → `checkpointCode({ buildingCode: selectedZone?.building?.code, name: form.name }, existingCodes)` (kosong bila nama kosong).
- `onRoomChange()`: cari room; set `name` dan `zone_id` dari `checkpointDraft`; hanya update `code` saat create dan `!codeTouched`.
- `onZoneChange()` tetap memakai `roomsForZone`; jika create mode ruangan dan room jadi kosong serta kode belum disentuh, kosongkan kode.
- `roomGroups` = `roomOptions` (`roomsForZone`) difilter `roomQuery` (kecualikan room terpilih dari filter agar tetap terlihat), diurutkan gedung/lantai/kode ruangan, lalu dikelompokkan per gedung untuk `<optgroup>`.
- Watch `[createMode, form.name, form.zone_id]`: saat create mode area dan `!codeTouched`, isi `generatedCode()`.
- `setCreateMode(mode)`: mode area mengosongkan `room_id`; mode ruangan mempertahankan nama/zona dan mengosongkan kode bila belum pilih ruangan; update kode otomatis bila belum disentuh.
- `regenerateCode()`: reset `codeTouched=false`, isi `generatedCode()`. `startCreate` reset mode ruangan/query/touched; `startEdit` set mode sesuai `room_id`, touched true.
- `save()`: validasi mode ruangan wajib pilih `room_id` saat create; jika kode kosong generate dulu; lalu validasi zona/kode/nama dan checklist seperti sebelumnya.
- Template modal:
  - Toggle mode hanya saat create: tombol "Dari ruangan" dan "Checkpoint area".
  - Saat create mode ruangan atau edit: input cari ruangan + `<select v-model="form.room_id" @change="onRoomChange">` dengan `<optgroup v-for="group in roomGroups" :label="...">` dan `<option v-for="room in group.rooms">` label `Lantai · KODE · Nama`.
  - Select zona tetap `@change="onZoneChange"`; saat create mode ruangan dan ruangan terpilih tanpa zona cocok tampilkan `.field-help` "Zona belum cocok otomatis; pilih manual."
  - Input kode memakai `.code-input-row`, tanpa `required`, `@input="codeTouched = true"`, maxlength 40, tombol `RefreshCw` memanggil `regenerateCode`.

- [ ] **Step 4: Run test and build**

Run: `cd apps/dashboard && npx vitest run tests/unit/checkpoint-admin.spec.ts && npm run build`
Expected: PASS dan build sukses.

- [ ] **Step 5: Commit**

```bash
git add apps/dashboard/src/pages/admin/CheckpointAdmin.vue apps/dashboard/tests/unit/checkpoint-admin.spec.ts
git commit -m "feat(dashboard): create checkpoints from rooms with auto-filled fields"
```

---

### Task 5: Batch create checkpoint dari ruangan

**Files:**
- Modify: `apps/dashboard/src/pages/admin/CheckpointAdmin.vue`
- Modify: `apps/dashboard/tests/unit/checkpoint-admin.spec.ts`

**Interfaces:**
- Consumes: `checkpointDraft`, `CHECKPOINT_DEFAULTS`, `sortRoomsForBatch` dari Task 1; `rows`, `zones`, `rooms` dari Task 4.
- Produces: tombol "Tambah massal", modal ceklis ruangan, filter gedung/pencarian, pilih semua ruangan yang tampil, default foto/selfie on, ringkasan berhasil/gagal, item gagal tetap terceklis.

- [ ] **Step 1: Add failing contract test**

Di `checkpoint-admin.spec.ts` tambah assertions untuk `Tambah massal`, `batchSelectedIds`, `batchGroups`, `batchShowAll`, `batchRequiresPhoto`, `batchSelfieEligible`, `submitBatch`, `sortRoomsForBatch`, `Checkpoint nonaktif`, `Sudah ada:`.

- [ ] **Step 2: Run test to verify it fails**

Run: `cd apps/dashboard && npx vitest run tests/unit/checkpoint-admin.spec.ts`
Expected: FAIL karena token baru belum ada.

- [ ] **Step 3: Implement batch modal**

- State batch: `batchOpen`, `batchSelectedIds`, `batchBuildingFilter`, `batchQuery`, `batchShowAll`, `batchRequiresPhoto=true`, `batchSelfieEligible=true`, `batchBusy`, `batchProgress`, `batchResult`.
- Computed `activeCheckpointsByRoom` dan `inactiveCheckpointsByRoom` dari `rows` (map `room_id` → daftar kode). Ruangan dengan checkpoint aktif disembunyikan default; toggle `batchShowAll` menampilkan semua. Ruangan yang hanya punya checkpoint nonaktif tetap tampil default dengan badge `Checkpoint nonaktif: <kode>`; yang punya checkpoint aktif berbadge `Sudah ada: <kode>`.
- `batchBuildings` dari `rooms`; `batchRooms` difilter gedung/pencarian lalu diurutkan `sortRoomsForBatch`; `batchGroups` dikelompokkan per gedung+lantai; `batchAllVisibleSelected` dan `toggleBatchAll` hanya untuk ruangan yang sedang tampil.
- `startBatch()` reset semua state dan buka modal; `closeBatch()` tidak menutup saat `batchBusy`.
- `submitBatch()`: urutkan ruangan terpilih via `sortRoomsForBatch`; `existing = new Set(rows.map(code))`; untuk tiap ruangan hitung `checkpointDraft(room, zones, existing)`; jika `zone_id` null catat gagal `"Zona untuk lantai ini belum ada."` tanpa memanggil API; selain itu `POST /admin/checkpoints` dengan `{ zone_id, room_id, code, name, ...CHECKPOINT_DEFAULTS, checklist_items: [] }`, tambahkan kode ke `existing` saat sukses, tangkap error per item. Update `batchProgress = { done, total }` tiap item. Setelah selesai muat ulang checkpoint (`refreshCheckpoints()`), set `batchResult = { ok, failed }`, dan `batchSelectedIds` hanya berisi id ruangan yang gagal.
- Topbar: tombol secondary "Tambah massal" memanggil `startBatch`.
- Modal "Tambah checkpoint massal": filter gedung, cari ruangan, toggle tampilkan yang sudah punya checkpoint, checkbox "Wajib foto" dan "Izinkan selfie" default true, daftar ruangan ceklis dengan badge status, tombol pilih semua/batal pilih semua, progres `Memproses x/N…`, ringkasan `Berhasil N checkpoint.` dan `Gagal: KODE (pesan), ...`, tombol Tutup dan `Buat N checkpoint`.

- [ ] **Step 4: Run test and build**

Run: `cd apps/dashboard && npx vitest run tests/unit/checkpoint-admin.spec.ts && npm run build`
Expected: PASS dan build sukses.

- [ ] **Step 5: Commit**

```bash
git add apps/dashboard/src/pages/admin/CheckpointAdmin.vue apps/dashboard/tests/unit/checkpoint-admin.spec.ts
git commit -m "feat(dashboard): batch create checkpoints from rooms"
```

---

### Task 6: Info versi/kedaluwarsa QR dan pilih cepat checkpoint

**Files:**
- Modify: `apps/dashboard/src/lib/qr.ts`
- Modify: `apps/dashboard/src/pages/admin/QrCodeAdmin.vue`
- Modify: `apps/dashboard/tests/unit/qr-batch.spec.ts`
- Modify: `apps/dashboard/tests/unit/qr-admin.spec.ts`

**Interfaces:**
- Consumes: `/admin/qr-codes/active` yang sudah ada.
- Produces:
  - `qrStatusLabel(active: { version: number; expires_at?: string | null } | null | undefined, now?: Date): string`
  - `qrStatusTone(active: { version: number; expires_at?: string | null } | null | undefined, now?: Date): 'muted' | 'ok' | 'warn' | 'danger'`

- [ ] **Step 1: Add failing tests**

Di `qr-batch.spec.ts` tambah test `qrStatusLabel`/`qrStatusTone` dengan `now = new Date('2026-12-21T08:00:00')`:
- `null` → label `Belum ada QR`, tone `muted`.
- `{ version: 2, expires_at: '2026-12-31T12:00:00' }` → label `v2 · exp 31 Des 2026`, tone `ok`.
- `{ version: 1, expires_at: null }` → label `v1 · tanpa kedaluwarsa`, tone `ok`.
- `{ version: 1, expires_at: '2026-12-25T12:00:00' }` → label `v1 · exp 25 Des 2026`, tone `warn`.
- `{ version: 1, expires_at: '2026-12-20T12:00:00' }` → label `v1 · kedaluwarsa 20 Des 2026`, tone `danger`.

Di `qr-admin.spec.ts` tambah assertions token `activeByCheckpoint`, `qrStatusLabel`, `qrStatusTone`, `selectMissingQr`, `Pilih yang belum punya QR`, `Kosongkan`, `Nonaktif`.

- [ ] **Step 2: Run tests to verify they fail**

Run: `cd apps/dashboard && npx vitest run tests/unit/qr-batch.spec.ts tests/unit/qr-admin.spec.ts`
Expected: FAIL karena fungsi/token belum ada.

- [ ] **Step 3: Implement QR status and quick selection**

- `lib/qr.ts`: import `formatDateTimeField`; implement `qrStatusLabel` (format tanggal dengan `formatDateTimeField(value, false)`; expired → `kedaluwarsa`, valid → `exp`, null/invalid → `tanpa kedaluwarsa`) dan `qrStatusTone` (expired `danger`, sisa ≤ 7 hari `warn`, lainnya `ok`, tanpa QR `muted`).
- `QrCodeAdmin.vue`: `activeByCheckpoint` computed map `checkpoint_id` → baris versi tertinggi; `activeCheckpoints` = checkpoint dengan `is_active !== false`; `now = new Date()`.
- Ganti checkbox pilih semua dengan tombol cepat `selectAll()`, `selectMissingQr()`, `clearSelection()` di header ceklis: "Pilih semua", "Pilih yang belum punya QR", "Kosongkan". `selectAll` dan `selectMissingQr` hanya memilih checkpoint aktif; `selectMissingQr` memilih yang tidak ada di `activeByCheckpoint`.
- Baris ceklis: checkbox `:disabled="checkpoint.is_active === false"`; badge `Nonaktif` untuk checkpoint nonaktif; tampilkan `qrStatusLabel(activeByCheckpoint.get(checkpoint.id), now)` dengan kelas tone; tombol `Histori` tetap ada. Baris nonaktif diberi kelas redup.
- CSS: hapus aturan `label span:last-child` yang memotong status; tambah `.cp-name` truncate, `.qr-status` margin-left auto, warna tone (`.qr-status-ok`, `.qr-status-warn`, `.qr-status-danger`, `.qr-status-muted`), `.picker-actions`, `.checkpoint-list li.inactive`.

- [ ] **Step 4: Run tests and build**

Run: `cd apps/dashboard && npx vitest run tests/unit/qr-batch.spec.ts tests/unit/qr-admin.spec.ts && npm run build`
Expected: PASS dan build sukses.

- [ ] **Step 5: Commit**

```bash
git add apps/dashboard/src/lib/qr.ts apps/dashboard/src/pages/admin/QrCodeAdmin.vue apps/dashboard/tests/unit/qr-batch.spec.ts apps/dashboard/tests/unit/qr-admin.spec.ts
git commit -m "feat(dashboard): show active QR version and expiry in checklist"
```

---

### Task 7: Verifikasi penuh dan dokumen

**Files:**
- Verify only; commit docs if not yet committed.

- [ ] **Step 1: Run full dashboard tests and build**

Run: `cd apps/dashboard && npm test && npm run build`
Expected: semua test PASS dan build sukses.

- [ ] **Step 2: Run backend regression**

Run: `cd apps/server && php artisan test --filter='CheckpointManagementTest|QrCodeTest'`
Expected: semua test PASS (peringatan ekstensi PHP boleh diabaikan).

- [ ] **Step 3: Browser verification with mocked API**

Jalankan Vite preview/dev server dashboard dan skrip Playwright sementara di `/tmp/opencode` yang mem-mock endpoint auth + admin. Verifikasi minimal:
1. Gedung: buka Tambah gedung, isi nama → kode terisi otomatis; edit kode manual lalu ubah nama → kode manual bertahan; klik Buat ulang → kode kembali mengikuti nama.
2. Checkpoint: buka Tambah checkpoint → default "Dari ruangan", foto wajib & selfie tercentang; pilih ruangan → nama, zona, kode terisi; ganti mode ke "Checkpoint area" → pilih zona dan isi nama → kode `CP-<GEDUNG>-<SLUG>`.
3. Batch checkpoint: buka Tambah massal, tampilkan 2 ruangan (1 tanpa zona), pilih semua, submit → ringkasan berhasil 1/gagal 1, ruangan gagal tetap terceklis, checkpoint baru muncul di daftar.
4. QR: halaman menampilkan `vN · exp ...`/`Belum ada QR`, checkpoint nonaktif tidak bisa dicek, tombol "Pilih yang belum punya QR" memilih checkpoint aktif tanpa QR aktif.

- [ ] **Step 4: Commit docs and any final fixes**

```bash
git add docs/superpowers/specs/2026-12-21-admin-quick-create-design.md docs/superpowers/specs/2026-12-21-admin-quick-actions-analysis.md docs/superpowers/plans/2026-12-21-admin-quick-create.md
git commit -m "docs(admin): add quick-create design, analysis, and implementation plan"
```

Pastikan `git status` tidak menampilkan file terlarang (`apps/server/storage`, `.env*`, keys, `google-services.json`, `dist`) yang ikut ter-stage.
