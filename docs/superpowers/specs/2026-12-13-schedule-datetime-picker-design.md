# Desain: Date picker khusus untuk jadwal patroli

Tanggal: 2026-12-13
Status: menunggu persetujuan

## 1. Tujuan dan alasan

Form tambah/edit jadwal di dashboard masih memakai kontrol bawaan browser
(`<input type="date">` dan `<input type="datetime-local">`). Kontrol itu tidak
bisa di-styling penuh, format jamnya tergantung region browser (bisa 12 jam
dengan AM/PM), dan tidak ada cara eksplisit untuk mengetik nilai.

Yang diinginkan: date/time picker buatan sendiri yang mengikuti desain
dashboard, selalu 24 jam (`HH:mm`), dan punya opsi mengetik nilai.

## 2. Ruang lingkup

**Goals**
- Komponen `DateTimeField` yang bisa dipakai untuk tanggal saja maupun tanggal + jam.
- Tampilan mengikuti token desain (`styles.css`), bukan kontrol native.
- Jam selalu 24 jam, tanpa AM/PM.
- Opsi ketik manual dengan validasi dan pesan galat.
- Mengganti tiga field di `ScheduleAdmin.vue` tanpa mengubah format data.

**Non-goals**
- Tidak menyentuh aplikasi mobile.
- Tidak mengubah payload API, format database, atau logika `save()`.
- Tidak membuat rentang waktu (range) atau pemilih timezone.
- Tidak mengganti filter tanggal lain (laporan, audit, monitor patroli) pada
  iterasi ini; komponennya dibuat agar bisa dipakai ulang nanti.

**Anti-goals**
- Nilai yang dikirim tidak boleh berubah format atau bergeser timezone.
- Mode edit tidak boleh mengizinkan perubahan tanggal.
- Tidak boleh ada `toLocaleTimeString` yang bisa menghasilkan 12 jam.
- Tanpa dependensi baru.

## 3. Batasan

- Vue 3 + TypeScript, komponen bersama di `apps/dashboard/src/components/ui/`.
- Token desain di `apps/dashboard/src/styles.css`; saat ini hanya `ModalDialog`
  yang ada di folder `ui/`.
- Nilai form yang ada: `form.duty_date` = `YYYY-MM-DD` (nonaktif saat edit),
  `form.starts_at` / `form.ends_at` = `YYYY-MM-DDTHH:mm` (opsional; kosong
  berarti mengikuti jam shift). `save()` mengubahnya ke ISO lewat
  `new Date(...).toISOString()` dan memvalidasi dengan `scheduleTimeError`.
- `tests/unit/schedule-admin.spec.ts` saat ini menguji `type="date"` di sumber
  halaman; tes itu harus diperbarui.

## 4. Pendekatan

- **A. Komponen sendiri (dipilih).** Tanpa dependensi, gaya sepenuhnya mengikuti
  token, perilaku 24 jam dan mode ketik bisa ditentukan persis.
- B. Library `@vuepic/vue-datepicker`. Cepat dan teruji, tetapi menambah
  dependensi dan tetap perlu styling.
- C. Styling native seadanya. Murah, tetapi popup kalender browser tidak bisa
  di-styling sehingga tidak memenuhi permintaan.

Alasan memilih A: proyek konsisten menghindari dependensi baru, hanya satu form
yang memakainya, dan kebutuhan format/perilakunya spesifik.

## 5. Keputusan desain

### 5.1 API komponen

`apps/dashboard/src/components/ui/DateTimeField.vue`

```ts
props: {
  modelValue: string;       // '' | 'YYYY-MM-DD' | 'YYYY-MM-DDTHH:mm'
  withTime?: boolean;       // default true
  disabled?: boolean;       // default false
  defaultTime?: string;     // 'HH:mm', default '08:00', dipakai saat nilai kosong
  placeholder?: string;
  id?: string;
}
emits: { 'update:modelValue': [string] }
```

Kontrak nilai tidak berubah: tanggal saja menghasilkan `YYYY-MM-DD`, tanggal +
jam menghasilkan `YYYY-MM-DDTHH:mm`. Atribut native `required` pada input lama
hilang, tetapi `save()` di halaman sudah memvalidasi `duty_date` saat membuat
jadwal, jadi tidak ada celah.

### 5.2 Tampilan pemicu

```
┌ Tanggal ────────────────────────────┐
│ [ 13 Des 2026 · 08:30 ]      📅  ×  │
└─────────────────────────────────────┘
```

- Tombol (bukan input) dengan ikon kalender; teks placeholder `Pilih tanggal`
  atau `Pilih tanggal & jam` saat kosong.
- Tombol `×` hanya muncul bila tidak disabled, ada nilai, dan field opsional.
- `disabled` menampilkan field redup dan tidak membuka popover.

### 5.3 Popover

```
┌─ Desember 2026 ────────────── ‹  › ─┐
│ Sen Sel Rab Kam Jum Sab Min         │
│ 30  1   2   3   4   5   6           │
│  7  8   9  10  11  12  13           │
│ ... grid 6 minggu, hari ini bercincin
│                                    │
│ Jam   [08] : [30]   Sekarang       │
│ Ketik [13/12/2026 08:30] [Terapkan] │
│                      [Bersihkan]   │
└────────────────────────────────────┘
```

- Grid selalu 6 minggu (42 sel), Senin di kolom pertama, hari bulan tetangga
  tetap tampil redup dan bisa diklik.
- Klik hari langsung meng-commit tanggal (jam yang ada dipertahankan).
- Baris jam hanya tampil bila `withTime`; input tersegmentasi `HH` dan `MM`
  dengan `inputmode="numeric"`, panah atas/bawah menaikkan/menurunkan, dan
  otomatis pindah segmen setelah dua digit.
- `Sekarang` mengisi tanggal + jam saat ini; `Bersihkan` mengosongkan nilai.
- Klik di luar atau `Esc` menutup popover; nilai yang sudah di-commit tetap.

### 5.4 Mode ketik

Input teks di dalam popover, dengan hint format. Format yang diterima:

- Tanggal + jam: `dd/MM/yyyy HH:mm`, `dd-MM-yyyy HH:mm`, `yyyy-MM-dd HH:mm`,
  `dd/MM/yyyy` (jam memakai jam yang sedang dipilih), dan `HH:mm` (tanggal
  memakai tanggal yang sedang dipilih).
- Tanggal saja: `dd/MM/yyyy`, `dd-MM-yyyy`, `yyyy-MM-dd`.
- String kosong mengosongkan nilai.
- Pemisah `/` dan `-`; spasi berlebih diabaikan; tahun kabisat dihitung benar.
- `Enter` atau tombol `Terapkan` memproses. Bila tidak valid: border merah,
  pesan `Format tidak dikenali. Gunakan dd/MM/yyyy HH:mm.`, dan nilai tidak
  diubah.

### 5.5 Format 24 jam

Semua tampilan jam dibentuk manual dengan padding (`HH:mm`), bukan lewat
`toLocaleTimeString`. Tanggal ditampilkan dengan `toLocaleDateString('id-ID')`
untuk nama bulan Indonesia (`Des`), sedangkan jam selalu dari fungsi sendiri.

### 5.6 Posisi dan lapisan

- Popover di-`Teleport` ke `body` dengan `position: fixed`, dihitung dari
  `getBoundingClientRect()` pemicu, dibalik ke atas bila ruang bawah kurang,
  dan dijepit ke viewport.
- Posisi dihitung ulang saat scroll/resize selama terbuka.
- `z-index` harus di atas lapisan modal (lihat nilai modal di `styles.css`).

### 5.7 Integrasi di `ScheduleAdmin.vue`

```html
<label>Tanggal<DateTimeField v-model="form.duty_date" :with-time="false" :disabled="!isCreate" /></label>
<label>Jam mulai (opsional)<DateTimeField v-model="form.starts_at" :default-time="shiftStart" /></label>
<label>Jam selesai (opsional)<DateTimeField v-model="form.ends_at" :default-time="shiftEnd" /></label>
```

`shiftStart`/`shiftEnd` adalah computed dari shift terpilih (potongan `HH:mm`
dari `starts_at`/`ends_at` shift). `save()`, `scheduleTimeError`, dan
`toDateTimeLocal` tidak berubah.

### 5.8 Aksesibilitas

- Pemicu: `<button type="button">` dengan `aria-haspopup="dialog"` dan
  `aria-expanded`.
- Popover: `role="dialog"` dan `aria-label`; fokus masuk ke hari terpilih saat
  dibuka dan kembali ke pemicu saat ditutup.
- Grid hari: navigasi panah, `Home`/`End`, `PageUp`/`PageDown`, `Enter`, `Esc`;
  `aria-pressed` untuk hari terpilih; roving `tabindex`.
- Segmen jam/menit: `aria-label="Jam"` / `"Menit"`.
- Input ketik: label terlihat, hint dan galat terhubung lewat `aria-describedby`.

## 6. Helper murni di `src/lib/datetime.ts`

Fungsi lama tidak diubah. Tambahan:

- `parseDateTimeInput(raw, { withTime, baseDate }) : string | null`
- `formatDateTimeField(value, withTime) : string` (mis. `13 Des 2026 · 08:30`)
- `formatTime24(hour, minute) : string`
- `monthGrid(year, month) : Array<{ date: Date; inMonth: boolean }>`
- `addMonths(date, delta) : Date`

## 7. Rencana tes

- `tests/unit/datetime.spec.ts` (perluas): parsing semua format valid, input
  tidak valid (bulan 13, 31 Februari, jam 24, menit 60), tahun kabisat,
  penggabungan `HH:mm` dengan tanggal dasar, grid 42 sel Senin-pertama,
  `addMonths` melintasi tahun, dan format 24 jam.
- `tests/unit/datetime-field.spec.ts` (baru, `@vue/test-utils`): render nilai,
  buka/tutup popover, klik hari meng-emit dengan jam dipertahankan, edit segmen
  jam, ketik valid lalu `Enter`, ketik tidak valid menampilkan galat tanpa emit,
  tombol bersihkan, disabled tidak membuka, mode tanggal saja menyembunyikan
  baris jam, dan `Esc` menutup.
- `tests/unit/schedule-admin.spec.ts`: ganti asersi `type="date"` menjadi
  asersi pemakaian `DateTimeField` dengan `:with-time="false"`.

## 8. Yang diserahkan ke pelaksana

- Nilai `z-index` persis mengikuti lapisan modal yang ada.
- Detail mikro animasi/transisi popover (opsional, mengikuti pola dashboard).
- Apakah `defaultTime` juga diisi dari jam shift pada field tanggal saja
  (tidak perlu; hanya untuk `starts_at`/`ends_at`).

## 9. Ukuran pekerjaan

Kecil–sedang: satu komponen baru, lima helper murni, integrasi tiga field, dan
tiga berkas tes. Tidak ada perubahan backend atau skema data.
