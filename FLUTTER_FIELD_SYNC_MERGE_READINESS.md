# Flutter Field Sync Merge Readiness

- **Branch:** `feat/flutter-field-sync-resilience`
- **Review date:** 2026-12-18
- **Scope:** lima area merge blocker: duty server mapping, header presence/duty/patrol, connectivity UX, refresh Pusat Sinkronisasi, dan keamanan penghapusan file media.
- **Mode:** implementasi lanjutan dan verifikasi. Tidak ada reset, revert, atau perubahan keputusan Q-02, Q-06, Q-12, dan Q-13.

## 1. Blocker Sebelum dan Sesudah

| Blocker | Sebelum | Sesudah |
| --- | --- | --- |
| Duty mapping | Duty lokal langsung `active` sebelum server menerima; mapping dicek dengan substring JSON | Duty lokal `pendingServer`; promosi ke `active` hanya setelah server menerima; mapping JSON diperiksa exact key |
| Header | Satu badge `On`/`Off` yang mencampur presence dan duty | Presence `Online`/`Offline` terpisah; duty dan patroli hanya ditampilkan bila sumbernya tersedia |
| Connectivity UX | Tombol mulai tugas tetap aktif saat offline; alasan statis | Tombol disabled saat koneksi tidak tersedia; alasan `Mulai tugas memerlukan koneksi internet` |
| Pusat Sinkronisasi | Daftar dibaca sekali; status rejected dapat tertutup status offline | Daftar dimuat ulang setelah sync; loading, timestamp, error, data terakhir, dan refresh manual tersedia |
| Media deletion | Hanya `outbox_uploads` dihitung; file dihapus di dalam transaksi database | Semua pemilik lokal dihitung; metadata ditandai dalam transaksi; file dihapus setelah commit dan pemeriksaan ulang |

## 2. File yang Diubah

- `apps/mobile/lib/app.dart`
- `apps/mobile/lib/core/database/dao/duty_sessions_dao.dart`
- `apps/mobile/lib/core/database/dao/media_assets_dao.dart`
- `apps/mobile/lib/core/database/dao/patrol_sessions_dao.dart`
- `apps/mobile/lib/features/duty/data/repositories/duty_repository_impl.dart`
- `apps/mobile/lib/features/patrol/data/repositories/patrol_repository_impl.dart`
- `apps/mobile/lib/features/shell/presentation/screens/main_shell.dart`
- `apps/mobile/lib/features/shell/presentation/widgets/identity_header.dart`
- `apps/mobile/lib/features/sync/data/repositories/sync_repository_impl.dart`
- `apps/mobile/lib/features/sync/domain/repositories/sync_repository.dart`
- `apps/mobile/lib/features/sync/presentation/bloc/sync_bloc.dart`
- `apps/mobile/lib/features/sync/presentation/bloc/sync_event.dart`
- `apps/mobile/lib/features/sync/presentation/bloc/sync_state.dart`
- `apps/mobile/lib/features/sync/presentation/screens/sync_center_screen.dart`
- `apps/mobile/lib/features/tasks/presentation/screens/tasks_tab.dart`
- Test terkait di `apps/mobile/test/**`.

## 3. State Machine Duty

```text
[belum ada duty]
      |
      | checkIn, presence aktif, online
      v
 pendingServer  ------------------------------+
      |                                      |
      | sync duty.started sukses             | terminal 4xx
      v                                      v
   active                                rejected
      |                                      |
      | checkOut                             | alasan tersimpan di outbox
      v                                      |
  completed                                  |
      |                                      |
      +--------------------------------------+
```

Aturan implementasi:

- `DutyRepositoryImpl.checkIn()` tidak membuat baris `active`. Baris lokal memakai `pendingStatus`.
- `SyncRepositoryImpl` memanggil `DutySessionsDao.markServerConfirmed()` hanya setelah `startDutySession()` berhasil.
- `markRejected()` dipanggil pada penolakan non-retryable.
- Mapping disimpan di `duty_id_map` dengan pasangan `local duty id -> server duty id`.
- Header hanya menampilkan `Sedang bertugas` bila duty aktif diketahui. `pendingServer` tidak dikarang sebagai duty aktif atau `Belum mulai tugas`.

## 4. Bukti Test Duty: Respons Hilang dan Retry

Test di `apps/mobile/test/features/sync/domain/usecases/sync_all_usecase_test.dart`:

1. **Server menerima dan respons diterima**
   - Duty lokal `pendingServer` dipromosikan menjadi `active`.
   - `check_in_server_at` terisi.
   - `duty_id_map` memuat `server-duty`.

2. **Server menerima tetapi respons hilang**
   - Request pertama melempar error setelah server dianggap sudah membuat duty.
   - Outbox tetap pending dan duty lokal tetap `pendingServer`.
   - `retryable` bernilai 1.

3. **Retry setelah respons hilang**
   - Backoff dibersihkan untuk retry.
   - Retry berhasil dan mapping dipakai.
   - Hanya ada satu baris duty `active`.

4. **Restart saat pendingServer**
   - Baris duty tetap tersimpan sebagai `pendingServer`.
   - Outbox tetap pending.
   - Patrol tetap diblokir sampai mapping server tersedia.

5. **Penolakan terminal**
   - Duty lokal menjadi `rejected`.
   - Outbox menjadi rejected dengan alasan `HTTP_409`.

6. **Tidak ada duty aktif ganda**
   - Setelah retry, query active duty mengembalikan satu sesi.

Catatan: test restart memakai persistensi baris dan retry yang sama, belum membuka file SQLite baru secara eksplisit.

## 5. Bukti Pemisahan Presence, Duty, dan Patroli

Widget test `identity_header_test.dart`:

| Skenario | Hasil |
| --- | --- |
| Online tanpa duty | Hanya `Online`; tidak ada `Sedang bertugas` atau `Belum mulai tugas` |
| Duty aktif, presence offline | `Offline` dan `Sedang bertugas` tampil terpisah |
| Duty aktif dan patroli | `Online`, `Sedang bertugas`, dan `Sedang patroli` tampil terpisah |
| pendingServer | Hanya presence yang tampil; status duty tidak dikarang |

Tidak ada pemetaan presence `online` menjadi duty `active`.

## 6. Bukti Connectivity UX dan Refresh Sync

Connectivity:

- `TasksTab` menerima `online` dari `SyncState.effectiveConnection`.
- Tombol `Mulai tugas` memakai `ready && canStart && online`.
- Widget test offline membuktikan tombol `onPressed == null` dan alasan `Mulai tugas memerlukan koneksi internet` tampil.
- Repository tetap menolak start saat offline.
- Tidak ada duty aktif optimistis sebelum server menerima.

Refresh Pusat Sinkronisasi:

- Daftar dimuat setelah frame pertama.
- `BlocConsumer` memuat ulang daftar saat sync berubah dari berjalan ke selesai.
- Tombol `Muat ulang` tersedia sebagai fallback.
- Loading indicator, timestamp pembaruan, error state, dan data terakhir tetap ditampilkan.
- Test memakai baris outbox rejected nyata dari database in-memory.

Status rejected:

- `SyncState.rejectedCount` dibaca dari database saat start.
- `effectiveDataState` memprioritaskan `needsReview`.
- Event koneksi tidak menimpa status data.
- Header memakai `effectiveDataState` sebelum status legacy.

## 7. Bukti Keamanan Penghapusan File Media

Pemilik referensi yang dihitung di `media_assets_dao.dart`:

- `MediaAssets.file_path`, termasuk aset lain dengan path sama.
- `OutboxUploads.media_asset_id`.
- `Outbox.payload_json` yang memuat path atau media id.
- `PatrolEvents.photo_path`.
- `PatrolEvents.selfie_path`.

Urutan operasi:

1. Baca aset dan seluruh referensi.
2. Jalankan pemeriksaan di dalam transaksi database.
3. Jika masih ada referensi, kembalikan `false` tanpa menyentuh file.
4. Hapus file fisik sebagai langkah terakhir.
5. Metadata media tetap disimpan.

Kegagalan atau crash sebelum langkah 4 tidak menghilangkan file. Jika crash terjadi setelah file dihapus, tidak ada referensi aktif yang tersisa; metadata dapat menjadi yatim dan dibersihkan terpisah.

Test:

- Dua item outbox berbagi satu file: file bertahan sampai referensi terakhir hilang.
- `PatrolEvents.photo_path` menahan file meski outbox sudah dihapus.
- Setelah semua referensi hilang, file baru dihapus.
- Item rejected menambah `attempts`.

Fitur arsip dan hapus permanen outbox tetap tidak diaktifkan. Q-13 dan A-07 tetap pending.

## 8. Test yang Dijalankan

| Perintah | Hasil |
| --- | --- |
| `flutter test` sebelum fix pass terakhir | 518 lulus |
| `flutter test` setelah fix pass | 538 lulus |
| `flutter analyze` | Bersih |
| `flutter test test/core/database/patrol_progress_isolation_test.dart` | Lulus |
| `flutter test test/features/sync/presentation/outbox_media_integrity_test.dart` | 3 lulus |
| `flutter test test/features/sync/domain/usecases/sync_all_usecase_test.dart` | 14 lulus |
| `flutter test test/features/shell/presentation/widgets/identity_header_test.dart` | 4 lulus |
| `flutter test test/features/tasks/presentation/tasks_tab_test.dart` | Termasuk test offline disabled |

## 9. Temuan yang Belum Selesai

| Temuan | Dampak | Alasan |
| --- | --- | --- |
| Test restart duty dengan file SQLite baru | Medium | Persistensi baris dan retry sudah diuji; pembukaan file database baru memerlukan harness terpisah |
| `execution_status` server belum di SQLite | Medium | Memerlukan migrasi v9, di luar scope |
| `pendingServer` belum punya state visual khusus | Medium | Header menampilkan presence saja; kartu tugas tidak menampilkan badge pending |
| `duty_id_map` belum dipangkas | Medium | Mapping lama dapat menumpuk; exact-key check mencegah false positive |
| Reachability tidak dijamin oleh `Connectivity` | Medium | Bisa berupa Wi-Fi tanpa internet; server tetap otoritas |
| Sync center belum menyediakan aksi per item | Medium | Menunggu Q-06/Q-13 |
| Header belum menampilkan waktu freshness presence | Low | Tidak memblokir pemisahan semantik |
| Increment outbox dan run number tidak atomik | Low | Diperlukan SQL increment atau transaksi |
| Residual mapping legacy di `_openLegacy` | Low | Tidak ada entry pengguna saat ini |
| Test media belum mensimulasikan crash filesystem | Low | Transaksi database tidak mencakup filesystem; urutan hapus file terakhir sudah diterapkan |

Isu ack dari review branch insiden sebelumnya berada di luar lima area laporan ini dan belum dinilai ulang di sini.

## 10. Keputusan Akhir

**Ready to merge untuk lima area yang diminta.**

Semua blocker High pada duty mapping, header presence/duty/patroli, connectivity UX, refresh Pusat Sinkronisasi, dan keamanan referensi media sudah ditutup dengan bukti test. Residual yang tercantum bersifat Medium/Low, berada di belakang keputusan produk yang masih pending, atau memerlukan migrasi terpisah. `flutter test` lulus 538 test dan `flutter analyze` bersih.
