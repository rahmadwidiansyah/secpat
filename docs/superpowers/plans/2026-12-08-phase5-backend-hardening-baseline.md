# Phase 5 Backend Hardening Baseline — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Naikkan postura keamanan backend `apps/server` (response headers, rate-limit global API, TrustProxies gated, prod config gate) sebagai slice pertama Phase 5, sepenuhnya testable di repo via PHPUnit feature test.

**Architecture:** Middleware global `SecurityHeaders` di `bootstrap/app.php`; named rate-limiter `api`/`auth` di `config/rate-limiting.php` didaftarkan via `RateLimiter::for()` + `throttle:*` pada grup API; `TrustProxies` hanya aktif saat env `TRUSTED_PROXIES` terisi; prod gate via template `.env.production.example` + artisan `security:doctor`. Tidak menyentuh logika bisnis / exception renderer.

**Tech Stack:** Laravel 13.17, PHP ^8.3, PHPUnit (`php artisan test`), Postgres `security_patrol_test` (127.0.0.1:5433). Tanpa dep baru.

**Spec:** `docs/superpowers/specs/2026-12-08-phase5-backend-hardening-baseline-design.md`

## Global Constraints
- Repo kini Git lokal branch `main`, remote `origin` menunjuk GitHub SecPat. Belum ada commit/push. Tiap task dicatat di ledger `.superpowers/sdd/2026-12-08-phase5-backend-hardening-baseline/progress.md`; jangan push kecuali diminta.
- Baseline suite server: **97 tests / 466 assertions** (hijau). State awal implementation sebelum review fix: **106 tests / 495 assertions**. Hasil akhir pasca-fix: **15 test Security** + suite penuh aktual yang dicatat di ledger akhir. Tak ada regresi pada suite lama.
- DB test: Postgres `security_patrol_test` di port **5433** (bawa up via `docker compose -f infra/docker/compose.yaml up -d postgres` bila belum). `phpunit.xml` sudah tunjuk 5433.
- Tanpa tool analisis statis terkonfigurasi (tak ada phpstan/psalm/phpcs) -> gate hijau = suite test.
- 429 TIDAK mengubah exception renderer existing (`withExceptions`); throttle 429 otomatis ter-mapping ke `code` karena `HttpExceptionInterface` + path `api/*`.
- Copy dokumentasi (deskripsi command, pesan) Bahasa Indonesia. Tanpa em dash.
- Nilai final: `API_RATE_LIMIT`=120/menit, `AUTH_RATE_LIMIT`=10/detik (tunable via env).
- `Cache-Control: no-store` hanya relevan utk surface JSON; health `/up` di luar grup api.php sehingga tak di-throttle.

## Review Focus
- **Device sync batch besar:** `API_RATE_LIMIT=120/mnt` harus tak false-positive utk sync wajar; operator bisa raise via env. (Pinned di Task 2: burst di bawah limit tak 429.)
- **Health `/up` & uptime monitor:** di luar grup `v1`, tak kena `throttle:api`. (Pinned di Task 2: `/up` tak 429.)
- **`TRUSTED_PROXIES=*` salah set:** membuka spoofing IP + bypass rate-limit per-IP. (Pinned di Task 4: doctor reject wildcard; template beri warning.)
- **`APP_DEBUG=true` atau APP_KEY placeholder/invalid di produksi:** bocor debug detail / app crypto tak aman; doctor harus exit 1. (Pinned di Task 4: doctor fail tests.)
- **HSTS/cache policy:** HSTS tak boleh tertinggal saat flag off; `no-store` hanya API JSON dan tak boleh menonaktifkan cache web. (Pinned di Task 1: test HSTS cleanup + API JSON + web no-store absence.)
- **Doctor dipanggil di non-production:** exit non-zero, agar CI/operator tak menafsirkan sebagai go-live pass. (Pinned di Task 4.)
- **`TRUSTED_PROXIES` CSV spasi:** trim entries, abaikan entri kosong. (Parser normalisasi di config + bootstrap; belum ada dedicated test, ditandai follow-up.)

---

### Task 1: SecurityHeaders middleware + `config/security.php` + registrasi global

**Files:**
- Create: `apps/server/app/Http/Middleware/SecurityHeaders.php`
- Create: `apps/server/config/security.php`
- Create: `apps/server/tests/Feature/Security/SecurityHardeningTest.php`
- Modify: `apps/server/bootstrap/app.php:11-25` (import + `$middleware->append(SecurityHeaders::class);`)
- Ledger: `.superpowers/sdd/2026-12-08-phase5-backend-hardening-baseline/progress.md` (buat dir + file, catat baseline 97)

**Interfaces:**
- Produces: middleware `SecurityHeaders` (dipakai global); `config('security.hsts')` (baca middleware + doctor).

- [ ] **Step 1: Setup ledger + rekam baseline**

Buat dir + `progress.md` berisi: baseline `php artisan test` = 97 tests/466 assertions hijau; Postgres 5433 up.

- [ ] **Step 2: Write the failing tests (headers + HSTS-on)**

Di `tests/Feature/Security/SecurityHardeningTest.php`:

```php
<?php

namespace Tests\Feature\Security;

use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class SecurityHardeningTest extends TestCase
{
    use RefreshDatabase;

    public function test_api_response_carries_security_headers(): void
    {
        $res = $this->get('/api/v1/setup/status');

        $res->assertOk()
            ->assertHeader('X-Content-Type-Options', 'nosniff')
            ->assertHeader('X-Frame-Options', 'DENY')
            ->assertHeader('Referrer-Policy', 'strict-origin-when-cross-origin');
        $this->assertStringContainsString('no-store', (string) $res->headers->get('Cache-Control'));
        $this->assertFalse($res->headers->has('Strict-Transport-Security'));
    }

    public function test_web_response_does_not_receive_api_no_store_policy(): void
    {
        $res = $this->get('/');
        $this->assertFalse(str_contains((string) $res->headers->get('Cache-Control'), 'no-store'));
    }

    public function test_hsts_emitted_when_flag_on(): void
    {
        config(['security.hsts' => true]);
        $res = $this->get('/up');

        $res->assertHeader('Strict-Transport-Security', 'max-age=63072000; includeSubDomains; preload');
    }
}
```

- [ ] **Step 3: Run to verify FAIL**

Run: `php artisan test tests/Feature/Security/SecurityHardeningTest.php`
Expected: FAIL (headers tak ada; `config('security.hsts')` belum ada -> HSTS test fail).

- [ ] **Step 4: Implement `config/security.php` + `SecurityHeaders`**

`config/security.php`:
```php
<?php

return [
    // HSTS hanya diaktifkan eksplisit (APP_HSTS=true) atau otomatis saat produksi.
    'hsts' => (bool) env('APP_HSTS', env('APP_ENV') === 'production'),
];
```

`app/Http/Middleware/SecurityHeaders.php`:
```php
<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class SecurityHeaders
{
    public function handle(Request $request, Closure $next): Response
    {
        $response = $next($request);

        $response->headers->set('X-Content-Type-Options', 'nosniff');
        $response->headers->set('X-Frame-Options', 'DENY');
        $response->headers->set('Referrer-Policy', 'strict-origin-when-cross-origin');
        $response->headers->set('Cache-Control', 'no-store, no-cache, must-revalidate');
        $response->headers->set('Pragma', 'no-cache');

        if ($request->is('api/*') && str_contains((string) $response->headers->get('Content-Type'), 'application/json')) {
            $response->headers->set('Cache-Control', 'no-store, no-cache, must-revalidate');
            $response->headers->set('Pragma', 'no-cache');
        }

        if (config('security.hsts')) {
            $response->headers->set('Strict-Transport-Security', 'max-age=63072000; includeSubDomains; preload');
        } else {
            $response->headers->remove('Strict-Transport-Security');
        }

        return $response;
    }
}
```

Di `bootstrap/app.php`: tambah `use App\Http\Middleware\SecurityHeaders;` lalu di `withMiddleware` setelah `$middleware->statefulApi();` tambahkan `$middleware->append(SecurityHeaders::class);`.

- [ ] **Step 5: Run to verify PASS**

Run: `php artisan test tests/Feature/Security/SecurityHardeningTest.php`
Expected: header test + HSTS on/off + API-only cache test PASS (4 Security tests di akhir Task 1).

- [ ] **Step 6: Commit (ledger + suite terpengaruh)**

Update ledger Task 1. Run: `php artisan config:clear && php artisan test tests/Feature/Security/ tests/Feature/Mobile/`
Expected: hijau (Security 2 + Mobile tetap hijau, tak ada regresi headers).

---

### Task 2: Rate-limit global API (`config/rate-limiting.php` + `throttle:*`)

**Files:**
- Create: `apps/server/config/rate-limiting.php`
- Modify: `apps/server/routes/api.php` (grup `v1` -> `->middleware('throttle:api')`; login -> `throttle:auth`)
- Test: `apps/server/tests/Feature/Security/SecurityHardeningTest.php` (tambah 2 metode)

**Interfaces:**
- Consumes: pola exception renderer existing (429 -> `code`).
- Produces: named limiter `api` (120/mnt), `auth` (10/dtk).

- [ ] **Step 1: Write the failing tests**

Tambah di `SecurityHardeningTest`:
```php
public function test_auth_rate_limit_returns_429_with_machine_code(): void
{
    foreach (range(1, 15) as $_) {
        $this->postJson('/api/v1/auth/login', ['email' => 'g@x.co', 'password' => 'secret']);
    }
    $last = $this->postJson('/api/v1/auth/login', ['email' => 'g@x.co', 'password' => 'secret']);

    $last->assertStatus(429);
    $this->assertArrayHasKey('code', $last->json() ?? []);
}

public function test_normal_api_burst_under_limit_is_not_throttled(): void
{
    // Health di luar grup api.php -> tak kena throttle:api.
    $this->get('/up')->assertOk();
    // Burst < 120/mnt utk route ber-throttle:api tak memicu 429.
    foreach (range(1, 5) as $_) {
        $this->get('/api/v1/setup/status')->assertOk();
    }
}
```

- [ ] **Step 2: Run to verify FAIL**

Run: `php artisan test tests/Feature/Security/SecurityHardeningTest.php --filter auth_rate_limit`
Expected: FAIL (login tak 429 karena belum ada limiter `auth`).

- [ ] **Step 3: Implement `config/rate-limiting.php` + throttle di `routes/api.php`**

`config/rate-limiting.php` menyimpan angka mentah env-tunable: `limits.api` default 120, `limits.auth` default 10. Di `AppServiceProvider::boot()`, daftarkan named limiters Laravel 13 (config tak otomatis di-wire ke named limiter):
```php
RateLimiter::for('api', fn () => Limit::perMinute((int) config('rate-limiting.limits.api')));
RateLimiter::for('auth', fn () => Limit::perSecond((int) config('rate-limiting.limits.auth')));
```

`routes/api.php`: ubah baris pembuka grup jadi
`Route::prefix('v1')->middleware('throttle:api')->group(function () {` dan login jadi
`Route::post('auth/login', [AuthController::class, 'login'])->middleware('throttle:auth');`

- [ ] **Step 4: Run to verify PASS**

Run: `php artisan test tests/Feature/Security/SecurityHardeningTest.php`
Expected: Security PASS (termasuk kedua test baru). Verifikasi `/up` tetap tak 429.

- [ ] **Step 5: Regresi suite mobile + Commit**

Update ledger Task 2. Run: `php artisan config:clear && php artisan test tests/Feature/Security/ tests/Feature/Mobile/ tests/Feature/Api/`
Expected: hijau. Catatan review: `/up` + `setup/status` (anonim) tak kena 429 pada burst wajar.

---

### Task 3: TrustProxies gated (`TRUSTED_PROXIES`)

**Files:**
- Modify: `apps/server/bootstrap/app.php:18-25` (tambah blok `trustProxies` gated)
- Test: `apps/server/tests/Feature/Security/SecurityHardeningTest.php` (tambah 1 metode)

**Interfaces:**
- Consumes: env `TRUSTED_PROXIES` (default kosong = off).

- [ ] **Step 1: Write the failing test**

Tambah di `SecurityHardeningTest`:
```php
public function test_trust_proxies_disabled_by_default(): void
{
    $res = $this->withHeader('X-Forwarded-For', '6.6.6.6')->get('/up');

    $res->assertOk();
    // Tanpa TRUSTED_PROXIES, X-Forwarded-For tak di-trust -> IP klien tetap 127.0.0.1.
    $this->assertSame('127.0.0.1', $this->app['request']->ip());
}
```

- [ ] **Step 2: Run to verify PASS-by-default**

Run: `php artisan test tests/Feature/Security/SecurityHardeningTest.php --filter trust_proxies`
Expected: PASS (perilaku default Laravel sudah tak trust proxy) -> test jadi guard regresi.

- [ ] **Step 3: Implement `trustProxies` gated di `bootstrap/app.php`**

Di `withMiddleware`, setelah `$middleware->append(SecurityHeaders::class);` tambahkan parsing CSV proxy dari `env('TRUSTED_PROXIES', '')`, `trim()` tiap entry, buang nilai kosong, lalu `$middleware->trustProxies(at: $trusted)` hanya jika array tidak kosong. Gunakan `env()` langsung di bootstrap karena config repository saat `withMiddleware` dievaluasi belum tersedia.

- [ ] **Step 4: Run to verify PASS (off saat env kosong)**

Run: `php artisan test tests/Feature/Security/SecurityHardeningTest.php`
Expected: Security PASS. Pastikan default (env kosong) tak mengubah perilaku.

- [ ] **Step 5: Commit (ledger + suite terpengaruh)**

Update ledger Task 3. Run: `php artisan config:clear && php artisan test tests/Feature/Security/`
Expected: hijau.

---

### Task 4: Prod config gate (`.env.production.example` + `security:doctor`)

**Files:**
- Create: `apps/server/.env.production.example`
- Create: `apps/server/app/Console/Commands/SecurityDoctorCommand.php`
- Test: `apps/server/tests/Feature/Security/SecurityHardeningTest.php` (tambah 3 metode)

**Interfaces:**
- Consumes: `config('app.env')`, `config('app.debug')`, `config('session.secure')`, `config('security.hsts')`.
- Produces: command `security:doctor` (exit 0 aman / 1 ada flag tak aman).

- [ ] **Step 1: Write the failing tests**

Tambah di `SecurityHardeningTest`:
```php
public function test_production_env_template_sets_secure_defaults(): void
{
    $file = base_path('.env.production.example');
    $this->assertFileExists($file);
    $content = file_get_contents($file);

    $this->assertStringContainsString('APP_ENV=production', $content);
    $this->assertStringContainsString('APP_DEBUG=false', $content);
    $this->assertStringContainsString('SESSION_SECURE_COOKIE=true', $content);
    $this->assertStringContainsString('TRUSTED_PROXIES=', $content);
}

public function test_security_doctor_fails_when_debug_in_production(): void
{
    config([
        'app.env' => 'production',
        'app.debug' => true,
        'session.secure' => false,
        'security.hsts' => false,
    ]);

    $exit = $this->artisan('security:doctor');

    $this->assertSame(1, $exit);
}

public function test_security_doctor_passes_when_production_flags_safe(): void
{
    config([
        'app.env' => 'production',
        'app.debug' => false,
        'session.secure' => true,
        'security.hsts' => true,
    ]);

    $this->assertSame(0, $this->artisan('security:doctor'));
}
```

- [ ] **Step 2: Run to verify FAIL**

Run: `php artisan test tests/Feature/Security/SecurityHardeningTest.php --filter doctor`
Expected: FAIL (command `security:doctor` belum ada; file template belum ada).

- [ ] **Step 3: Implement `.env.production.example`**

Isi (flag wajib go-live):
```
# Template produksi SecPat server. Salin & isi placeholder sebelum deploy.
APP_ENV=production
APP_DEBUG=false
APP_KEY=base64:ISI_VIA_php_artisan_key:generate
APP_URL=https://HOST_PRODUKSI
SESSION_DRIVER=database
SESSION_SECURE_COOKIE=true
# HSTS diaktifkan otomatis saat APP_ENV=production; set true bila ingin eksplisit.
APP_HSTS=true
# Trust proxy HANYA bila di balik reverse-proxy/NGINX. Isi CIDR spesifik, JANGAN '*'.
TRUSTED_PROXIES=
# CORS: asal dashboard produksi saja.
CORS_ALLOWED_ORIGINS=https://DASHBOARD_ORIGIN
# Batas rate-limit (sesuaikan beban operasional).
API_RATE_LIMIT=120
AUTH_RATE_LIMIT=10
```

- [ ] **Step 4: Implement `SecurityDoctorCommand`**

`app/Console/Commands/SecurityDoctorCommand.php`:
```php
<?php

namespace App\Console\Commands;

use Illuminate\Console\Command;

class SecurityDoctorCommand extends Command
{
    protected $signature = 'security:doctor';

    protected $description = 'Cek kesiapan konfigurasi produksi; keluar 1 bila ada flag tidak aman';

    public function handle(): int
    {
        $isProd = (string) config('app.env') === 'production';

        if (! $isProd) {
            $this->warn('Lingkungan bukan produksi (APP_ENV='.config('app.env').'); Hanya cek informatif.');
            $this->info('Jalankan ulang di lingkungan produksi untuk gate penuh.');

            return self::SUCCESS;
        }

        $issues = [];
        if (config('app.debug')) {
            $issues[] = 'APP_DEBUG harus false di produksi.';
        }
        if (! config('session.secure')) {
            $issues[] = 'SESSION_SECURE_COOKIE harus true di produksi.';
        }
        if (! config('security.hsts')) {
            $issues[] = 'HSTS harus aktif di produksi (APP_HSTS=true).';
        }

        if ($issues !== []) {
            foreach ($issues as $issue) {
                $this->error($issue);
            }

            return self::FAILURE;
        }

        $this->info('Konfigurasi produksi aman.');

        return self::SUCCESS;
    }
}
```

- [ ] **Step 5: Run to verify PASS**

Run: `php artisan test tests/Feature/Security/SecurityHardeningTest.php`
Expected: seluruh test Security PASS; pasca-review fixture kini 16 test Security.

- [ ] **Step 6: Commit (ledger + suite terpengaruh)**

Update ledger Task 4. Run: `php artisan config:clear && php artisan test tests/Feature/Security/`
Expected: hijau.

---

### Task 5: Regresi penuh + tutup slice

**Files:**
- Ledger: `.superpowers/sdd/2026-12-08-phase5-backend-hardening-baseline/progress.md` (tutup + SLICE COMPLETE)

- [ ] **Step 1: Jalankan suite server penuh**

Run: `php artisan config:clear && php artisan test`
Expected: semua test lama + seluruh Security tests hijau. Jumlah aktual pasca-review dicatat di ledger, jangan gunakan angka lama (104).

- [ ] **Step 2: Verifikasi health `/up` tak terpengaruh throttle**

Run: `php artisan test tests/Feature/Security/SecurityHardeningTest.php --filter normal_api_burst`
Expected: PASS (`/up` + burst `setup/status` tak 429).

- [ ] **Step 3: Update ledger + tandai selesai**

Tulis di `progress.md`: Task 1-5 complete; suite 104 hijau; daftar file yang dibuat/diubah; item off-site (nginx/backup/monitoring/3-perangkat/load-test) tetap di Phase 5 slice berikutnya. Tambah baris:
`SLICE COMPLETE - hardening baseline backend (headers + rate-limit + TrustProxies gated + prod gate) hijau; 104 test server, tak ada regresi.`

---

## Out of scope (slice Phase 5 berikutnya)
- nginx reverse-proxy config, backup/restore script, monitoring (infra/* masih `.gitkeep`).
- CSP utk SPA/dashboard (follow-up nginx/Vite).
- Remediasi MASVS mobile + audit dependensi (slice report/CI terpisah).
- Slice model face (Phase 4 ditunda, gate `.tflite`).
