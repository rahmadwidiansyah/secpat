# Laporan Status Proyek SecPat

**Tanggal:** 12 Desember 2026
**Branch:** `main` (satu commit: `48e3324 first commit`; 633 perubahan belum di-commit)
**Disusun dari:** source code, test suite, dokumen rencana/spesifikasi, dan stack Docker yang berjalan.

## 1. Ringkasan

SecPat (Security Patrol) adalah sistem manajemen patroli keamanan untuk satpam dan supervisor. Produk terdiri dari tiga aplikasi di satu monorepo:

| Aplikasi | Peran | Teknologi |
| --- | --- | --- |
| `apps/mobile` | Aplikasi satpam di Android, offline-first | Flutter / Dart |
| `apps/server` | API, worker antrean, dan sumber kebenaran data | Laravel / PHP / PostgreSQL |
| `apps/dashboard` | Dashboard supervisor di browser | Vue 3 / TypeScript / Vite |

Semua fitur inti sudah berjalan dan teruji otomatis: **708 test lulus** (179 server, 111 dashboard, 418 mobile). Stack produksi-lokal (Docker) berjalan sehat dan dapat diakses publik lewat tunnel.

Status keseluruhan: **fungsional, dalam tahap hardening dan penyelesaian desain UI**, belum siap disebut "go-live final" karena pekerjaan belum di-commit dan beberapa halaman dashboard masih dalam redesign.

## 2. Apa yang dibangun

- Login satpam dan supervisor, manajemen sesi, perangkat terdaftar.
- Jadwal shift, penugasan, check-in/check-out duty.
- Patroli dengan QR checkpoint, urutan rute, event scan, bukti foto, selfie acak, verifikasi wajah.
- Insiden: laporan dari satpam, broadcast darurat ke satpam on-duty, acknowledgement, tindak lanjut supervisor, dokumen PDF.
- Sinkronisasi offline-first memakai outbox, cursor per perangkat, idempotency, dan media upload.
- Dashboard supervisor: master data (satpam, perangkat, gedung, zona, checkpoint, QR, rute, shift, jadwal, penugasan), monitoring duty/patroli, insiden, laporan, audit log.
- Peta kompleks baru (14 bangunan TVRI berlabel, bisa diputar/di-zoom) plus rename nama bangunan dari halaman Pengaturan.
- Kebijakan pembatasan perangkat bisa diatur admin: `ketat`, `ganti perangkat`, atau `multi-perangkat`.

## 3. Tech stack

### Backend (`apps/server`)
- PHP `^8.3`, Laravel Framework `^13.17`, Laravel Sanctum `^4`
- PostgreSQL 16, queue worker Laravel
- Dompdf untuk dokumen PDF
- PHPUnit feature test (29 file test)

### Dashboard (`apps/dashboard`)
- Vue 3, TypeScript 5.9, Vite 7, Pinia, Vue Router, Axios
- Vitest 5 + `@vue/test-utils`, Playwright untuk smoke browser
- Lucide icons
- 25 halaman Vue, 10 modul API

### Mobile (`apps/mobile`)
- Flutter, Dart SDK `>=3.13`
- Drift + SQLCipher (database lokal terenkripsi), `sqflite_sqlcipher`
- `flutter_bloc`, `equatable`
- `geolocator`, `mobile_scanner`, `camera`, `permission_handler`
- `workmanager`, `shared_preferences`, `flutter_secure_storage`
- 192 file Dart di `lib`, 87 file test

### Infrastruktur
- Docker Compose produksi-lokal: `postgres`, `minio`, `api`, `worker`, `web` (Nginx), `dashboard`, `uptime-kuma`
- Cloudflare Tunnel untuk akses publik
- Skrip backup/restore PostgreSQL dan MinIO di `infra/backup`
- Monitoring probe dan reverse proxy Nginx di `infra`

## 4. Status per area

### 4.1 Backend / API
**Status: stabil dan teruji.**

- 47 tabel di database (termasuk tabel framework Laravel), 84 definisi route API.
- 179 test lulus, 885 assertion.
- Fitur terbaru yang sudah terpasang: setting kebijakan perangkat (default `replace`, index unik lama dihapus) dan endpoint rename bangunan (`building_name_overrides`).
- Sudah dideploy ke stack lokal yang berjalan.

### 4.2 Dashboard
**Status: berfungsi, redesign bertahap.**

- 25 halaman, 111 test lulus, build `vue-tsc` + Vite bersih.
- Halaman Peta baru sudah live; drag mouse memutar peta, shift-drag menggeser, scroll zoom.
- Rename bangunan di Pengaturan sudah diuji end-to-end dan tersimpan di server.
- Desain baru dari prototipe desktop (`secpat-dekstop-2.html`, 17 view) baru diterapkan sebagian: shell dan Overview serta 16 view admin lain belum dirombak menyeluruh.

### 4.3 Mobile
**Status: fitur utama selesai, validasi perangkat terbatas.**

- 418 test lulus.
- Redesign map-first selesai: peta kompleks, tab Peta Patroli / Daftar Tugas, drawer, dock geser, detail insiden read-only, rekap, target, notifikasi, pengaturan.
- APK debug berhasil dibuild dan terpasang di perangkat `RR8R9041F7T`.
- Login dan shell sudah dicoba di perangkat; smoke test lengkap semua alur (scan QR, selfie, kirim insiden) belum didokumentasikan sebagai lulus.

### 4.4 Infrastruktur & deployment
**Status: berjalan sehat.**

- Container `security-patrol-{api,worker,web,dashboard}` aktif, database dan tunnel aktif.
- `http://127.0.0.1:8000/up` → 200, dashboard `:5175` → 200.
- Publik `https://secpat.widify.cyou/` → 200; API publik → 401 tanpa login (rute hidup).
- Rollback image tersedia (`pre-device-policy`, `pre-map-redesign`, `pre-drag-fix`).

## 5. Data & test

| Area | Jumlah |
| --- | --- |
| Tabel database | 47 |
| Route API | 84 |
| Halaman dashboard | 25 |
| File Dart mobile | 192 |
| Test server | 179 lulus |
| Test dashboard | 111 lulus |
| Test mobile | 418 lulus |
| Total test | 708 lulus |

## 6. Roadmap dan plan

Roadmap produk di `docs/prd/PROJECT_PLAN.md` mencakup Phase 0 sampai Phase 5 (validasi teknis, fondasi backend, aplikasi patroli Flutter, insiden & reporting, verifikasi biometrik, pilot & hardening). Pekerjaan terbaru berada di area **hardening dan penyelesaian UI**, bukan fase fitur baru.

20 plan dan 10 spesifikasi implementasi tersimpan di `docs/superpowers/plans` dan `docs/superpowers/specs`. Yang paling relevan saat ini:

- `2026-12-12-mobile-map-first-redesign.md` - selesai dieksekusi.
- `2026-12-12-device-binding-policy-setting.md` - selesai dan dideploy.
- `2026-12-10-dashboard-functional-redesign.md` - berjalan sebagian; halaman Peta dan Pengaturan sudah masuk, view lain belum.
- `2026-12-11-sync-latency-quick-wins.md` - selesai untuk item cepat; dua temuan ditunda (lease outbox lintas isolate, flag `MasterSyncRequested`).

## 7. Risiko dan celah

| Risiko | Dampak | Catatan |
| --- | --- | --- |
| 633 file belum di-commit di satu commit awal | Sulit di-bisect, rollback, dan review | Instruksi pemilik: jangan commit sampai diminta |
| Redesign dashboard baru sebagian | Pengalaman UI belum konsisten dengan desain baru | 16 view admin masih desain lama |
| Smoke test perangkat tidak lengkap | Klaim perilaku Android belum terbukti penuh | Login + shell terbukti; alur patroli/insiden belum dicatat lulus |
| Nomor putaran lokal selalu `run_number = 1` | UI tidak menampilkan "putaran ke-N" | Server menetapkan nomor, tidak ditarik balik ke perangkat |
| Tindak lanjut insiden hanya untuk supervisor | Satpam tidak bisa menutup insiden dari HP | Memang batasan server, ditampilkan read-only |
| Tidak ada CI pipeline yang terlihat | Regresi bergantung pada test manual | Semua suite saat ini hijau |
| ADR masih kosong | Keputusan arsitektur tidak terekam formal | Dokumen plan/spec tetap ada |

## 8. Rekomendasi berikutnya

1. Selesaikan redesign dashboard: shell, Overview, lalu view admin satu per satu mengikuti prototipe.
2. Lengkapi smoke test perangkat dan catat hasilnya (QR, selfie, insiden, sinkronisasi offline).
3. Buat CI yang menjalankan tiga suite test dan `flutter analyze` / `vue-tsc`.
4. Minta izin pemilik untuk memecah 633 perubahan menjadi commit yang bisa di-review.
5. Isi ADR untuk keputusan besar (offline-first, SQLCipher, Sanctum, kebijakan perangkat).
