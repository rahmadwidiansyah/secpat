# Desain Auto-Migration Saat Startup Container

**Tanggal:** 2026-12-26
**Status:** Menunggu persetujuan

## Tujuan & Latar Belakang

Saat ini migrasi database Laravel (`php artisan migrate --force`) masih bergantung pada eksekusi manual atau flag `SECPAT_RUN_MIGRATIONS=1` (yang default-nya `0` di `.env.mono.example`) di container mono, dan belum dijalankan sama sekali di container `server`. Operator sering lupa menjalankan migrasi saat deploy pertama kali atau setelah update image, sehingga aplikasi berjalan dengan skema database yang tertinggal.

**Tujuan:**
- Menjalankan migrasi secara otomatis dan idempoten saat container aplikasi/worker mulai berjalan hanya ketika memang ada migrasi yang tertunda (*pending*).
- Tetap menyediakan mekanisme opt-out (`SECPAT_RUN_MIGRATIONS=0`) bila operator perlu menonaktifkan auto-migration sementara.
- Aman jika beberapa container (`api`, `worker`, `scheduler`) start bersamaan, serta aman pada database kosong maupun database yang sudah ter-migrasi.

**Non-goal:**
- Tidak menjalankan seeder demo (`TvriOperationalDemoSeeder` / `TvriSiteSeeder`) secara otomatis; seeding tetap eksplisit agar tidak menimpa/mengisi data produksi tanpa sengaja.
- Tidak menjalankan migrasi saat perintah utilitas satu kali (mis. `php artisan key:generate --show` atau `security:doctor`).

## Pendekatan yang Dipertimbangkan

1. **Auto-migrate di entrypoint container dengan cek pending & PostgreSQL advisory lock (Dipilih):**
   - Menambahkan command Artisan khusus (`php artisan db:auto-migrate`) yang menunggu koneksi DB siap, mengambil PostgreSQL session advisory lock, memeriksa apakah tabel `migrations` belum ada atau ada file migrasi yang belum dijalankan, dan hanya memanggil `migrate --force` bila diperlukan.
   - Dipanggil dari `infra/deployment/mono/docker-entrypoint.sh` dan `infra/deployment/server/docker-entrypoint.sh` secara default (`SECPAT_RUN_MIGRATIONS=1`).
   - *Tradeoff:* Tidak perlu menambah container/service baru di Docker Compose, berfungsi baik di `docker compose` maupun `docker run` langsung, serta dapat diuji langsung lewat PHPUnit.
2. **Service `migrate` terpisah di Docker Compose:**
   - Menambahkan service one-shot `migrate` dengan `depends_on: condition: service_completed_successfully`.
   - *Tradeoff:* Tidak berjalan otomatis jika user memakai image mono dengan `docker run` di luar Compose dan menambah kompleksitas orkestrasi.

## Desain Singkat

1. **Command Artisan `db:auto-migrate` (`apps/server/app/Console/Commands/AutoMigrateCommand.php`):**
   - **Retry koneksi DB:** Menguji koneksi default (`DB::connection()->getPdo()`) dengan jeda singkat (mis. maks 15 percobaan × 2 detik, dapat dikonfigurasi via opsi/argumen untuk test) agar tahan terhadap jeda startup database.
   - **Advisory lock:** Jika driver adalah `pgsql`, jalankan `SELECT pg_advisory_lock(...)` sebelum memeriksa status migrasi dan selalu lepas dengan `pg_advisory_unlock(...)` di blok `finally`. (Non-blocking untuk `sqlite` di pengujian unit.)
   - **Deteksi kebutuhan migrasi:** Menggunakan Laravel `Migrator`:
     - Jika tabel repository migrasi belum ada (`! $migrator->repositoryExists()`), atau terdapat file migrasi di `database/migrations` yang belum tercatat di `getRan()`, jalankan `Artisan::call('migrate', ['--force' => true], $this->output)` dan kembalikan exit code-nya.
     - Jika semua migrasi sudah berjalan, tulis pesan singkat (`No pending migrations.`) dan keluar `0` tanpa modifikasi apa pun.
   - **Fail-fast:** Jika koneksi DB gagal setelah batas retry atau migrasi error, command keluar non-zero sehingga container berhenti sebelum melayani trafik dengan skema tidak cocok.

2. **Entrypoint Container:**
   - `infra/deployment/mono/docker-entrypoint.sh`: Saat `$1 = "supervisord"` dan `${SECPAT_RUN_MIGRATIONS:-1} = "1"`, jalankan `su-exec www-data php /var/www/html/artisan db:auto-migrate`.
   - `infra/deployment/server/docker-entrypoint.sh`: Saat proses runtime (`php-fpm`, `queue:work`, atau `schedule:work`) dan `${SECPAT_RUN_MIGRATIONS:-1} = "1"`, jalankan `php /var/www/html/artisan db:auto-migrate` (setelah cache config/route/view). Perintah one-off seperti `key:generate` tetap dilewati.

3. **Konfigurasi & Dokumentasi:**
   - `infra/docker/.env.mono.example`: Ubah default `SECPAT_RUN_MIGRATIONS=1` dengan komentar penjelas bahwa auto-migration aktif otomatis saat diperlukan dan bisa dimatikan dengan `0`.
   - `infra/docker/compose.mono.yaml`, `infra/docker/compose.production.yaml`, `infra/deployment/README.md`: Perbarui catatan penggunaan agar mencerminkan migrasi otomatis saat container start (tanpa langkah manual `php artisan migrate --force`).

4. **Pengujian:**
   - Feature test PHPUnit untuk `db:auto-migrate` yang memverifikasi: (a) database kosong menjalankan migrasi, (b) database yang sudah up-to-date melewati `migrate` (tidak menjalankan ulang), dan (c) kegagalan koneksi/migrasi mengembalikan exit code gagal.
   - Uji syntax shell (`sh -n` / `bash -n`) pada kedua `docker-entrypoint.sh`.
