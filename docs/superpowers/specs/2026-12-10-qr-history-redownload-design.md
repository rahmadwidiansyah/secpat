# QR History & Re-download Design

Date: 2026-12-10
Status: Approved in conversation (approach A)

## Intent

Supervisor bisa melihat histori QR per checkpoint dan mengunduh ulang QR lama sebagai PNG/PDF, dengan nama file yang memuat nama checkpoint dan versi QR.

## Goals

- Histori QR per checkpoint menampilkan versi, status, waktu aktif, masa berlaku, tenggang, dan waktu revoke.
- Setiap baris histori bisa diunduh ulang (PNG/PDF) memakai payload bertanda tangan yang persis sama dengan saat diterbitkan.
- Nama file: `<nama checkpoint>-v<versi>.png` / `.pdf`.

## Non-goals

- Histori lintas semua checkpoint dalam satu tabel.
- Perubahan format payload atau kunci penandatangan.
- Regenerasi QR baru dari baris histori.

## Approaches Considered

- **A (dipilih):** endpoint histori mengembalikan `qr` (payload string kanonik) dan `print` per baris; frontend memakai ulang helper unduh yang ada.
- **B:** frontend menyusun ulang payload dari array `payload`. Ditolak: rawan beda urutan key/encoding, QR bisa tidak valid.
- **C:** migrasi kolom payload string. Ditolak: array payload sudah cukup dan `payloadString()` deterministik.

## Design

Server `GET /admin/checkpoints/{checkpoint}/qr-codes` memetakan setiap baris menjadi atribut model ditambah:

```json
{ "qr": "<payload string>", "print": { "checkpoint_code": "...", "checkpoint_name": "...", "version": 3 } }
```

`QrSigningService::payloadString()` dipakai agar string identik dengan respons issue. Frontend:

- `src/lib/qr.ts` mengekspor `qrFilename(name, version)` dan memakainya untuk PNG/PDF.
- `QrCodeAdmin.vue` menampilkan tabel histori dengan tombol Unduh PNG/PDF per baris; tombol Revoke tetap untuk status aktif.

## Testing

- Server feature test: index mengembalikan `qr` yang sama dengan payload issue dan metadata print, tanpa private key.
- Dashboard unit: `qrFilename` menyanitasi nama; kontrak halaman memuat unduhan histori dan kolom waktu.
