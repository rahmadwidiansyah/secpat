# Phase 5 Backend Hardening Baseline (Security Posture)

Slice pertama dari Phase 5 (Pilot, Security Hardening & Go-Live). Fokus: menaikkan
postur keamanan backend `apps/server` yang sepenuhnya testable di repo, sebelum uji
lapangan. Tidak menyentuh logika bisnis (face/patroli/insiden) maupun infra fisik.

## Intent & why
- Roadmap: Phase 5 = kesiapan go-live. Bagian in-repo & testable = hardening
  keamanan. Nilai tertinggi karena memblokir flood, info leak, proxy spoofing, dan
  debug exposure — empat blocker go-live klasik.
- Postur saat ini (hasil recon 2026-12-08):
  - **Tanpa security response headers** di `bootstrap/app.php` (tak ada HSTS,
    `X-Content-Type-Options`, `X-Frame-Options`, `Referrer-Policy`, `TrustProxies`,
    `ForceHttps`).
  - **Rate-limit tak global**: hanya `/auth/login` (`throttle:10,1`) + `web.php`
    (`throttle:10,1`). Surface API (sync, checkpoint, insiden, media, face) **tak
    di-throttle**; tak ada `config/rate-limiting.php`.
  - **TrustProxies belum** (penting setelah di balik nginx/proxy).
  - **`.env` on-disk** dengan `APP_DEBUG=true`, `APP_ENV=local`, APP_KEY nyata
    (repo bukan git, jadi bukan "committed ke VCS", tapi tetap harus ada gate utk go-live).
- Aman sudah: media upload ter-hardening (`MEDIA_ROLES` + `MIME_WHITELIST`
  jpeg/png/pdf + cap 50MB); CORS env-gated origins.

## Goals
- **G1 (headers):** Setiap respons API memuat `X-Content-Type-Options: nosniff`,
  `X-Frame-Options: DENY`, `Referrer-Policy: strict-origin-when-cross-origin`,
  `Cache-Control: no-store` utk surface sensitif; HSTS hanya saat flag produksi.
- **G2 (rate-limit):** Named limiter `api` (longgar) + `auth` (ketat). Throttle global
  `throttle:api` utk grup API `v1`; login pakai `throttle:auth`. Exceed -> `429` +
  machine `code` (sesuai pola exception renderer existing).
- **G3 (TrustProxies gated):** `$middleware->trustProxies()` hanya aktif saat
  `TRUSTED_PROXIES` env diisi. Default off = aman tak ada spoofing.
- **G4 (prod config gate):** Template `.env.production.example` + test PHPUnit yang
  memverifikasi go-live set `APP_ENV=production`, `APP_DEBUG=false`,
  `SESSION_SECURE_COOKIE=true` (HSTS ikut on di produksi).
- TDD, test feature hijau; copy dokumentasi Bahasa Indonesia; tanpa dep berat baru.

## Non-goals / anti-goals
- Tidak membangun nginx/backup/monitoring (slice Phase 5 lain; `infra/*` kosong).
- Tanpa CSP di API — CSP milik SPA/dashboard (diserve nginx/Vite, follow-up infra).
- Tanpa perbaikan MASVS app mobile (slice report terpisah).
- Tanpa load-test nyata / uji 3 perangkat fisik (off-site).
- Logika bisnis backend (face/patroli/insiden) tidak berubah; kontrak respons sukses
  mobile tetap sama (headers/429 tidak mengubah body sukses).

## Constraints
- Laravel 13.17, PHP ^8.3. Test via `ApiTestCase` (RefreshDatabase, Postgres
  `security_patrol_test`). Makefile `server-test`.
- Repo bukan git -> "commit" = update ledger + jalankan suite server terpengaruh +
  static analysis proyek tetap hijau.
- Harus menjaga suite server eksisting tetap hijau (catat baseline count dulu).
- Exception renderer existing memetakan `HttpExceptionInterface` ke `code`;
  429 dari `ThrottleRequests` harus masuk pola yang sama.

## Approaches considered
- **A (dipilih):** Middleware headers global + named throttle + TrustProxies gated +
  prod gate. Bersih, testable, di-app (survive host mana pun).
- **B (ditolak):** Per-route middleware tags — sama efeknya tapi lebih verbose;
  grup global lebih ringkas.
- **C (ditolak):** Serahkan semua headers ke nginx — `infra/reverse-proxy` masih
  kosong; headers wajib di-app agar testable + tak bergantung host.

## Design (keputusan)

### 1. `app/Http/Middleware/SecurityHeaders.php`
- Terminable middleware. `handle` set header di response:
  - Selalu: `X-Content-Type-Options: nosniff`, `X-Frame-Options: DENY`,
    `Referrer-Policy: strict-origin-when-cross-origin`.
  - `Cache-Control: no-store, no-cache, must-revalidate` + `Pragma: no-cache` (API JSON
    sensitif, jangan di-cache).
  - HSTS `Strict-Transport-Security: max-age=63072000; includeSubDomains; preload`
    HANYA saat `env('APP_HSTS', env('APP_ENV') === 'production')`. Off di test/local.
- Register di `bootstrap/app.php` `withMiddleware`:
  `$middleware->append(SecurityHeaders::class);` (jalur response).
- Berlaku utk grup global (API + web).

### 2. Rate limiting
- Buat `config/rate-limiting.php`:
  - `'default' => env('APP_RATE_LIMITER', 'api')`
  - `'limits' => [
        'api'  => RateLimiter::perMinute((int) env('API_RATE_LIMIT', 120)),
        'auth' => RateLimiter::perSecond((int) env('AUTH_RATE_LIMIT', 10)),
    ]`
- `routes/api.php`:
  - `Route::prefix('v1')->middleware('throttle:api')->group(...)` (throttle longgar
    global utk seluruh surface API).
  - login: `throttle:auth` (ganti `throttle:10,1`).
- 429 memakai `HttpException(429, ...)` bawaan `ThrottleRequests` -> exception
  renderer existing memetakan ke `code` (periksa; bila perlu tambah cabang `429`).
- Nilai bisa ditune via env saat go-live.

### 3. TrustProxies (gated)
- Di `bootstrap/app.php` `withMiddleware`:
  ```
  $trusted = array_values(array_filter(explode(',', (string) env('TRUSTED_PROXIES', ''))));
  if ($trusted !== []) {
      $middleware->trustProxies(at: implode(',', $trusted));
  }
  ```
- Default (kosong) = tak trust proxy = aman. Dokumentasikan di template produksi utk
  di-set ke CIDR proxy saat di balik nginx.

### 4. Prod config gate
- `apps/server/.env.production.example`: flag wajib go-live
  (`APP_ENV=production`, `APP_DEBUG=false`, `APP_KEY=<generate>`,
  `SESSION_SECURE_COOKIE=true`, `TRUSTED_PROXIES=<cidr>`,
  `CORS_ALLOWED_ORIGINS=<prod origin>`, `API_RATE_LIMIT`/`AUTH_RATE_LIMIT`).
- `tests/Feature/Security/SecurityHardeningTest.php`:
  - `test_api_response_carries_security_headers` -> hit endpoint ringan berauth,
    assert 4 header; HSTS tak ada di env test.
  - `test_hsts_emitted_when_production_flag_on` -> set config, assert HSTS.
  - `test_auth_rate_limit_returns_429_after_exceeding` -> loop login > 10/s,
    assert 429 + machine `code`.
  - `test_trust_proxies_disabled_by_default` -> assert `Request::ip()` tak
    di-spoof oleh `X-Forwarded-For` saat flag off.
  - `test_production_env_template_sets_secure_defaults` -> baca
    `.env.production.example`, assert berisi `APP_DEBUG=false` + `APP_ENV=production`
    + `SESSION_SECURE_COOKIE=true` (contract gate statis).
- (Opsional, bila sempat) artisan `security:doctor`: cek env live, `exit(1)` bila
  `APP_DEBUG=true` saat produksi. Test command-nya bila disertakan.

## What's left to builder / test matrix
- File: `SecurityHeaders.php`, `config/rate-limiting.php`, edit
  `bootstrap/app.php` + `routes/api.php`, `.env.production.example`,
  `tests/Feature/Security/SecurityHardeningTest.php`.
- Baseline: jalankan suite server penuh sebelum -> catat count; setelah -> tak ada
  regresi.
- Ledger: `.superpowers/sdd/2026-12-08-phase5-backend-hardening/progress.md`.

## Out of scope (deferred)
- nginx config, backup/restore, monitoring scripts (slice Phase 5 lain).
- CSP utk SPA/dashboard (follow-up nginx/Vite).
- Remediasi MASVS mobile + audit dependensi (slice report/CI terpisah).
- Slice model face (Phase 4 ditunda, gate `.tflite`).
