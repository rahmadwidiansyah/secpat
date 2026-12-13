# QR History & Re-download Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans (user chose native execution).

**Goal:** Histori QR per checkpoint bisa diunduh ulang sebagai PNG/PDF dengan nama file `<nama checkpoint>-v<versi>`.

**Architecture:** Endpoint histori menyertakan payload string kanonik per baris; halaman QR memakai helper unduh yang sama untuk QR baru maupun lama.

**Tech Stack:** Laravel API, Vue 3 + TypeScript, Vitest, PHPUnit.

**Spec:** `docs/superpowers/specs/2026-12-10-qr-history-redownload-design.md`

## Global Constraints

- Tidak ada dependensi baru.
- Payload string harus persis sama dengan respons issue (`QrSigningService::payloadString`).
- Semua copy UI berbahasa Indonesia.

## Review Focus

- Payload lama harus identik byte-per-byte, bukan hasil rekonstruksi frontend.
- Private key tidak boleh muncul di respons histori.
- Baris revoked/superseded tetap bisa diunduh untuk arsip.
- Nama checkpoint dengan karakter non-filename harus tersanitasi.

---

### Task 1: Server exposes signed payload in QR history

**Files:**
- Modify: `apps/server/app/Http/Controllers/Api/V1/Admin/QrCodeController.php`
- Test: `apps/server/tests/Feature/Admin/QrCodeTest.php`

**Interfaces:**
- Produces: `data[].qr: string`, `data[].print: { checkpoint_code, checkpoint_name, version }`.

- [ ] Step 1: Tambah assertion di `QrCodeTest` bahwa index mengembalikan `qr` yang sama dengan respons issue untuk versi yang sama, plus metadata print.
- [ ] Step 2: Jalankan: `php artisan test --filter=QrCodeTest` → FAIL karena `qr` belum ada.
- [ ] Step 3: Map hasil index dengan `$this->signer->payloadString($qr->payload)` dan `print`.
- [ ] Step 4: Jalankan ulang → PASS.

### Task 2: Dashboard history table with re-download

**Files:**
- Modify: `apps/dashboard/src/lib/qr.ts`
- Modify: `apps/dashboard/src/pages/admin/QrCodeAdmin.vue`
- Test: `apps/dashboard/tests/unit/qr.spec.ts`
- Test: `apps/dashboard/tests/unit/qr-admin.spec.ts`

**Interfaces:**
- Produces: `qrFilename(name: string, version: number): string`.

- [ ] Step 1: Tambah test `qrFilename('Pintu Utama', 3) === 'Pintu-Utama-v3'` dan ubah ekspektasi PDF menjadi `Pintu-Utama-v3.pdf`; tambah kontrak halaman untuk tombol unduh histori dan kolom waktu.
- [ ] Step 2: Jalankan `npx vitest run tests/unit/qr.spec.ts tests/unit/qr-admin.spec.ts` → FAIL.
- [ ] Step 3: Implementasikan `qrFilename`, pakai di PNG/PDF, dan render tabel histori dengan `qr.qr`.
- [ ] Step 4: Jalankan ulang → PASS; lalu `npm test -- --run` dan `npm run build`.
