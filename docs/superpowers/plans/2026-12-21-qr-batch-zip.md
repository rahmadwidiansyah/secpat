# QR Batch Terbit & Unduh ZIP Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Admin bisa menerbitkan versi QR baru untuk banyak checkpoint sekaligus (ceklis semua/sebagian) dan mengunduh semua QR aktif sebagai ZIP berisi PNG kartu siap cetak.

**Architecture:** Satu endpoint backend baru mengembalikan daftar QR aktif beserta string payload dan metadata cetak. Batch terbit memakai endpoint terbit per checkpoint yang sudah ada. Halaman QR merender tiap kartu ke kanvas lalu membungkus PNG-nya jadi ZIP di browser dengan `jszip`.

**Tech Stack:** Laravel 12 + PHPUnit, Vue 3 + TypeScript + Vitest, `qrcode`, `jszip`, Playwright untuk verifikasi manual.

**Spec:** `docs/superpowers/specs/2026-12-21-qr-batch-zip-design.md`

## Global Constraints

- Hanya `role:supervisor` yang boleh mengakses endpoint dan halaman QR.
- Private key tidak boleh pernah muncul di respons API, UI, log, atau ZIP.
- Tidak ada migrasi database.
- Jangan commit `.env*`, `google-services.json`, private key, `apps/server/storage/**`, atau `build-artifacts/`.
- Kegagalan satu checkpoint pada batch tidak boleh membatalkan checkpoint lain.
- Perilaku terbit satu checkpoint yang sudah ada tidak boleh berubah.
- File di dalam ZIP hanya PNG; tidak ada PDF atau manifest.

## Review Focus

- Payload QR yang di-encode ulang dari kolom jsonb harus tetap terverifikasi di mobile (canonical JSON) - tes Task 1.
- Dua checkpoint dengan kode yang sama saat ZIP harus menghasilkan nama file unik - tes Task 2.
- Batch terbit dengan sebagian gagal (checkpoint nonaktif atau key hilang) harus tetap menerbitkan sisanya dan menampilkan ringkasan - verifikasi Task 4.
- Daftar QR aktif kosong tidak boleh menghasilkan ZIP rusak tanpa pesan - tes Task 2 dan Task 4.
- `activated_at` null pada kartu harus jatuh ke waktu sekarang dengan format tanggal Indonesia - tes Task 3.

---

### Task 1: Endpoint daftar QR aktif

**Files:**
- Modify: `apps/server/routes/api.php:176-178`
- Modify: `apps/server/app/Http/Controllers/Api/V1/Admin/QrCodeController.php`
- Test: `apps/server/tests/Feature/Admin/QrCodeTest.php`

**Interfaces:**
- Consumes: `QrSigningService::payloadString(array): string`, `CheckpointQrCode::checkpoint(): BelongsTo`.
- Produces: `GET /api/v1/admin/qr-codes/active` ->
  `{data: [{id, checkpoint_id, checkpoint_code, checkpoint_name, version, key_id, status, activated_at, expires_at, grace_until, qr}]}`.

- [ ] **Step 1: Write the failing tests**

Tambahkan dua tes ke `QrCodeTest`. Ubah helper `checkpoint()` agar menerima kode/nama dan memakai kode bangunan/zone unik:

```php
private function checkpoint(string $code = 'CP-001', string $name = 'Lobby'): Checkpoint
{
    $building = Building::create(['code' => 'BLD-'.$code, 'name' => 'Gedung '.$name]);
    $zone = Zone::create(['building_id' => $building->id, 'code' => 'Z-'.$code, 'name' => 'Lantai 1']);

    return Checkpoint::create([
        'zone_id' => $zone->id,
        'code' => $code,
        'name' => $name,
        'requires_photo' => true,
    ]);
}
```

```php
public function test_active_qr_endpoint_lists_only_active_codes_with_payload(): void
{
    [, $token] = $this->supervisorWithToken();
    $first = $this->checkpoint('CP-001', 'Lobby');
    $second = $this->checkpoint('CP-002', 'Gudang');

    $issued = $this->withToken($token)
        ->postJson("/api/v1/admin/checkpoints/{$first->id}/qr-codes", ['validity_days' => 30])
        ->assertCreated();
    $revoked = $this->withToken($token)
        ->postJson("/api/v1/admin/checkpoints/{$second->id}/qr-codes", ['validity_days' => 30])
        ->assertCreated();
    $this->withToken($token)
        ->postJson("/api/v1/admin/qr-codes/{$revoked->json('data.id')}/revoke")
        ->assertOk();

    $response = $this->withToken($token)
        ->getJson('/api/v1/admin/qr-codes/active')
        ->assertOk()
        ->assertJsonCount(1, 'data')
        ->assertJsonPath('data.0.checkpoint_code', 'CP-001')
        ->assertJsonPath('data.0.checkpoint_name', 'Lobby')
        ->assertJsonPath('data.0.version', 1);

    $entry = $response->json('data.0');
    $this->assertSame($issued->json('qr'), $entry['qr']);
    $this->assertSame('test-key', json_decode($entry['qr'], true)['key_id']);
    $this->assertStringNotContainsString('PRIVATE KEY', $response->getContent());
}

public function test_guard_cannot_list_active_qr_codes(): void
{
    [, $token] = $this->guardWithToken();

    $this->withToken($token)
        ->getJson('/api/v1/admin/qr-codes/active')
        ->assertStatus(403);
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `cd apps/server && php artisan test --filter='active_qr|guard_cannot_list_active'`
Expected: FAIL - 404 route tidak ditemukan untuk tes pertama; tes kedua gagal karena route tidak ada (bukan 403).

- [ ] **Step 3: Implement `active()` and the route**

Di `QrCodeController`, tambahkan setelah `index()`:

```php
public function active(): JsonResponse
{
    $qrCodes = CheckpointQrCode::query()
        ->where('status', 'active')
        ->with('checkpoint:id,code,name')
        ->orderBy('checkpoint_id')
        ->orderByDesc('version')
        ->get()
        ->map(fn (CheckpointQrCode $qr) => [
            'id' => $qr->id,
            'checkpoint_id' => $qr->checkpoint_id,
            'checkpoint_code' => $qr->checkpoint?->code,
            'checkpoint_name' => $qr->checkpoint?->name,
            'version' => $qr->version,
            'key_id' => $qr->key_id,
            'status' => $qr->status,
            'activated_at' => $qr->activated_at?->toIso8601ZuluString(),
            'expires_at' => $qr->expires_at?->toIso8601ZuluString(),
            'grace_until' => $qr->grace_until?->toIso8601ZuluString(),
            'qr' => $this->signer->payloadString($qr->payload),
        ]);

    return response()->json(['data' => $qrCodes]);
}
```

Di `routes/api.php`, di dalam grup `admin` (dekat route QR yang ada):

```php
Route::get('qr-codes/active', [QrCodeController::class, 'active']);
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `cd apps/server && php artisan test --filter=QrCodeTest`
Expected: PASS - semua tes QrCodeTest hijau.

- [ ] **Step 5: Commit**

```bash
git add apps/server/routes/api.php apps/server/app/Http/Controllers/Api/V1/Admin/QrCodeController.php apps/server/tests/Feature/Admin/QrCodeTest.php
git commit -m "feat(qr): list active checkpoint QR codes for batch export"
```

---

### Task 2: Helper nama file dan penyusunan ZIP

**Files:**
- Modify: `apps/dashboard/package.json`, `apps/dashboard/package-lock.json`
- Modify: `apps/dashboard/src/lib/qr.ts`
- Test: `apps/dashboard/tests/unit/qr-batch.spec.ts` (baru)

**Interfaces:**
- Consumes: `safeFilename` yang sudah ada di `qr.ts`.
- Produces:
  - `export type ActiveQrEntry = { checkpoint_code: string; checkpoint_name: string; version: number; activated_at: string | null; qr: string }`
  - `export type ZipEntry = { name: string; data: Blob }`
  - `export function activeQrFileName(code: string, version: number): string`
  - `export async function zipQrCards(entries: ActiveQrEntry[], deps: { render: (entry: ActiveQrEntry) => Promise<Blob>; zip: (files: ZipEntry[]) => Promise<Blob> }): Promise<Blob>`
  - `export async function zipBlobs(files: ZipEntry[]): Promise<Blob>`

- [ ] **Step 1: Install the dependency**

Run: `cd apps/dashboard && npm install jszip`
Expected: `jszip` masuk `dependencies`.

- [ ] **Step 2: Write the failing tests**

`apps/dashboard/tests/unit/qr-batch.spec.ts`:

```ts
import { describe, expect, it, vi } from 'vitest';
import { activeQrFileName, zipQrCards, type ActiveQrEntry, type ZipEntry } from '../../src/lib/qr';

const entry = (code: string, version = 1): ActiveQrEntry => ({
  checkpoint_code: code,
  checkpoint_name: `Nama ${code}`,
  version,
  activated_at: '2026-12-20T14:39:00Z',
  qr: `payload-${code}`,
});

describe('nama file QR aktif', () => {
  it('memakai kode checkpoint dan versi', () => {
    expect(activeQrFileName('GPO-SEKRE', 3)).toBe('GPO-SEKRE-v3.png');
  });

  it('membersihkan karakter yang tidak aman', () => {
    expect(activeQrFileName('GPO / Sekre', 1)).toBe('GPO-Sekre-v1.png');
  });
});

describe('penyusunan ZIP QR', () => {
  it('merender semua QR dan menyerahkan daftar file ke zip', async () => {
    const rendered: string[] = [];
    const received: ZipEntry[] = [];
    const zip = vi.fn(async (files: ZipEntry[]) => {
      received.push(...files);
      return new Blob(['zip-result']);
    });

    const result = await zipQrCards([entry('CP-A'), entry('CP-B')], {
      render: async (item) => {
        rendered.push(item.checkpoint_code);
        return new Blob([item.qr]);
      },
      zip,
    });

    expect(rendered).toEqual(['CP-A', 'CP-B']);
    expect(zip).toHaveBeenCalledTimes(1);
    expect(received.map((file) => file.name)).toEqual(['CP-A-v1.png', 'CP-B-v1.png']);
    expect(await result.text()).toBe('zip-result');
  });

  it('tidak menimpa file saat nama bentrok', async () => {
    const received: ZipEntry[] = [];
    await zipQrCards([entry('CP-A'), entry('CP-A')], {
      render: async () => new Blob(['x']),
      zip: async (files) => {
        received.push(...files);
        return new Blob(['zip']);
      },
    });

    expect(received.map((file) => file.name)).toEqual(['CP-A-v1.png', 'CP-A-v1-2.png']);
  });
});
```

- [ ] **Step 3: Run test to verify it fails**

Run: `cd apps/dashboard && npm test -- --run tests/unit/qr-batch.spec.ts`
Expected: FAIL - `activeQrFileName`/`zipQrCards` tidak diekspor.

- [ ] **Step 4: Implement the helpers in `qr.ts`**

Tambahkan import dan fungsi. Nama bentrok diberi akhiran `-2`, `-3`, dst sebelum `.png`:

```ts
import JSZip from 'jszip';

export type ActiveQrEntry = {
  checkpoint_code: string;
  checkpoint_name: string;
  version: number;
  activated_at: string | null;
  qr: string;
};
export type ZipEntry = { name: string; data: Blob };

export function activeQrFileName(code: string, version: number): string {
  return `${safeFilename(code)}-v${version}.png`;
}

export async function zipQrCards(
  entries: ActiveQrEntry[],
  deps: { render: (entry: ActiveQrEntry) => Promise<Blob>; zip: (files: ZipEntry[]) => Promise<Blob> },
): Promise<Blob> {
  const used = new Set<string>();
  const files: ZipEntry[] = [];
  for (const entry of entries) {
    const base = activeQrFileName(entry.checkpoint_code, entry.version);
    let name = base;
    let counter = 2;
    while (used.has(name)) name = base.replace(/\.png$/, `-${counter++}.png`);
    used.add(name);
    files.push({ name, data: await deps.render(entry) });
  }
  return deps.zip(files);
}

export async function zipBlobs(files: ZipEntry[]): Promise<Blob> {
  const zip = new JSZip();
  for (const file of files) zip.file(file.name, file.data);
  return zip.generateAsync({ type: 'blob' });
}
```

- [ ] **Step 5: Run test to verify it passes**

Run: `cd apps/dashboard && npm test -- --run tests/unit/qr-batch.spec.ts`
Expected: PASS - 4 tes hijau.

- [ ] **Step 6: Commit**

```bash
git add apps/dashboard/package.json apps/dashboard/package-lock.json apps/dashboard/src/lib/qr.ts apps/dashboard/tests/unit/qr-batch.spec.ts
git commit -m "feat(qr): compose active QR cards into a zip"
```

---

### Task 3: Renderer kartu QR ke PNG

**Files:**
- Modify: `apps/dashboard/src/lib/qr.ts`
- Test: `apps/dashboard/tests/unit/qr-batch.spec.ts`

**Interfaces:**
- Consumes: `QrPrintMetadata` dan `formatDateTime` dari `../../lib/datetime`.
- Produces:
  - `export function drawQrCard(ctx: CanvasRenderingContext2D, meta: QrPrintMetadata, qr: CanvasImageSource, layout?: { width: number; qrSize: number }): void`
  - `export async function qrCardPng(meta: QrPrintMetadata, qrDataUrl: string): Promise<Blob>`

- [ ] **Step 1: Write the failing test**

Tambahkan ke `qr-batch.spec.ts`. Konteks palsu mencatat teks yang digambar:

```ts
import { drawQrCard } from '../../src/lib/qr';

function fakeContext() {
  const texts: string[] = [];
  const ctx = {
    fillStyle: '',
    font: '',
    textAlign: '',
    textBaseline: '',
    fillRect: () => {},
    beginPath: () => {},
    roundRect: () => {},
    fill: () => {},
    drawImage: () => {},
    fillText: (text: string) => texts.push(text),
  };
  return { ctx, texts };
}

it('menggambar kode, nama, dan footer versi pada kartu', () => {
  const { ctx, texts } = fakeContext();
  drawQrCard(
    ctx as unknown as CanvasRenderingContext2D,
    { code: 'GPO-SEKRE', name: 'Ruang Sekretariat', version: 1, issuedAt: '2026-12-20T14:39:00Z' },
    {} as CanvasImageSource,
  );

  expect(texts).toContain('GPO-SEKRE');
  expect(texts).toContain('Ruang Sekretariat');
  expect(texts.some((text) => text.startsWith('Versi 1 · Diterbitkan '))).toBe(true);
});
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd apps/dashboard && npm test -- --run tests/unit/qr-batch.spec.ts`
Expected: FAIL - `drawQrCard` tidak diekspor.

- [ ] **Step 3: Implement `drawQrCard` and `qrCardPng`**

Kartu putih dengan sudut membulat; teks kode abu-abu di atas, nama tebal, QR di tengah, footer kecil. Default `layout` `{ width: 1024, qrSize: 760 }`; tinggi kartu `width + 180`. Gunakan `formatDateTime(meta.issuedAt)` untuk footer. `qrCardPng` membuat kanvas, memuat `qrDataUrl` lewat `Image`, memanggil `drawQrCard`, lalu `canvas.toBlob(resolve, 'image/png')`.

- [ ] **Step 4: Run test to verify it passes**

Run: `cd apps/dashboard && npm test -- --run tests/unit/qr-batch.spec.ts`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add apps/dashboard/src/lib/qr.ts apps/dashboard/tests/unit/qr-batch.spec.ts
git commit -m "feat(qr): render printable QR cards to png"
```

---

### Task 4: Ceklis batch, terbit batch, dan tombol unduh ZIP di halaman QR

**Files:**
- Modify: `apps/dashboard/src/pages/admin/QrCodeAdmin.vue`
- Modify: `apps/dashboard/src/lib/qr.ts` (tambahkan `saveBlob`)

**Interfaces:**
- Consumes: `GET /api/v1/admin/qr-codes/active`, `POST /api/v1/admin/checkpoints/{id}/qr-codes`, `activeQrFileName`, `zipQrCards`, `zipBlobs`, `qrCardPng`, `toPngDataUrl`.
- Produces: `export function saveBlob(blob: Blob, filename: string): void` di `qr.ts`.

- [ ] **Step 1: Add `saveBlob`**

Di `qr.ts`:

```ts
export function saveBlob(blob: Blob, filename: string): void {
  const url = URL.createObjectURL(blob);
  const anchor = document.createElement('a');
  anchor.href = url;
  anchor.download = filename;
  anchor.click();
  URL.revokeObjectURL(url);
}
```

- [ ] **Step 2: State and logic in `QrCodeAdmin.vue`**

Tambahkan:
- `const selectedIds = ref<string[]>([])`, `const activeRows = ref<any[]>([])`, `const zipBusy = ref(false)`, `const batch = ref<{ ok: number; failed: { code: string; message: string }[] } | null>(null)`.
- `const allSelected = computed(() => checkpoints.value.length > 0 && selectedIds.value.length === checkpoints.value.length)`.
- `function toggleAll() { selectedIds.value = allSelected.value ? [] : checkpoints.value.map((c) => c.id); }`.
- Di `load()`, setelah checkpoint dimuat, ambil `activeRows.value = (await api.get('/admin/qr-codes/active')).data.data ?? []`.
- `async function issueBatch()`: kembalikan bila tidak ada pilihan; set `submitting`; loop `selectedIds.value` berurutan memakai `admin.postRaw` dengan `validity_days`/`grace_days`; hitung `ok` dan kumpulkan `failed` (kode checkpoint + pesan error); set `batch`; panggil `loadForCheckpointRows()` bila ada checkpoint histori terpilih; set `submitting = false`.
- `async function downloadActiveZip()`: ambil ulang daftar aktif, untuk tiap entri render `qrCardPng({ code, name, version, issuedAt: activated_at ?? new Date().toISOString() }, await toPngDataUrl(entry.qr, 900))`, lalu `zipQrCards(entries, { render, zip: zipBlobs })` dan `saveBlob(blob, \`qr-aktif-${todayLocalDate()}.zip\`)`; tangani error ke `msg`.
- `function selectHistory(id: string) { checkpoint_id.value = id; void loadForCheckpoint(); }`.

- [ ] **Step 3: Template and styles**

Ganti `<select>` checkpoint dengan daftar ceklis:

```html
<section class="card checkpoint-picker">
  <div class="picker-head">
    <h2>Checkpoint</h2>
    <label class="check-all">
      <input type="checkbox" :checked="allSelected" @change="toggleAll" /> Pilih semua
    </label>
  </div>
  <ul class="checkpoint-list">
    <li v-for="checkpoint in checkpoints" :key="checkpoint.id">
      <label>
        <input v-model="selectedIds" type="checkbox" :value="checkpoint.id" />
        <span class="mono">{{ checkpoint.code }}</span>
        <span>{{ checkpoint.name }}</span>
      </label>
      <button type="button" class="link" @click="selectHistory(checkpoint.id)">Histori</button>
    </li>
  </ul>
  <!-- input masa berlaku & tenggang yang sudah ada -->
  <div class="actions issue-actions">
    <button class="primary" type="button" :disabled="!selectedIds.length || submitting" @click="issueBatch">
      <QrCode class="icon-xs" aria-hidden="true" />
      {{ submitting ? 'Menerbitkan...' : `Terbitkan QR untuk ${selectedIds.length} checkpoint` }}
    </button>
    <button class="secondary" type="button" :disabled="zipBusy || !activeRows.length" @click="downloadActiveZip">
      <Download class="icon-xs" aria-hidden="true" />
      {{ zipBusy ? 'Menyiapkan ZIP...' : `Unduh QR aktif (${activeRows.length}) ZIP` }}
    </button>
  </div>
  <p v-if="batch" class="meta">
    Berhasil {{ batch.ok }} checkpoint.
    <template v-if="batch.failed.length">Gagal: {{ batch.failed.map((item) => `${item.code} (${item.message})`).join(', ') }}</template>
  </p>
</section>
```

Perbarui stat keempat menjadi Checkpoint, Public key, QR aktif (`activeRows.length`), Total histori QR. Pertahankan bagian histori per checkpoint dan aside public keys. Tambahkan CSS untuk `.checkpoint-list` (baris flex, scroll maksimal 280px) dan `.picker-head`.

- [ ] **Step 4: Verify the build**

Run: `cd apps/dashboard && npm run build`
Expected: exit 0, tanpa error TypeScript.

- [ ] **Step 5: Verify in the browser (read-only, tanpa menerbitkan QR produksi)**

Jalankan `npm run dev -- --port 5174`, login sebagai supervisor lewat Playwright ke `https://secpat.widify.cyou`, buka `/admin/qr-codes`.
Expected:
- Daftar checkpoint dengan ceklis dan "Pilih semua" tampil.
- Klik "Unduh QR aktif (N) ZIP" menghasilkan file `qr-aktif-<tanggal>.zip`; `unzip -l` menunjukkan satu PNG per QR aktif dengan nama `<KODE>-v<versi>.png`.
- Untuk batch terbit, mock `POST **/qr-codes` dengan `page.route` dan pastikan satu request per checkpoint terpilih serta ringkasan berhasil/gagal tampil. Jangan menekan tombol terbit tanpa mock.

- [ ] **Step 6: Commit**

```bash
git add apps/dashboard/src/pages/admin/QrCodeAdmin.vue apps/dashboard/src/lib/qr.ts
git commit -m "feat(qr): batch issue and zip download on the QR admin page"
```

---

### Task 5: Verifikasi akhir

**Files:** tidak ada perubahan kode.

- [ ] **Step 1: Jalankan semua tes yang relevan**

```bash
cd apps/server && php artisan test --filter=QrCodeTest
cd apps/dashboard && npm test
cd apps/dashboard && npm run build
```
Expected: semua hijau dan build sukses.

- [ ] **Step 2: Cek isi ZIP sekali lagi**

Unduh ZIP lewat halaman, ekstrak, dan pastikan tiap PNG berisi kartu yang sama dengan pratinjau cetak (kode, nama, QR, footer versi + tanggal) dan tidak ada payload/private key yang bocor sebagai file teks.

- [ ] **Step 3: Commit sisa perubahan bila ada**

```bash
git status --short
```
Expected: tidak ada file tak terlacak baru selain runtime storage yang sudah ada.
