# Mobile Checklist, Temuan & Dokumentasi Design

Date: 2026-12-10
Status: Proposed (approach A approved in conversation)

## Intent

Setelah scan QR checkpoint valid, satpam mengisi checklist kondisi checkpoint, mencatat temuan, dan bila perlu menyertakan foto/selfie. Hasil checklist dan temuan terkirim ke server sehingga supervisor bisa melihatnya di dashboard.

## Findings (current state)

- Dashboard Checkpoint sudah bisa mengatur item checklist per checkpoint (`checklist_items`), dan `CheckpointController` sudah menyimpannya.
- Server sudah menerima event `checklist.submitted` dan menyimpan `patrol_checklist_results`.
- Mobile belum punya cache item checklist, belum menyinkronkannya, belum punya UI checklist, dan belum pernah mengirim event checklist.
- Layar foto/selfie hanya terbuka bila `route_checkpoint.photo_required` atau rencana selfie server aktif, dan mewajibkan minimal satu media.

## Goals

- Item checklist checkpoint tersedia offline di HP.
- Setelah scan valid, satpam melihat checklist dan memilih Lulus / Temuan / Tidak berlaku, plus catatan opsional.
- "Tidak ada temuan" mengisi semua item sebagai Lulus dan langsung menyimpan.
- Foto/selfie bisa diambil secara opsional dari alur yang sama, atau dilewati.
- Hasil checklist terkirim berurutan setelah event scan dan muncul di dashboard.

## Non-goals

- Mengubah editor checklist dashboard.
- Checklist per item dengan foto terpisah.
- Anotasi gambar atau tanda tangan digital pada hasil checklist.

## Design

### Data & sync

- Bootstrap checkpoint menyertakan `checklist_items` aktif (server eager load).
- Mobile menambah tabel Drift `checkpoint_checklist_items` (id, checkpoint_id, item_key, label, description, is_required, sort_order, is_active), schema version 4.
- Sync processor menyimpan ulang item per checkpoint saat checkpoint diterima (replace-all, karena bootstrap otoritatif).

### Flow scan

1. Scan valid → muat item checklist dari cache.
2. Tampilkan bottom sheet:
   - tiap item: segmen Lulus / Temuan / Tidak berlaku + field catatan;
   - checkbox "Sertakan foto" dan "Sertakan selfie" (opsional);
   - tombol "Tidak ada temuan" dan "Simpan".
3. Saat Simpan, app mencatat event checkpoint (dengan media bila dipilih) lalu mengantrekan event `checklist.submitted` dengan `results: [{item_key, label, result, note}]`.
4. Outbox menjaga urutan: scan lebih dulu, checklist kedua.
5. Layar kamera yang ada dilonggarkan: `requirePhoto`/`requireSelfie` bisa dipaksa atau opsional, dan ada jalan "Lewati dokumentasi".

### Server

- Bootstrap: eager load `checklistItems` aktif pada checkpoint.
- Validasi event checklist: `results` array, `item_key` string, `result` in `pass|fail|not_applicable`, `note` nullable string.

## Testing

- Server: bootstrap memuat item checklist; event checklist menyimpan hasil (sudah ada) dan menolak result tak dikenal.
- Mobile: DAO cache, sync processor item checklist, payload outbox checklist, widget test bottom sheet dengan hasil default.
- Browser/device: scan satu checkpoint, isi temuan, simpan, lihat hasil di dashboard.

## Decisions made

- Hasil per item: `pass`, `fail`, `not_applicable` (label Indonesia: Lulus, Temuan, Tidak berlaku).
- Checklist hanya tampil bila checkpoint punya item; foto/selfie tetap bisa dipilih dari sheet yang sama.
- Temuan tidak mewajibkan foto, tetapi foto dianjurkan lewat checkbox.
