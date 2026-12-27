# Audit UI/UX Dashboard Web

Tanggal audit: 27 Desember 2026  
Scope: `apps/dashboard` saja. `apps/mobile` tidak termasuk.

Audit menilai aksesibilitas, kejelasan identitas, biaya aksi, state loading/error/empty, responsive behavior, serta pengulangan informasi. Audit ini tidak mengubah kontrak backend/API, database, autentikasi server, atau konektor network.

## Temuan

### `/login` — `LoginPage.vue`

- Halaman menjadi gerbang publik dan harus tetap memiliki jalur keyboard yang jelas untuk form masuk.
- State autentikasi dan pesan error perlu tetap dibedakan dari state loading agar kegagalan dapat dipahami pengguna.

### `/setup` — `SetupPage.vue`

- Halaman setup publik memiliki biaya aksi tinggi karena kesalahan konfigurasi dapat menghambat penggunaan dashboard.
- Validasi dan pesan status harus tetap terlihat tanpa bergantung pada warna saja.

### `/overview` — `OverviewPage.vue`

- Ringkasan operasional memuat KPI, insiden urgent, petugas online, jadwal, dan perangkat dalam satu halaman; heading section diperlukan untuk navigasi pembaca layar.
- Nama petugas tidak boleh jatuh ke `guard_user_id`/UUID ketika nama tidak tersedia.
- Ringkasan urgent tidak boleh diduplikasi sebagai badge header dan kartu isi.
- Data overview dipolling; pengguna memerlukan konteks refresh tanpa kehilangan data lama.

### `/map` — `MapPage.vue`

- Kontrol peta berbasis ikon membutuhkan nama aksesibel dan state toggle yang eksplisit.
- Peta adalah referensi lokasi statis, bukan pelacakan petugas langsung; batasan ini harus terlihat.
- Panel daftar bangunan dan detail terpilih memiliki state buka/tutup yang perlu dapat dipahami oleh keyboard dan pembaca layar.

### `/incidents` — `IncidentListPage.vue`

- Daftar insiden harus menyajikan status, prioritas, waktu, dan aksi tanpa mengekspos enum teknis sebagai copy utama.
- Badge urgent yang mengulang ringkasan overview menambah noise.
- Auto-refresh perlu diberi konteks waktu agar pengguna memahami perubahan data.

### `/incidents/:id` — `IncidentDetailPage.vue`

- Identitas guard, penerima broadcast, prioritas, dan tipe aksi harus memakai nama manusiawi bila tersedia, dengan fallback yang jujur bila tidak tersedia.
- Selector status sebelumnya dapat memilih transisi pertama sebagai nilai awal, bukan status aktual insiden.
- Status notifikasi dan tipe tindakan teknis tidak boleh tampil mentah kepada pengguna.
- Aksi assignment, status, prioritas, evidence, dan broadcast perlu tetap dibedakan secara visual dan semantik.

### `/admin/guards` — `GuardAdmin.vue`

- CRUD guard menggunakan pola tabel/form bersama; identitas utama sebaiknya nama, bukan ID.
- Aksi per baris perlu memiliki konteks baris agar tidak ambigu.

### `/admin/devices` — `DeviceAdmin.vue`

- Device ID dapat bersifat teknis; nama perangkat dan status koneksi perlu menjadi informasi utama bila tersedia.
- State loading, error, empty, dan aksi CRUD mengikuti komponen bersama.

### `/admin/settings` — `SettingsAdmin.vue`

- Pengaturan memiliki dampak global; label field dan konfirmasi aksi harus tetap eksplisit.
- Nilai teknis tidak boleh menjadi satu-satunya penjelasan bagi pengguna.

### `/admin/buildings` — `BuildingAdmin.vue`

- Tabel gedung perlu menonjolkan kode/nama yang dapat dikenali dan status aktif.
- Form dan aksi delete perlu mempertahankan konteks entitas.

### `/admin/directory` — `BuildingDirectoryAdmin.vue`

- Directory adalah entry point hierarki gedung/lantai; navigasi ke detail lantai harus jelas.
- ID internal bukan identitas utama ketika nama gedung tersedia.

### `/admin/directory/:floorId` — `FloorPlanAdmin.vue`

- Detail floor plan memiliki konteks parent yang perlu tetap terlihat saat mengelola data lantai.
- Aksi upload/edit/delete perlu memiliki state dan feedback yang jelas.

### `/admin/zones` — `ZoneAdmin.vue`

- Zona perlu ditampilkan dengan nama dan konteks gedung/lantai, bukan UUID.
- Tabel bersama perlu menjaga overflow horizontal pada viewport kecil.

### `/admin/checkpoints` — `CheckpointAdmin.vue`

- Checkpoint perlu memakai nama/kode yang dapat dipindai pengguna dan menampilkan relasi zona/gedung bila tersedia.
- Aksi CRUD tidak boleh hanya bergantung pada posisi kolom.

### `/admin/qr-codes` — `QrCodeAdmin.vue`

- QR code membutuhkan pembedaan jelas antara kode yang dapat dicetak, status, dan entitas terkait.
- Aksi generate/download perlu menyampaikan hasil dan kegagalan secara eksplisit.

### `/admin/routes` — `RouteAdmin.vue`

- Rute patrol perlu menampilkan nama dan urutan yang dapat dipahami, bukan daftar ID mentah.
- Aksi pengelolaan rute memiliki biaya kesalahan tinggi dan memerlukan konfirmasi yang jelas.

### `/admin/shifts` — `ShiftAdmin.vue`

- Shift perlu mengutamakan nama, waktu, dan status aktif.
- Format waktu harus konsisten dengan halaman operasional.

### `/admin/schedules` — `ScheduleAdmin.vue`

- Jadwal adalah sumber konteks assignment; status dan waktu perlu dibaca sebagai informasi utama.
- Aksi create/update/delete harus mempertahankan data tabel saat refresh berlangsung.

### `/admin/assignments` — redirect ke `/admin/schedules`

- Route dipertahankan sebagai alias kompatibilitas dan mengarahkan pengguna ke halaman jadwal yang menjadi sumber data assignment.

### `/admin/face-verifications` — `FaceVerificationReviewPage.vue`

- Review verifikasi wajah memerlukan status, identitas terkait, dan aksi review yang tidak ambigu.
- Hasil review harus memiliki state loading/error/empty yang jelas.

### `/admin/reports` — `ReportsPage.vue`

- Laporan memiliki kepadatan informasi tinggi; filter, rentang waktu, dan hasil perlu memiliki label yang jelas.
- Download/export adalah aksi berbiaya tinggi dan memerlukan feedback.

### `/admin/audit-logs` — `AuditLogPage.vue`

- Log audit adalah data teknis; waktu, aktor, aksi, dan target perlu dipisahkan secara terbaca.
- UUID boleh tetap tersedia sebagai detail teknis, tetapi bukan identitas utama bila nama tersedia.

### `/admin/duty` — `DutyMonitorPage.vue`

- Monitor duty adalah halaman operasional; status online/offline dan nama petugas perlu diprioritaskan.
- State refresh dan kegagalan pembacaan data perlu terlihat.

### `/admin/patrol` — `PatrolMonitorPage.vue`

- Monitor patrol perlu mengutamakan status, rute, petugas, dan waktu terakhir.
- Status teknis perlu menggunakan label manusiawi yang konsisten.

### `/admin/patrol/:id` — `PatrolDetailPage.vue`

- Detail patrol membutuhkan breadcrumb/konteks entitas dan urutan aktivitas yang jelas.
- ID patrol hanya menjadi metadata teknis bila nama atau kode tersedia.

### `not-found`

- Route fallback perlu memberi penjelasan singkat, aksi kembali, dan jalur kembali ke dashboard.
- Pesan tidak boleh membocorkan detail teknis router.

## Perubahan

- Shell dashboard memakai `main#main-content` semantik dengan `tabindex="-1"` untuk skip link.
- Navigation drawer mobile tidak lagi diperlakukan sebagai modal semu dengan `aria-modal="true"`; tersedia fallback fokus yang sesuai dengan pola drawer.
- Label kontrol tema mengikuti tema aktif.
- `ModalDialog` dan `ConfirmDialog` memiliki relasi `aria-labelledby`/`aria-describedby`, label tombol tutup, scroll lock browser, pemulihan fokus, dan viewport mobile `100dvh`.
- Guard SSR/non-browser mencegah scroll lock mengakses `document` saat test atau render tanpa DOM.
- `displayName`, `formatPriorityLabel`, dan `formatActionTypeLabel` menyediakan fallback manusiawi tanpa mengarang nama dari ID.
- Overview dan incident detail tidak lagi menampilkan ID guard/penerima sebagai identitas utama; status insiden dimulai dari status aktual.
- Admin CRUD memiliki caption tabel, `scope="col"`, label aksi per baris, `aria-busy`, dan status refresh yang mempertahankan baris lama.
- Kontrol ikon MapPage memiliki `aria-label`; toggle memiliki `aria-pressed`; peta tetap menyatakan dirinya sebagai referensi lokasi statis.
- Overview memiliki asosiasi heading section dan tidak mengulang badge urgent sebagai chrome tambahan.
- Incident list memberi konteks auto-refresh dan menghapus ringkasan urgent duplikat.

## Verifikasi

- Focused shell/dialog tests: `15 passed`.
- Focused display/incident/overview tests: `19 passed`.
- Focused admin/map/overview tests: `13 passed`.
- Dashboard suite terakhir: `60` test files, `310` tests passed.
- Verifikasi build dashboard dijalankan melalui `npm run build` sebagai pemeriksaan akhir.
- Perubahan hanya berada dalam scope dashboard web dan tidak mengubah kontrak backend/API.

## Ditunda

- Resolusi nama guard, user, device, dan aktor yang membutuhkan field related object dari backend/API tidak ditambahkan di frontend. Frontend hanya memakai field nama yang sudah tersedia dan fallback manusiawi.
- Filter insiden baru tidak ditambahkan karena memerlukan keputusan produk dan/atau contract API tambahan.
- Pelacakan petugas live pada peta tidak ditambahkan; MapPage tetap menjadi referensi lokasi statis.
- Perubahan domain state, database, autentikasi server, dan konektor network tidak dilakukan.
- Smoke test browser/runtime belum menjadi bagian dari suite headless ini; hasil di atas berasal dari test kontrak/unit dan build.
