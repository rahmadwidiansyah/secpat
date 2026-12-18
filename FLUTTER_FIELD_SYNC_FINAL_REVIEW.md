# Flutter Field Sync Resilience: Targeted Final Review

- **Branch:** `feat/flutter-field-sync-resilience`
- **Review date:** 2026-12-18
- **Scope:** empat temuan terbuka: integritas referensi media, isolasi progres putaran, rekonsiliasi `pendingServer`, dan UX konektivitas serta refresh sinkronisasi.
- **Mode:** review terarah dan perbaikan defect yang terbukti. Tidak ada fitur baru, reset branch, atau perubahan keputusan produk.

## Ringkasan Hasil

| ID | Severity | Temuan | Status |
| --- | --- | --- | --- |
| C-01 | Critical | Sesi duty tampil aktif sebelum server menerima | **Fixed sebagian**, residual Medium |
| C-02 | Critical | Item sinkronisasi ditolak hilang setelah restart atau perubahan koneksi | **Fixed**, residual test gap Low |
| H-01 | High | Progres putaran lintas duty saling mewarisi | **Fixed** |
| H-02 | High | Penghapusan file media hanya menghitung `outbox_uploads` | **Fixed**, residual Medium |
| H-03 | High | Tombol mulai tugas tidak dinonaktifkan saat offline | **Open** |
| H-04 | High | Pusat Sinkronisasi tidak refresh setelah sync | **Open** |
| H-05 | High | Header mencampur presence dan status duty | **Open** |
| H-06 | High | Konfirmasi duty memakai substring `duty_id_map` | **Open** |
| M-01 | Medium | `execution_status` server belum di-pull ke SQLite | **Open, sengaja ditunda** |
| M-02 | Medium | UI tidak menampilkan state `pendingServer` | **Open** |
| M-03 | Medium | Test Pusat Sinkronisasi tidak membuktikan persistensi item rejected | **Open** |
| L-01 | Low | Increment outbox dan run number tidak atomik | **Open** |
| L-02 | Low | Residual mapping legacy masih ada | **Open** |

## 1. Metode dan Bukti

Pemeriksaan memakai kode aktual pada branch, bukan ringkasan commit:

- Skema lokal: `apps/mobile/lib/core/database/app_database.dart`
- DAO media: `apps/mobile/lib/core/database/dao/media_assets_dao.dart`
- DAO patroli: `apps/mobile/lib/core/database/dao/patrol_sessions_dao.dart`
- DAO duty: `apps/mobile/lib/core/database/dao/duty_sessions_dao.dart`
- Repository duty/patrol: `apps/mobile/lib/features/duty/data/repositories/duty_repository_impl.dart`, `apps/mobile/lib/features/patrol/data/repositories/patrol_repository_impl.dart`
- Sinkronisasi: `apps/mobile/lib/features/sync/data/repositories/sync_repository_impl.dart`, `apps/mobile/lib/features/sync/presentation/bloc/sync_bloc.dart`, `apps/mobile/lib/features/sync/presentation/bloc/sync_state.dart`
- Shell dan Tasks: `apps/mobile/lib/features/shell/presentation/screens/main_shell.dart`, `apps/mobile/lib/features/tasks/presentation/screens/tasks_tab.dart`, `apps/mobile/lib/features/sync/presentation/screens/sync_center_screen.dart`

Verifikasi akhir:

- `flutter test`: **530 test lulus**.
- `flutter analyze`: **bersih**.

## 2. Integritas Referensi Media

### Pemilik referensi yang ditemukan

| Sumber | Bentuk referensi | Diperhitungkan |
| --- | --- | --- |
| `MediaAssets` | `file_path`, `incident_id`, `patrol_event_id`, `server_media_id` | Ya, termasuk aset lain dengan path sama |
| `OutboxUploads` | `media_asset_id` ke `MediaAssets` | Ya |
| `Outbox` | `payload_json` dapat memuat path atau media asset id | Ya, sebagai pencocokan konservatif |
| `PatrolEvents` | `photo_path`, `selfie_path` | Ya |
| `Incidents` | Tidak menyimpan path file langsung | Tidak relevan |
| `PatrolSessions`, `DutySessions`, `Schedules`, `Assignments` | Tidak menyimpan path file langsung | Tidak relevan |

### Temuan

**H-02, High: hitungan referensi lama tidak lengkap.**

Sebelum perbaikan, `mediaReferenceCount()` hanya menghitung baris `outbox_uploads`. File yang juga dirujuk oleh `PatrolEvents.photo_path`, aset media lain dengan path sama, atau payload outbox tidak terlindungi.

Perbaikan di `media_assets_dao.dart`:

- Mengumpulkan semua `MediaAssets` dengan `file_path` yang sama.
- Menghitung aset lain selain aset yang sedang dievaluasi.
- Menghitung `PatrolEvents.photo_path` dan `selfie_path`.
- Menghitung `OutboxUploads` untuk seluruh media id dengan path tersebut.
- Menghitung payload outbox yang memuat path atau media id terkait.
- Membungkus pemeriksaan dan penghapusan file dalam transaksi database.

**Residual Medium:** pencocokan `payload_json` bersifat heuristik. Bila kelak ada tabel baru yang menyimpan path file, tabel itu wajib ditambahkan ke hitungan sebelum fitur retensi diaktifkan.

**Fallback aman:** fitur arsip dan hapus permanen outbox tetap tidak diaktifkan. Q-13 dan A-07 tetap pending.

### Skenario reproduksi dan hasil

1. Buat media `media-1` dan dua item outbox yang menunjuk media tersebut.
2. Panggil `deleteMediaFileIfUnreferenced('media-1')`.
3. Hapus satu referensi.
4. Tambahkan `PatrolEvents.photo_path` yang menunjuk file yang sama.
5. Hapus referensi terakhir.

Hasil:

- Langkah 2 dan 3 mengembalikan `false`; file tetap ada.
- Langkah 4 tetap `false`; file tetap ada.
- Setelah semua referensi dihapus, hasil `true` dan file hilang.

Regression test: `apps/mobile/test/features/sync/presentation/outbox_media_integrity_test.dart`.

## 3. Isolasi Progres Putaran

### Temuan

**H-01, High: progres lintas duty bercampur.**

`MainShell` sebelumnya berlangganan seluruh sesi patroli milik guard dan mengunci progres hanya dengan `assignmentId|routeId`. Rute yang sama pada duty berbeda mewarisi putaran selesai dari duty lama.

Perbaikan:

- `PatrolSessionsDao.watchPatrolSessionsForDuty(dutySessionId)` ditambahkan.
- `MainShell` mengambil duty aktif dari `DutyBloc` dan berlangganan hanya sesi milik duty tersebut.
- Stream memo di-reset ketika `dutySessionId` berubah.
- Bila tidak ada duty aktif, stream mengembalikan progres kosong.
- Dialog check-out memakai `effectiveRoutes`, bukan hanya `routes`.

### Skenario reproduksi dan hasil

1. Duty A menyelesaikan satu putaran rute R.
2. Duty A check-out.
3. Duty B memakai rute R.

Hasil setelah perbaikan: Duty B dimulai dengan `completedRounds = 0`. Test regresi: `apps/mobile/test/core/database/patrol_progress_isolation_test.dart`.

**Catatan:** ini tidak menambahkan `execution_status` server ke SQLite. Migrasi v9 tetap pekerjaan terpisah.

## 4. Rekonsiliasi Duty `pendingServer`

### Siklus yang diperiksa

| Skenario | Hasil |
| --- | --- |
| Duty start berhasil, respons diterima | `markServerConfirmed` mengubah baris lokal menjadi `active`, `patrol.start` baru diizinkan |
| Gagal sebelum mencapai server | Outbox tetap pending/retry; tidak ada duty aktif |
| Server berhasil, respons hilang | Retry memakai assignment yang sama; server mengembalikan sesi yang sudah ada; mapping duty disimpan saat respons retry diterima |
| Retry setelah reconnect | Outbox pending diproses ulang; patrol tetap diblokir sampai `duty_id_map` berisi duty lokal |
| Penolakan terminal | `markRejected` menandai duty lokal `rejected`; outbox menjadi rejected dengan alasan |
| Aplikasi ditutup saat `pendingServer` | Baris tetap `pendingServer`; outbox tetap ada; patrol diblokir sampai sync berikutnya |

### Temuan

**C-01, Critical: sesi lokal dibuat aktif sebelum server menerima.**

Sebelum perbaikan, `DutyRepositoryImpl.checkIn()` menulis `status: active` lalu mengantrekan `duty.started`.

Perbaikan:

- `duty_repository_impl.dart` menulis `pendingServer`.
- `sync_repository_impl.dart` memanggil `markServerConfirmed()` hanya setelah `startDutySession` berhasil.
- Penolakan non-retryable memanggil `markRejected()`.
- `patrol_repository_impl.dart` memblokir patroli bila callback duty-server-confirmed false.
- `app.dart` mengaitkan callback ke `duty_id_map`.

**Residual Medium:** state `pendingServer` tidak punya tampilan eksplisit di Tasks. Kartu hanya menunggu duty `active`; pengguna dapat melihat seolah belum ada aksi padahal sudah ada sesi lokal menunggu server.

**H-06, High: konfirmasi duty memakai substring JSON.**

`app.dart` memeriksa `raw.contains(dutySessionId)` pada `duty_id_map`. Ini dapat false-positive dan mapping lama tidak dipangkas. Belum diperbaiki karena membutuhkan kolom server duty id yang persisten atau pembersihan mapping.

**Catatan idempotency:** server tidak diasumsikan menerima idempotency key baru. Retry memakai perilaku sesi yang sudah ada: satu assignment menghasilkan satu sesi duty.

## 5. Konektivitas dan Refresh Sinkronisasi

### Temuan

**H-03, High: tombol mulai tugas tidak dinonaktifkan saat offline.**

Repository menolak start offline, tetapi `TasksTab` tidak menerima state konektivitas. Tombol tetap aktif berdasarkan jendela waktu dan presence. Alasan yang ditampilkan juga statis, bukan spesifik per kondisi.

Keputusan: tidak diperbaiki dalam pass ini karena `TasksTab` belum memiliki seam konektivitas yang teruji dan Q-02 masih pending. Repository tetap menjadi pengaman utama.

**H-04, High: Pusat Sinkronisasi tidak refresh otomatis.**

`SyncCenterScreen` membuat future daftar rejected sekali di `initState`. Tombol `Sinkron sekarang` tidak memuat ulang daftar. Aksi per item dan referensi entitas juga belum ditampilkan.

Keputusan: tidak diperbaiki karena bentuk aksi dan retensi menunggu Q-06/Q-13. Refresh sederhana dapat ditambahkan sebagai pekerjaan berikutnya tanpa mengubah kontrak.

**H-05, High: header masih mencampur presence dan duty.**

`IdentityHeader` menerima `dutyLabel` `On`/`Off` dari presence dan memakai `dutyLabel == 'On'`. Indikator duty/patroli terstruktur belum ada.

Keputusan: tidak diperbaiki karena perubahan ini menyentuh banyak test shell dan belum menjadi syarat empat temuan inti.

**C-02, Critical: status rejected tidak boleh tertimpa.**

Perbaikan:

- `SyncState.rejectedCount` ditambahkan.
- `effectiveDataState` memprioritaskan `needsReview` ketika ada item rejected.
- `SyncBloc._seedCounts()` membaca jumlah pending dan rejected dari database saat start.
- Event perubahan koneksi hanya mengubah dimensi koneksi.
- `MainShell` membaca `effectiveDataState` sebelum status legacy.

**Residual Low:** test Pusat Sinkronisasi masih menyuntikkan loader kosong; belum ada test restart dengan baris rejected nyata.

## 6. Perubahan Kode

| File | Perubahan |
| --- | --- |
| `apps/mobile/lib/core/database/dao/duty_sessions_dao.dart` | `markServerConfirmed`, `markRejected` |
| `apps/mobile/lib/core/database/dao/patrol_sessions_dao.dart` | Stream sesi per duty |
| `apps/mobile/lib/core/database/dao/media_assets_dao.dart` | Hitungan referensi lintas entitas dan transaksi hapus file |
| `apps/mobile/lib/features/duty/data/repositories/duty_repository_impl.dart` | State awal `pendingServer` |
| `apps/mobile/lib/features/patrol/data/repositories/patrol_repository_impl.dart` | Gate duty server-confirmed |
| `apps/mobile/lib/features/sync/data/repositories/sync_repository_impl.dart` | Promosi/rejection duty, jumlah rejected |
| `apps/mobile/lib/features/sync/presentation/bloc/sync_state.dart` | Dua dimensi dan `rejectedCount` |
| `apps/mobile/lib/features/sync/presentation/bloc/sync_bloc.dart` | Seed count dari database |
| `apps/mobile/lib/features/shell/presentation/screens/main_shell.dart` | Progres per duty dan prioritas `needsReview` |
| `apps/mobile/lib/features/tasks/presentation/screens/tasks_tab.dart` | Konsekuensi check-out memakai `effectiveRoutes` |
| `apps/mobile/lib/features/incident/presentation/screens/incident_report_screen.dart` | GPS best-effort dengan test seam |

## 7. Test Tambahan

| Test | Hasil |
| --- | --- |
| `outbox_media_integrity_test.dart`: media bertahan sampai referensi outbox terakhir | Lulus |
| `outbox_media_integrity_test.dart`: `PatrolEvents.photo_path` juga menahan file | Lulus |
| `outbox_media_integrity_test.dart`: rejected menambah `attempts` | Lulus |
| `patrol_progress_isolation_test.dart`: Duty B tidak mewarisi Duty A | Lulus |
| Suite penuh `flutter test` | 530 lulus |
| `flutter analyze` | Bersih |

## 8. Temuan Terbuka dan Alasan Penundaan

| ID | Temuan | Alasan |
| --- | --- | --- |
| H-03 | Tombol offline belum dinonaktifkan | Butuh seam konektivitas di Tasks; Q-02 pending |
| H-04 | Pusat Sinkronisasi belum refresh atau menyediakan aksi item | Q-06/Q-13 pending untuk aksi dan retensi |
| H-05 | Header mencampur presence dan duty | Perubahan lintas test shell; bukan blocker data-loss |
| H-06 | Konfirmasi duty memakai substring mapping | Butuh penyimpanan server duty id atau pembersihan mapping |
| M-01 | `execution_status` server belum di SQLite | Migrasi v9 sengaja di luar scope |
| M-02 | `pendingServer` belum terlihat di UI | Perlu state visual dan test widget terpisah |
| M-03 | Test restart rejected belum ada | Butuh harness integrasi database dan bloc |
| H-02 residual | Pencocokan payload media heuristik | Tabel referensi baru harus didaftarkan sebelum retensi |
| C-01 residual | Reachability tidak dijamin `Connectivity` | Butuh probe server atau hasil push nyata |
| L-01 | Increment outbox dan run number tidak atomik | Diperlukan SQL increment atau transaksi |
| L-02 | Residual mapping legacy di `_openLegacy` | Tidak ada entry pengguna saat ini; pembersihan terpisah |

## 9. Rekomendasi Akhir

**Not ready to merge.**

Alasan: dua Critical utama sudah diperbaiki dan dua High data-integrity sudah ditutup dengan test regresi, tetapi masih ada High terbuka pada UX konektivitas, refresh Pusat Sinkronisasi, pemisahan header, dan keandalan mapping duty. Branch juga masih membawa temuan review Flutter sebelumnya yang belum semuanya ditutup. Perbaikan berikutnya dapat dilakukan tanpa mengubah keputusan Q-02, Q-06, Q-12, atau Q-13.
