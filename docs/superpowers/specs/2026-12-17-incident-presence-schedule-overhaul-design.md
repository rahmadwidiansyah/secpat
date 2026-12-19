# Desain: Visibilitas Insiden, Satpam Duty Online, dan Perombakan Shift → Jadwal → Penugasan

Tanggal: 2026-12-17
Status: menunggu persetujuan

## Maksud dan alasan

Tiga masalah yang diselesaikan bersama:

1. Satpam tidak bisa melihat semua laporan insiden. Daftar hanya menampilkan laporan sendiri + broadcast darurat, dan detail dari peta jatuh ke data cache tanpa kronologi/foto.
2. "Satpam Duty" di dashboard dan badge On/Off di header HP masih membaca sesi check-in, bukan status aplikasi online. Satpam ingin menandai dirinya bertugas lewat Online/On Duty, terpisah dari patroli.
3. Alur penugasan terpisah dari jadwal. Penugasan dikelola di menu sendiri, statusnya manual dan tidak mencerminkan pelaksanaan patroli. Shift, jadwal, penugasan, dan bukti patroli belum menjadi satu alur kerja.

## Tujuan

- Semua satpam bisa melihat semua laporan insiden beserta kronologi dan foto, termasuk dari peta.
- Satpam Duty di dashboard dan badge header HP menunjukkan status online aplikasi (presence), bukan check-in.
- Hierarki kerja menjadi `shift → jadwal → penugasan`:
  - Shift = jam kerja + template rute default dan target putaran per rute.
  - Jadwal = pilih shift, tanggal, dan satpam. Rute default shift disalin ke penugasan tiap satpam.
  - Penugasan = milik satu jadwal dan satu satpam, berisi satu atau lebih rute, masing-masing dengan target putaran sendiri.
- Status penugasan dihitung otomatis dari sesi tugas dan sesi patroli, tampil di jadwal, dan bisa ditelusuri sampai detail patroli.
- Di HP, satpam menekan Mulai pada rute yang ingin dikerjakan.

## Non-tujuan

- Tidak mengubah logika checkpoint, QR, selfie, atau media patroli.
- Tidak mengubah tata letak peta, posisi bangunan, atau renderer peta.
- Tidak menghapus riwayat sesi tugas/patroli; hanya memindahkan tampilannya ke konteks penugasan.
- Tidak ada pencentangan manual status penugasan oleh supervisor; status murni turunan data nyata. Supervisor tetap bisa membatalkan penugasan.
- Tidak membuat generator jadwal bulanan otomatis. Template shift hanya menjadi nilai awal saat menambah penugasan.

## Keputusan yang sudah diambil

- Semua satpam boleh membaca semua insiden (daftar, detail, peta).
- Target putaran dihitung per rute (Opsi Y).
- Template shift = jam kerja + daftar rute default + target putaran per rute. Satpam tetap dipilih di jadwal.
- Pendekatan A (jadwal sebagai pusat penugasan) + B (template shift) dipilih; C (remodel tabel total) ditolak.
- Check-in (mulai tugas) tetap ada dan tetap mensyaratkan On Duty presence sebelum patroli dimulai.
- Slider hanya untuk On/Off Duty; mulai patroli dan mulai tugas tetap tombol biasa dengan konfirmasi.

## Batasan

- Seluruh teks UI berbahasa Indonesia, tanpa nilai enum mentah, tanpa em dash/en dash.
- Mobile tetap offline-first: SQLite adalah sumber tampilan, sinkron dari server lewat sync pull.
- Hindari dependensi Flutter/platform baru. APK target `https://secpat.widify.cyou`.
- Dashboard memakai Vue + TypeScript; tes vitest yang ada harus tetap lulus.
- Perubahan skema server harus punya migrasi yang mem-backfill data lama dan menjaga data patroli yang sudah ada.

---

## Bagian 1: Visibilitas insiden dan detail dari peta

### Akar masalah (terverifikasi)

- `IncidentService::list` membatasi guard ke `reporter_user_id = user` atau penerima broadcast. Akun `rahmad` hanya melihat 2 SOS miliknya; 6 laporan `guard01` tidak tampil.
- `IncidentService::show` memakai `authorizeView` yang sama, sehingga detail laporan orang lain mengembalikan 403.
- `IncidentRepositoryImpl.getIncidentDetail` menangkap semua error remote lalu jatuh ke data cache `IncidentDetail(incident: cached)` tanpa actions/attachments. Akibatnya sheet hanya menampilkan judul, deskripsi, status, dan "Belum ada tindak lanjut".
- `IncidentActionView.fromJson` membaca `occurred_at`, padahal server mengirim `created_at`, jadi waktu kronologi kosong.
- Peta membaca insiden terbuka dari SQLite lokal, tetapi sinkronisasi hanya menarik `/incidents/urgent` yang dibatasi penerima broadcast.

### Perubahan server

- `IncidentService::list`: hapus pembatasan guard; semua pengguna terautentikasi melihat semua insiden dengan filter yang sama.
- `IncidentService::show`: `authorizeView` mengizinkan supervisor dan semua guard. Tetap memuat relasi yang sama (actions, media, attachments, recipients).
- Tambahkan field respons `can_acknowledge` (boolean) di `show`: true hanya jika insiden urgent, status `submitted`, dan pengguna adalah penerima yang belum mengonfirmasi. Acknowledge tetap hanya untuk penerima.
- `urgent()` tidak berubah: tetap broadcast yang harus dikonfirmasi guard (dipakai inbox darurat dan buzzer).

### Perubahan mobile

- `IncidentDetail` menyimpan `canAcknowledge` dari respons; tombol "Akui insiden" hanya tampil bila true.
- `IncidentActionView.fromJson` membaca `occurred_at` lalu fallback `created_at`.
- Tampilkan waktu tiap aksi kronologi dengan format lokal seperti sekarang.
- `IncidentRepositoryImpl.getIncidentDetail`: bedakan gagal jaringan (boleh fallback cache) dan respons server (403/404/500 diteruskan sebagai error dengan pesan Indonesia + tombol coba lagi). Detail dari cache ditandai `fromCache`; sheet menampilkan catatan "Menampilkan data yang tersimpan. Kronologi dan foto butuh koneksi." agar tidak terlihat seperti detail lengkap.
- Sinkronisasi incident: tambahkan `incidentPuller` yang memanggil `getIncidentHistory()` (semua insiden) di alur sync yang sudah ada (saat aplikasi mulai, foreground sync 60 detik, dan setelah pull). Hasil upsert ke SQLite sehingga daftar dan peta (yang membaca insiden terbuka lokal) selalu memuat semua laporan.
- Peta: pin dibangun dari insiden terbuka lokal; setelah sync penuh, semua insiden terbuka muncul. Tap pin tetap memanggil `getIncidentDetail(placement.id)`.

---

## Bagian 2: Satpam Duty = presence online

### Perubahan server

- `GuardPresence` tetap sumber kebenaran online (`status = online` dan `last_seen_at` dalam 10 menit).
- `OverviewController` field `data.on_duty` diganti sumbernya dari `DutySession` aktif menjadi `GuardPresence` online:
  - Bentuk item: `id` (presence id), `guard_user_id`, `guard_name`, `username`, `device_name`, `online` (true), `last_seen_at`.
  - Filter: `status = online` dan `last_seen_at >= now() - ONLINE_WINDOW_MINUTES`.
  - Urut `last_seen_at` terbaru, limit 20.
- `Admin\PresenceController::index` tetap mengembalikan semua baris presence dengan flag `online`; dashboard memakai endpoint `/admin/presences` dan menyaring `online === true`.

### Dashboard

- `OverviewPage.vue`: kartu "Satpam online" (atau label setara, tanpa em dash) memakai `data.on_duty.length`; item daftar menampilkan nama, username, perangkat, dan "Terakhir terlihat <waktu>". Status badge memakai label Indonesia "Online". Empty state "Tidak ada satpam yang online saat ini.". Teks "sedang check-in" dihapus.
- `DutyMonitorPage.vue` (`/admin/duty`, menu "Satpam Duty"):
  - Mengganti isi menjadi daftar satpam yang aplikasinya online saja dari `/admin/presences`.
  - Kolom: nama, username, perangkat, terakhir terlihat; ringkasan jumlah online.
  - Tanpa tabel riwayat sesi tugas. Riwayat check-in/out dan patroli pindah ke detail penugasan di Jadwal.
  - Judul tetap "Satpam Duty", subjudul "Satpam yang aplikasinya sedang online".
- `OverviewOnDuty` di `api/overview.ts` diperbarui mengikuti bentuk baru.

### Mobile

- Badge header (`identity_header.dart`) memakai state presence `_onDuty` (`On` / `Off`), bukan `_dutyLabel(dutyState)`.
- `main_shell.dart` menghapus ketergantungan badge pada sesi check-in. Toggle drawer dan slider "Geser untuk On Duty" tetap memanggil `PresenceRepository.setOnDuty`.
- Saat aplikasi mulai/resume, `_loadPresence` membaca status server (`GET /api/v1/presence`) bila memungkinkan dan menyelaraskan state lokal; gagal jaringan tetap memakai state lokal.
- Heartbeat tetap lewat sync 60 detik yang sudah ada.
- Check-in tugas tetap ditolak tanpa presence online (sudah berlaku di server dan UI `canStart`).
- Jika satpam menekan Off Duty saat masih ada sesi tugas aktif, konfirmasi ditampilkan bahwa patroli tidak bisa dimulai sampai On Duty lagi. Server tidak perlu aturan baru di luar yang ada.

---

## Bagian 3: Shift → Jadwal → Penugasan (A + B)

### Model data server

Tabel baru `shift_routes` (template shift):
- `id` uuid, `shift_id` FK restrict, `route_id` FK restrict, `expected_patrol_count` int >= 1, `sort_order` int default 0, timestamps.
- Unik `(shift_id, route_id)`.

Tabel baru `assignment_routes` (rute per penugasan):
- `id` uuid, `assignment_id` FK cascade, `route_id` FK restrict, `expected_patrol_count` int >= 1, `sort_order` int default 0, timestamps.
- Unik `(assignment_id, route_id)`.

Perubahan `schedule_assignments`:
- Kolom `route_id` dan `expected_patrol_count` dipindahkan ke `assignment_routes` lalu dihapus.
- `status` menjadi lifecycle saja: `assigned` atau `cancelled` (plus `accepted/completed` lama tetap valid di constraint untuk kompatibilitas data). `completed` tidak lagi di-set otomatis; eksekusi dihitung. `update` tidak menerima `status` selain pembatalan.
- Unik `(schedule_id, guard_user_id)` lama diganti unique index parsial `(schedule_id, guard_user_id) WHERE status <> 'cancelled'`. Dengan begitu satpam yang penugasannya dibatalkan bisa ditugaskan lagi di jadwal yang sama sebagai baris penugasan baru; baris lama dan riwayat patrolinya tetap tersimpan.

Perubahan `patrol_sessions`:
- Tambah `assignment_route_id` nullable FK ke `assignment_routes` (restrict).
- Ganti unik `(duty_session_id, run_number)` menjadi unik `(duty_session_id, route_id, run_number)`.
- Partial unique index satu sesi `in_progress` per `duty_session_id` tetap berlaku: hanya satu patroli berjalan dalam satu waktu walau punya banyak rute.
- `run_number` dihitung per `(duty_session_id, route_id)`: `max(run_number) + 1`.

Migrasi:
- Buat `shift_routes` (kosong; dapat diisi lewat UI) dan `assignment_routes`.
- Backfill `assignment_routes` dari tiap baris `schedule_assignments` (route_id, expected_patrol_count, sort_order 0).
- Backfill `patrol_sessions.assignment_route_id` dengan mencocokkan `(assignment_id, route_id)` ke `assignment_routes`.
- Lepas constraint unik lama, pasang partial unique index baru. Hapus kolom lama setelah backfill.
- Seeder diperbarui: shift contoh punya default route; assignment contoh diisi lewat `assignment_routes`.

### Keputusan tepi (ditetapkan pelaksana)

- **Tugas ulang setelah batal**: menambah satpam yang pernah dibatalkan di jadwal yang sama membuat baris penugasan baru (id baru, duty session baru). Baris cancelled lama tidak diaktifkan kembali.
- **Pembatalan saat sedang bertugas**: penugasan atau jadwal tidak boleh dibatalkan bila ada sesi tugas aktif atau patroli `in_progress`; server menolak 422 dengan pesan Indonesia yang jelas. Supervisor harus menunggu check-out/penyelesaian patroli. Membatalkan jadwal (tanpa tugas aktif) otomatis membatalkan semua penugasan non-cancelled di jadwal itu dalam satu transaksi.
- **Mulai patroli offline**: rute penugasan dikunci begitu ada sesi tugas untuk penugasan itu (tidak bisa ditambah/dihapus/diubah). Pembatalan juga terkunci saat tugas aktif. Karena itu patroli yang dimulai offline dari cache selalu merujuk rute yang masih sah saat sync, dan tidak ada bukti yang dibuang. Jika perangkat offline memulai tugas untuk penugasan yang sudah dibatalkan di server, sync tetap ditolak dengan pesan Indonesia seperti perilaku check-in sekarang, dan data lokal tidak dihapus.
- **Rute di luar template**: template shift hanya nilai awal. Di tiap penugasan supervisor boleh menambah atau menghapus rute aktif mana pun dan mengubah target per rute. Shift boleh belum punya rute default; saat menambah petugas pada shift seperti itu, form rute terbuka dan mewajibkan minimal satu rute dengan teks bantuan yang jelas.

### Status eksekusi turunan

Dihitung server (dan tersedia di API) oleh satu service, mis. `AssignmentProgressService`, per penugasan dari `assignment_routes`, `duty_sessions`, `patrol_sessions`, dan waktu sekarang.

Status penugasan (kode internal → label Indonesia):
- `cancelled` → "Dibatalkan" (status lifecycle cancelled).
- `not_started` → "Belum mulai" (belum ada sesi tugas, jendela belum lewat).
- `missed` → "Tidak dikerjakan" (tanpa sesi tugas, waktu sudah lewat `window_end_at + late_grace_minutes`).
- `on_duty` → "Sedang bertugas" (sesi tugas aktif, tidak ada patroli berjalan).
- `patrolling` → "Patroli berjalan" (sesi tugas aktif dan ada patroli `in_progress`).
- `completed` → "Selesai" (sesi tugas selesai/exception dan semua target rute terpenuhi).
- `incomplete` → "Tidak lengkap" (sesi tugas selesai/exception dan ada target rute belum terpenuhi).

Progres per rute:
- `route_id`, `route_code`, `route_name`, `target`, `completed_runs` (jumlah sesi patroli berstatus `completed` untuk rute itu), `in_progress` (bool), `patrol_sessions` (ringkas: id, run_number, status, started_at_server, completed_at_server) untuk tautan detail.

Ringkasan penugasan: total target, total selesai, `target_met` (semua target rute selesai), `duty_session` ringkas (id, status, check_in_server_at, check_out_server_at).

Catatan: `patrol_sessions` yang `incomplete`/`cancelled` tidak menambah `completed_runs`. Jika rute diulang melebihi target, `completed_runs` tetap dilaporkan apa adanya (boleh > target) dan `target_met` true.

### API server

- `GET /admin/shifts`, `GET /admin/shifts/{shift}`: sertakan `routes: [{route_id, route_code, route_name, expected_patrol_count, sort_order}]`.
- `POST/PATCH /admin/shifts`: terima `routes[]` (minimal 0, rute aktif, target >= 1). Simpan ke `shift_routes`.
- `GET /admin/schedules`: setiap jadwal menyertakan `assignments` berisi:
  - `id`, `guard_user_id`, `guard_user`, `status` (lifecycle), `execution_status`, `execution_label` (label Indonesia), `target_met`, `duty_session`, `routes[]` (dengan progres + sesi patroli), `started_at`, `completed_at`.
  - Hitung massal tanpa N+1 (eager load relasi yang diperlukan, kumpulkan sesi per assignment).
  - Tetap sertakan `assignments_count` dan ringkasan jumlah penugasan selesai/berjalan/belum.
- `GET /admin/schedules/{schedule}`: detail sama dengan daftar untuk satu jadwal.
- Assignment endpoints (`/admin/assignments`) tetap ada untuk kompatibilitas:
  - `POST`: `schedule_id`, `guard_user_id`, `routes: [{route_id, expected_patrol_count}]` (wajib minimal 1 rute unik). Jika `routes` tidak dikirim dan request lama mengirim `route_id`, konversi ke satu entri `assignment_routes`.
  - `PATCH`: boleh ubah `routes[]` (hanya sebelum ada sesi tugas; setelah ada sesi tugas tolak dengan pesan jelas).
  - `DELETE`: membatalkan penugasan (status cancelled). Tidak ada set manual status selesai.
  - Pemeriksaan tumpang tindih jadwal per satpam tetap.
- Jika jadwal dibuat dengan `guard_user_ids` opsional (daftar satpam), server menyalin `shift_routes` ke tiap assignment baru. Jika tidak dikirim, supervisor menambah satpam lewat aksi "Tambah petugas" di jadwal.
- Mobile `GET /api/v1/my/schedules`: setiap assignment menyertakan `routes[]` (route_id, route_name, expected_patrol_count, sort_order, sequence_mode, route_version) dan progres `completed_runs` per rute dari sesi patroli miliknya.

### Perilaku patroli

- `PatrolSessionService::start`:
  - Validasi `route_id` wajib ada di `assignment_routes` milik assignment sesi tugas. Tolak dengan `ROUTE_NOT_ASSIGNED`.
  - Tolak jika sesi patroli `in_progress` lain sudah ada (perilaku lama).
  - `run_number` per `(duty_session_id, route_id)`.
  - Isi `assignment_route_id`.
  - Tidak ada pembatasan target: satpam boleh mengulang rute melebihi target (hitungan dilaporkan apa adanya).
- `PatrolSessionService::complete` dan sync tidak berubah selain tautan `assignment_route_id`.

### Dashboard

- `ShiftAdmin.vue`: tambah editor "Rute default & target putaran" di form shift (daftar baris rute + jumlah putaran, bisa tambah/hapus baris). Tampilkan ringkas di kartu shift.
- `ScheduleAdmin.vue`:
  - Kalender dan panel hari tetap. Di dalam kartu jadwal, daftar penugasan langsung dimuat (tanpa pindah halaman) dan bisa ditambah/diubah/dibatalkan di situ.
  - "Tambah petugas": pilih satu atau lebih satpam aktif; rute + target disalin dari template shift jadwal tersebut; supervisor bisa menyesuaikan target per rute sebelum simpan.
  - Tiap penugasan menampilkan: nama satpam, status eksekusi (badge Indonesia), progres per rute (`x/y putaran`), dan tombol "Lihat patroli" menuju sesi patroli terbaru/aktif (`/admin/patrol/:id`), atau daftar sesi bila lebih dari satu.
  - Form edit penugasan hanya bisa mengubah rute/target bila belum ada sesi tugas; setelah ada sesi tugas rute terkunci dan hanya bisa dibatalkan.
- Menu "Penugasan" dihapus dari navigasi; route `/admin/assignments` dialihkan ke `/admin/schedules`. Komponen `AssignmentAdmin.vue` tidak lagi dirutekan (boleh dihapus bila tidak ada referensi lain).
- `PatrolDetailPage` tetap target tautan detail patroli. Halaman Patroli tetap ada sebagai daftar lintas jadwal.
- `DutyMonitorPage` menjadi halaman satpam online (Bagian 2). Riwayat sesi tugas tersedia di detail penugasan.

### Mobile

- Skema SQLite (drift) naik versi: tabel baru `assignment_routes` (`assignment_id`, `route_id`, `route_name`, `expected_patrol_count`, `sort_order`) dengan migrasi yang menyalin `route_id`/`expected_patrol_count` lama dari tabel `assignments`. Kolom lama di `assignments` boleh dipertahankan sementara atau dihapus setelah semua kode pindah; minimal tidak lagi dibaca sebagai sumber utama.
- Sync pull `_applyAssignment`: simpan field assignment utama, lalu ganti seluruh baris `assignment_routes` milik assignment dari payload `routes[]`.
- `DutyAssignment` entity: tambah `routes: List<AssignmentRoute>` (routeId, routeName, expectedPatrolCount, sequenceMode, routeVersion). Turunan utama: daftar rute tampil di kartu jadwal.
- Tasks tab:
  - Kartu jadwal menampilkan shift dan jam, lalu daftar rute dengan progres `x/y putaran` per rute.
  - Setelah check-in (sesi tugas aktif): tiap rute punya tombol "Mulai" (atau "Lanjutkan" bila patroli rute itu sedang berjalan). Menekan tombol membuat sesi patroli untuk rute tersebut; satu patroli berjalan dalam satu waktu, rute lain nonaktif sementara.
  - Rute dengan target tercapai menampilkan penanda "Target tercapai" dan tombol "Ulangi" tetap tersedia bila tidak ada patroli berjalan.
  - Progres dibaca dari SQLite lokal (sesi patroli tersimpan offline), sehingga tetap jalan tanpa jaringan.
  - Tanpa On Duty: hanya daftar rute dan jadwal yang tampil, tombol mulai nonaktif (perilaku sekarang).
- `task_history` dan rekap kinerja menyesuaikan hitungan per rute.

### Potensi dampak dan penanganan

- Mobile sync payload lama tanpa `routes`: jika payload assignment tidak punya `routes`, pertahankan rute lokal yang ada; jika assignment baru tanpa `routes`, kosongkan daftar rute.
- Patrol session lama: backfill `assignment_route_id`; sesi tanpa assignment_route_id (data lama yang assignment-nya sudah dihapus) tetap valid dengan kolom nullable.
- Laporan operasional (`OperationsReportService`) dan PDF insiden yang membaca `assignment->route`/`status`: sesuaikan agar membaca `assignment_routes` (ambil rute pertama atau daftar) dan tidak bergantung pada status manual.
- Seed `DemoDataSeeder` dan `TvriOperationalDemoSeeder`: sesuaikan dengan skema baru agar seeder tetap jalan.

---

## Rencana pengujian

Server (PHPUnit feature):
- Guard melihat semua insiden di `list` dan `show`; `can_acknowledge` benar untuk penerima dan false untuk non-penerima; acknowledge non-penerima tetap 403.
- Overview `on_duty` hanya berisi presence online yang belum kedaluwarsa; presence offline/stale tidak muncul.
- Shift CRUD dengan `routes[]`; jadwal dengan banyak satpam menyalin template; validasi rute duplikat dan target >= 1.
- Assignment multi-rute; update rute ditolak setelah ada sesi tugas.
- `PatrolSessionService::start` menerima rute yang ditugaskan, menolak rute tak ditugaskan, menomori putaran per rute, dan tetap menolak dua patroli berjalan bersamaan.
- Status turunan: belum mulai, tidak dikerjakan, sedang bertugas, patroli berjalan, selesai (semua target rute), tidak lengkap.
- Migrasi backfill: data lama dengan satu rute tetap menghasilkan assignment_routes dan tautan sesi patroli.

Dashboard (vitest):
- Helper pemetaan label/badge status eksekusi Indonesia.
- Logika kalender jadwal tetap lulus; komponen baru diuji bila ada helper murni.
- Smoke Playwright: halaman Jadwal menampilkan penugasan + status + tautan patroli; halaman Satpam Duty hanya menampilkan presence online; Overview memakai data online.

Mobile (flutter test):
- Parse detail insiden: `created_at` kronologi, `can_acknowledge`, `fromCache`.
- Header On/Off mengikuti presence, bukan status check-in.
- Sync assignment dengan banyak rute dan progres per rute; migrasi SQLite.
- Tasks tab: menampilkan beberapa rute dengan target masing-masing, tombol Mulai per rute, hanya satu patroli berjalan.

## Yang diserahkan ke pelaksana

- Nama file migrasi, nama kelas service, dan detail struktur respons JSON selama kontrak di atas terpenuhi.
- Gaya visual komponen mengikuti komponen yang ada (GlassCard di mobile, card/badge di dashboard).
- Penyesuaian tes yang sudah ada bila bentuk payload berubah.
- Urutan implementasi: insiden → presence/duty → model shift/jadwal/penugasan → dashboard → mobile → deploy dan APK.
