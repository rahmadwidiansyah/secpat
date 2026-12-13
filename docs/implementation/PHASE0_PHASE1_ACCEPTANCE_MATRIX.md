# Phase 0–1 — Acceptance & Test Readiness Matrix

Tanggal pemeriksaan: 2026-12-09  
Jenis audit: verifikasi lokal berbasis test otomatis, smoke API end-to-end, dan browser E2E pada database terisolasi.  
Tidak ada data/credential production yang dipakai. Phase 0 tidak diuji ulang dalam pemeriksaan ini.

## Ringkasan keputusan

- **Phase 0: BELUM TUNTAS / BELUM DIUJI ULANG.** Status tidak berubah dari audit sebelumnya. Parameter kamera/GPS/SQLCipher hanya punya catatan PoC lama pada Samsung SM-G780G; QR belum terukur; GPS perlu uji ulang indoor; LiteRT dan WorkManager perangkat nyata belum dibuktikan.
- **Phase 1: GAP 1–7 TERIMPLEMENTASI; E2E API 71/71 DAN BROWSER 29/29 LULUS.** Server 138 test/703 assertions, dashboard 47 unit test/17 file, dan build lulus pada database terisolasi. Sebagian kriteria acceptance tetap PARTIAL karena interaksi form tertentu (guard create/edit, checkpoint checklist, route builder) belum diklik di browser; lihat daftar gap tersisa.
- Tiga bug nyata ditemukan dan diperbaiki selama verifikasi: kontrak field login SPA, logout sesi SPA yang error 500, dan `AppShell` yang merender `<slot />` sehingga **seluruh halaman terautentikasi kosong**.

## Status bukti

| Area | Ran / sumber | Hasil | Status |
|---|---|---|---|
| Server tests | `php artisan test` di `apps/server` | 138 lulus, 703 assertions | Ran; database test `security_patrol_test` |
| Dashboard unit tests | `npm test` di `apps/dashboard` | 47 lulus, 17 file | Ran; termasuk kontrak overview, laporan, QR, patroli, perangkat, satpam |
| Dashboard build/typecheck | `npm run build` | `vue-tsc --noEmit` + Vite build lulus | Ran |
| API smoke end-to-end | `apps/dashboard/tests/e2e/phase1-api-smoke.sh` ke `http://127.0.0.1:8001` | **71/71 lulus** | Ran pada DB terisolasi `security_patrol_e2e` |
| Browser E2E | `apps/dashboard/tests/e2e/phase1-browser.mjs` ke `http://127.0.0.1:5174` | **29/29 lulus** | Ran; termasuk overview polling, detail insiden/patroli, unduh QR PNG/PDF dan CSV; artefak di `/tmp/opencode/secpat-phase1-browser` |
| Isolasi database E2E | `security_patrol_e2e` + kunci QR `qr-e2e-1` | Setup, migrasi, seed referensi, QR signing key khusus | Ran; DB kerja `security_patrol` tidak disentuh |
| Dashboard session-login | `apps/dashboard/src/api/auth.ts` vs `AuthController::sessionLogin` | Klien diperbaiki mengirim `{ login, password }` | **FIXED**; test regresi `auth-api.spec.ts` |
| SPA logout | `POST /api/v1/auth/logout` dengan sesi Sanctum | Sebelumnya 500 `TransientToken::delete()`; kini 200 | **FIXED**; test `SessionLogoutTest` |
| Render halaman privat | `src/layouts/AppShell.vue` | `<slot />` tidak merender child route; diganti `<RouterView />` | **FIXED**; test `app-shell.spec.ts` + browser E2E |
| Guard di dashboard | Browser login akun guard | Guard tidak bisa mencapai halaman supervisor, selalu kembali ke `/login` | Ran; catatan keamanan di bawah |
| Phase 0 hardware | `docs/implementation/PHASE0_PARAMETERS.md` | Riwayat SM-G780G; bukan pengujian baru | Manual/historis; tidak berubah |

Reproduksi:

```bash
# API terisolasi (contoh)
DB_DATABASE=security_patrol_e2e php artisan migrate --force
DB_DATABASE=security_patrol_e2e php artisan serve --host=127.0.0.1 --port=8001

# Bukti
cd apps/dashboard
API_BASE=http://127.0.0.1:8001 ./tests/e2e/phase1-api-smoke.sh
BASE_URL=http://127.0.0.1:5174 node tests/e2e/phase1-browser.mjs
npm test && npm run build
```

## Gap yang ditemukan dan diperbaiki

| Gap | Dampak | Perbaikan | Bukti |
|---|---|---|---|
| Klien login mengirim `{ username, password }`, API memvalidasi `{ login, password }` | Login SPA selalu 422/401 | `src/api/auth.ts` mengirim `login` | Test regresi baru gagal lebih dulu, lalu lulus; browser login supervisor 200 |
| Logout sesi SPA memanggil `delete()` pada `TransientToken` | Logout 500, sesi tidak bersih | Hanya hapus token jika `PersonalAccessToken` | `SessionLogoutTest` 2 lulus; smoke logout 200 lalu endpoint admin 401 |
| `AppShell.vue` memakai `<slot />` untuk child route | Semua halaman setelah login kosong tanpa error | Ganti dengan `<RouterView />` | Unit test kontrak + browser E2E merender 15 halaman |
| Tidak ada harness E2E | Acceptance tidak terbukti | Tambah smoke API bash dan browser Playwright | Smoke 60/60; browser 23/23 |

## Phase 0 — Tech validation

Status Phase 0 tidak berubah; tidak ada pengujian hardware baru dalam sesi ini.

| Kriteria | Bukti saat ini | Status | Uji lanjutan |
|---|---|---|---|
| QR scanning di pencahayaan rendah dan latency | `PHASE0_PARAMETERS.md` §1 menyebut QR belum diukur karena lifecycle crash; ada catatan bug diperbaiki, tanpa hasil benchmark setelah fix | BLOCKED / belum dibuktikan | Uji ulang QR di SM-G780G dan satu device kelas rendah; catat latency warm/cold, low-light, duplicate debounce, timeout, hasil scan |
| GPS indoor: accuracy, time-to-first-fix, timeout/fallback | 8 attempt, avg 11.5m dan 186ms; dokumen sendiri menyebut kemungkinan dekat jendela/outdoor dan perlu uji indoor tanpa outdoor | PARTIAL | Uji indoor beberapa titik/jarak dari jendela; izin ditolak, GPS off, timeout; pastikan null/fallback jujur dan tidak mengarang koordinat |
| Kamera + kompresi foto | Preset lama terukur 16–45ms dan output 17–87KB pada SM-G780G; final high/75% adalah estimasi, bukan ukuran terukur spesifik | PARTIAL | Uji capture nyata di berbagai cahaya; ukur ukuran/waktu high/75%, kualitas detail, EXIF GPS, SHA-256 post-compress; kegagalan izin/storage |
| SQLCipher | 1000 rows pada perangkat lama: cold open 319ms; insert/select baik; keputusan SLA direvisi ≤400ms | PASS historis dengan catatan | Ulangi pada Android entry-level dan restart cold install; verifikasi encrypted DB tak dapat dibaca sebagai SQLite plaintext dan key storage lifecycle |
| LiteRT face embedding + liveness | Dokumen menyebut bukan bagian PoC karena model `.tflite` belum tersedia; fase 4 implementasi saat ini masih no-model | NOT DONE | Model tervalidasi, legal/consent, FAR/FRR dan liveness test, latency on-device, low-light/false reject, perangkat entry-level; jangan klaim sampai diuji |
| SQLCipher + background sync / WorkManager | Dokumen parameter menyebut interval 15 menit, namun `apps/mobile/README.md` menyebut WorkManager belum ada; test integration adalah harness bukan OS background execution | NOT DONE / scope mismatch | Putuskan Phase 0 PoC vs rencana Phase 2; uji background worker di Android nyata, reboot, doze, offline/reconnect, force-stop |
| Konsistensi dokumentasi Phase 0 | `apps/mobile/README.md` masih menyatakan Phase-0 PoC dan beberapa fitur full flow belum wired; ledger fase 2/4 lebih maju | DOC DRIFT | Perbarui README dan parameter hanya setelah bukti hardware; pisahkan hasil historis dari hasil baru dengan tanggal/device/build |

## Phase 1 — Acceptance per kriteria web

Legenda: **PASS** = dibuktikan otomatis pada API dan/atau browser; **PARTIAL** = backend/UI ada sebagian atau salah satu lapisan belum terbukti; **OPEN** = belum diimplementasikan/diuji.

### Web 01 — Auth & Overview

| # | Kriteria | Status | Bukti / gap |
|---|---|---|---|
| 1 | Login/logout Sanctum SPA cookie + CSRF tanpa token di `localStorage` | **PASS** | Browser: CSRF 204 → session-login 200 → `/auth/me` 200 → logout 200 → admin 401. Tidak ada token di localStorage. Smoke API: login invalid 401, logout 200, akses pasca-logout 401. |
| 2 | Akun role `guard` ditolak masuk Web Supervisor Dashboard | **PASS (UI)** | Browser: login guard berakhir di `/login`; `/admin/guards` diarahkan ke `/login`. Catatan: `POST /auth/session-login` backend masih menerima guard (200); penolakan terjadi di router/role client, bukan endpoint. Perlu defense-in-depth di server. |
| 3 | Halaman overview melakukan polling otomatis untuk duty, progres patroli, antrean urgent | **PASS** | `OverviewPage` memakai `useQuery` dengan `refetchInterval: 30000`, `refetchIntervalInBackground: false`, `staleTime: 10000`. Browser E2E mengamati dua request `/admin/overview` berjarak 30 detik pada halaman yang sama. Endpoint `GET /admin/overview` menolak guard (403) dan diuji di `OverviewTest`. |

### Web 02 — Guard & Device

| # | Kriteria | Status | Bukti / gap |
|---|---|---|---|
| 1 | Supervisor dapat membuat, mengedit, menonaktifkan akun satpam tanpa kehilangan histori | **PARTIAL** | API create guard + tolak duplikat 422 terbukti di smoke; `GuardManagementTest` membuktikan deaktivasi mencabut token/perangkat tanpa menghapus histori. `GuardAdmin.vue` kini punya form create, edit tanpa password, reset password, dan tombol Nonaktifkan berkonfirmasi. Interaksi form ini belum diklik di browser E2E. |
| 2 | Daftar perangkat menampilkan `last_seen_at`, versi aplikasi, status aktif/dicabut | **PASS** | `DeviceAdmin.vue` menampilkan pemilik, nama, platform, `app_version`, status (dengan filter), `last_seen_at`, dan `revoked_at`. Smoke: `app_version=1.0.0-e2e` benar-benar dikembalikan API perangkat. |
| 3 | Revoke device wajib alasan dan langsung memutus akses API | **PASS** | Backend mewajibkan `reason` (max 500); smoke membuktikan tanpa alasan 422 dan dengan alasan 200. `DeviceRevokeTest` membuktikan `device_sessions` dicabut dan token perangkat tidak bisa dipakai lagi. UI memakai dialog alasan wajib. |

### Web 03 — Location, QR, Route & Schedule

| # | Kriteria | Status | Bukti / gap |
|---|---|---|---|
| 1 | Kelola gedung → zona → checkpoint dengan `requires_photo` dan item checklist | **PARTIAL** | API smoke membuat building→zone→checkpoint dengan `requires_photo:true` + checklist 201; `CheckpointManagementTest` membuktikan checklist tersimpan saat create/update. `CheckpointAdmin` kini punya field `requires_photo`, `selfie_eligible`, `gps_required`, dan editor checklist dinamis. Interaksi form belum diklik di browser E2E. |
| 2 | QR bertanda tangan dapat diterbitkan, diunduh untuk dicetak, dan dirotasi versinya | **PASS** | API issue v1/v2, list dua versi, dan revoke lulus smoke. Browser E2E menerbitkan QR dari UI, merender preview, lalu mengunduh **PNG** dan **PDF** yang keduanya berukuran > 0. Private key tidak pernah dikirim ke browser. |
| 3 | Rute mendukung `fixed` dan `flexible` serta konfigurasi random selfie | **PARTIAL** | API fixed route + `selfie_min/max` 201 terbukti dan `CheckpointManagementTest` membuktikan update rute menaikkan versi. `RouteAdmin` kini punya builder checkpoint berurutan, `is_required`, `photo_required`, dwell, catatan, dan mode fixed/flexible. Interaksi builder dan mode flexible belum diuji browser. |
| 4 | Penjadwalan mencegah satu satpam ditugaskan ganda pada jadwal sama | **PASS** | Smoke: assignment pertama 201, assignment duplikat/overlap 422. UI menampilkan pesan overlap 422. |

### Web 04 — Duty & Patrol Monitoring

| # | Kriteria | Status | Bukti / gap |
|---|---|---|---|
| 1 | Melihat checkpoint belum dikunjungi, dilewati beralasan, atau melanggar urutan fixed | **PARTIAL** | `PatrolMonitorPage` punya filter tanggal/status/guard/route dan baris menuju `PatrolDetailPage`; browser E2E membuka detail dan melihat tabel checkpoint. Tampilan khusus checkpoint *skipped* dan pelanggaran urutan belum diuji dengan data. |
| 2 | Timeline membandingkan waktu perangkat vs server untuk aktivitas offline | **PARTIAL** | Endpoint detail mengembalikan `occurred_at_device` dan `received_at_server` per event beserta GPS/validasi, dan halaman menampilkan keduanya. `PatrolSessionDetailTest` memverifikasi nilainya; fixture browser belum punya event sehingga yang teruji di browser baru empty state. |
| 3 | Inspeksi foto `checkpoint_photo` dan `random_selfie` + metadata GPS + hasil verifikasi wajah | **PARTIAL** | Detail dan galeri bukti (filter per jenis, GPS, akurasi, `captured_at_device`, `sha256`, tautan unduh, badge review) sudah dirender. Feature test memverifikasi media + `download_path`; fixture browser belum punya media sehingga inspeksi foto di browser belum terbukti. |
| 4 | Foto `failed`/`manual_review` tersorot untuk ditinjau | **PARTIAL** | `FaceVerificationReviewPage` memuat queue, menampilkan result/liveness/model, dan mencatat review note; tidak menampilkan foto, GPS, atau penanda visual khusus failed/manual review. |

### Web 05 — Incident, Follow-Up & PDF

| # | Kriteria | Status | Bukti / gap |
|---|---|---|---|
| 1 | Daftar penerima broadcast URGENT menunjukkan sudah/belum acknowledge | **PARTIAL** | Bagian **Penerima URGENT** (rasio ack, tabel status/waktu/catatan, badge *Belum acknowledge*, empty state) sudah dirender dan dibuka browser E2E. Baris penerima dengan ack dibuktikan `IncidentDetailTest`; fixture browser belum punya penerima sehingga yang terlihat di browser baru empty state. |
| 2 | Perubahan prioritas ditolak jika alasan kosong | **PASS** | Smoke: PATCH priority tanpa reason 422, dengan reason 200. UI menonaktifkan tombol dan menampilkan validasi "Alasan ... wajib diisi." |
| 3 | Menyelesaikan laporan langsung maupun lewat penugasan tindak lanjut | **PARTIAL** | Smoke: PATCH status ke `verified` 200; UI punya ubah status, assignment, dan action. Alur assignment/action insiden belum diuji end-to-end; upload `resolution_photo` belum ada di UI. |
| 4 | Penerbitan ulang PDF menghasilkan versi baru yang dapat diunduh tanpa menghapus versi lama | **PASS** | Smoke: generate PDF v1/v2 201, list berisi `[1,2]`, unduh v2 200 dengan header `%PDF-`. UI menampilkan daftar versi dan link unduh. |

### Web 06 — Reports & Audit

| # | Kriteria | Status | Bukti / gap |
|---|---|---|---|
| 1 | Filter rekap kepatuhan patroli per satpam, rute, dan rentang tanggal | **PASS** | `GET /admin/reports/operations` dengan filter wajib `from`/`to`, `group_by`, gedung/rute/satpam. `ReportsTest` memverifikasi metrik, filter, dan CSV; browser E2E membuka halaman Laporan, menerapkan filter, dan mengunduh CSV yang tidak kosong. |
| 2 | Audit log read-only dengan perubahan sebelum/sesudah terstruktur | **PARTIAL** | `AuditLogPage` read-only (tanpa edit/hapus) dan memuat action/actor/subject, tetapi tidak menampilkan `before_values` vs `after_values`, device, atau IP. |
| 3 | Anomali sinkronisasi dan pencabutan perangkat mudah difilter | **PARTIAL** | Hanya ada filter teks `action`; tidak ada filter cepat untuk `device.revoked`, `EVENT_ID_PAYLOAD_MISMATCH`, atau deviasi waktu. |

### Rekap Phase 1

| Status | Jumlah | Kriteria |
|---|---|---|
| PASS | 10 | Web01-1..3, Web02-2..3, Web03-2, Web03-4, Web05-2, Web05-4, Web06-1 |
| PARTIAL | 11 | Web02-1, Web03-1, Web03-3, Web04-1..4, Web05-1, Web05-3, Web06-2..3 |
| OPEN | 0 | — |

## Gap Phase 1 yang tersisa (belum diperbaiki)

Prioritas berdasarkan risiko acceptance:

1. **Interaksi form guard belum diuji browser** (Web02-1): create/edit/deactivate tersedia dan lulus unit/feature test, tetapi belum diklik di E2E.
2. **Checkpoint checklist dan route builder belum diklik di browser** (Web03-1, Web03-3); mode flexible juga belum diuji E2E.
3. **Detail patroli belum terbukti dengan data lengkap** (Web04-1..3): halaman dan endpoint ada, tetapi skipped/sequence violation, timeline event, dan galeri foto belum diuji di browser dengan fixture berisi event/media.
4. **Penerima URGENT dengan baris nyata belum terlihat di browser** (Web05-1): bukti baris + ack baru dari feature test.
5. **Bukti insiden belum lengkap** (Web05-3): upload `resolution_photo` dan alur assignment/action insiden belum diuji end-to-end.
6. **Review wajah belum menampilkan foto/GPS** (Web04-4).
7. **Audit detail**: before/after, device, IP, dan filter anomali belum tampil (Web06-2..3).
8. **Defense-in-depth auth**: `session-login` backend menerima role guard; penolakan hanya di router client (Web01-2).
9. **Minor tertunda dari review**: netralisasi formula CSV, konsistensi filter gabungan, CSS chip/thumbnail/filter, dan batas rentang laporan.

## Catatan keamanan & kebersihan data

- Smoke API menolak berjalan jika target database sudah punya supervisor (`requires_setup=false`), sehingga tidak bisa menyentuh DB kerja secara tidak sengaja.
- Database kerja `security_patrol` (berisi `supervisor`/`guard01`) tidak dipakai untuk pengujian; seluruh E2E memakai `security_patrol_e2e`.
- Kunci QR E2E disimpan di `/tmp/opencode/secpat-e2e-qr/`, terpisah dari kunci kerja.
- `/tmp/opencode/secpat-phase1-browser` berisi screenshot dan `summary.json`; tidak di-commit.
- Guard tetap mendapat sesi web dari backend meski tidak bisa membuka route supervisor. Ini adalah gap keamanan yang perlu ditutup di server, bukan sekadar UI.

## Test plan untuk menyatakan Phase 0–1 selesai

### Gate A — Phase 0 device validation
1. Konfirmasi device inventory dan build APK yang diuji (model, Android version, app commit/build ID).
2. Jalankan QR scan low-light/warm/cold, debounce, timeout; simpan tabel hasil.
3. Jalankan GPS indoor/outdoor, permission denied, disabled, timeout, fallback null; rekam koordinat hanya bila benar-benar didapat.
4. Uji kamera + kompresi + EXIF + hash dan SQLCipher cold-start/insert/select pada minimal satu entry-level dan SM-G780G.
5. Catat bahwa LiteRT dan OS background WorkManager belum menjadi PASS sampai dependency/model dan hardware test tersedia.

### Gate B — Phase 1 acceptance
1. ~~Start server dan dashboard lokal dengan data uji non-produksi.~~ **DONE** (`security_patrol_e2e`, port 8001/5174).
2. ~~Click-through auth: setup sekali, login supervisor, guard ditolak, logout, CSRF, 401.~~ **DONE** (browser E2E + smoke).
3. ~~CRUD master data inti, QR issue/rotate, schedule/assignment + konflik 422.~~ **DONE di API**; UI master data sudah diimplementasikan, interaksi form masih PARTIAL.
4. ~~Incident priority reason, status, PDF version/download, audit list.~~ **DONE**; baris penerima/ack di browser dan `resolution_photo` belum.
5. ~~Browser E2E untuk console, keyboard, viewport mobile, overflow.~~ **DONE** (29/29; termasuk overview polling, detail insiden/patroli, unduh QR PNG/PDF dan CSV).
6. Tutup gap OPEN/PARTIAL di atas atau tandai eksplisit sebagai deferred dengan persetujuan pemilik produk sebelum mencentang 21 checklist di `docs/features/web/*.md`.

## Sumber dan batas evidence

- **Ran / automated:** `php artisan test` (138/703), `npm test` (47/17 file), `npm run build`, `phase1-api-smoke.sh` (71/71), `phase1-browser.mjs` (29/29).
- **Ran / manual:** inspeksi source halaman admin dan route API untuk memverifikasi klaim UI/backend.
- **Tidak dijalankan:** Phase 0 hardware (kamera/GPS/QR/SQLCipher/LiteRT/WorkManager), pengujian multi-device, dan akses production.
- **Keterbatasan:** browser E2E memakai Chromium Playwright pada database fixture, bukan perangkat Android nyata. Status PASS hanya berlaku untuk lapisan yang disebut di kolom bukti.
- **Privasi:** hanya repo lokal dan database uji terisolasi; tidak membaca `.env` secrets, tidak mengirim kode/screenshot eksternal, tidak memakai akun production.
