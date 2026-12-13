<?php

namespace Tests\Feature\Security;

use App\Http\Middleware\SecurityHeaders;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;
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

    public function test_hsts_header_is_removed_when_flag_off(): void
    {
        config(['security.hsts' => false]);
        $request = Request::create('/');
        $response = new Response('ok');
        $response->headers->set('Strict-Transport-Security', 'max-age=63072000');

        $result = (new SecurityHeaders())->handle($request, fn () => $response);

        $this->assertFalse($result->headers->has('Strict-Transport-Security'));
    }

    public function test_hsts_emitted_when_flag_on(): void
    {
        config(['security.hsts' => true]);
        $res = $this->get('/up');

        $res->assertHeader('Strict-Transport-Security', 'max-age=63072000; includeSubDomains; preload');
    }

    public function test_auth_rate_limit_returns_429_with_machine_code(): void
    {
        foreach (range(1, 15) as $_) {
            $this->postJson('/api/v1/auth/login', ['email' => 'g@x.co', 'password' => 'secret']);
        }
        $last = $this->postJson('/api/v1/auth/login', ['email' => 'g@x.co', 'password' => 'secret']);

        $last->assertStatus(429);
        $this->assertArrayHasKey('code', $last->json() ?? []);
    }

    public function test_global_api_throttle_applies_to_non_login_routes(): void
    {
        // RED driver utk throttle:api global: turunkan limit api via config utk
        // membuktikan route non-login (setup/status, dalam grup v1) TERPASANG throttle.
        // Pre-change (tanpa throttle:api): semua 200, tak ada 429.
        config(['rate-limiting.limits.api' => 5]);

        $statuses = collect(range(1, 8))->map(fn () => $this->get('/api/v1/setup/status')->status());

        $this->assertTrue($statuses->contains(429), 'throttle:api global harus memicu 429 setelah melewati limit');
    }

    public function test_normal_api_burst_under_limit_is_not_throttled(): void
    {
        // Health /up di luar grup api.php -> tak kena throttle:api.
        $this->get('/up')->assertOk();

        // Burst di bawah 120/mnt utk route ber-throttle:api tak memicu 429.
        foreach (range(1, 5) as $_) {
            $this->get('/api/v1/setup/status')->assertOk();
        }
    }

    public function test_trust_proxies_disabled_by_default(): void
    {
        // Tanpa TRUSTED_PROXIES, X-Forwarded-For tak di-trust -> IP klien tetap
        // 127.0.0.1. Guard regresi: gagal bila trustProxies('*') dipasang tanpa gate.
        $res = $this->withHeader('X-Forwarded-For', '6.6.6.6')->get('/up');

        $res->assertOk();
        $this->assertSame('127.0.0.1', $this->app['request']->ip());
    }

    public function test_production_env_template_sets_secure_defaults(): void
    {
        $file = base_path('.env.production.example');
        $this->assertFileExists($file);
        $content = (string) file_get_contents($file);

        $this->assertStringContainsString('APP_ENV=production', $content);
        $this->assertStringContainsString('APP_DEBUG=false', $content);
        $this->assertStringContainsString('SESSION_SECURE_COOKIE=true', $content);
        $this->assertStringContainsString('TRUSTED_PROXIES=', $content);
        $ignoreRules = (string) file_get_contents(base_path('../../.gitignore'));
        $this->assertStringContainsString('!apps/server/.env.production.example', $ignoreRules);
    }

    public function test_security_doctor_fails_when_app_key_is_placeholder(): void
    {
        config([
            'app.env' => 'production',
            'app.debug' => false,
            'app.key' => 'base64:GANTI_DENGAN_KEY_PRODUKSI',
            'session.secure' => true,
            'security.hsts' => true,
            'security.trusted_proxies' => [],
        ]);

        $this->artisan('security:doctor')->assertExitCode(1);
    }

    public function test_security_doctor_fails_when_app_key_has_invalid_length(): void
    {
        config([
            'app.env' => 'production',
            'app.debug' => false,
            'app.key' => 'short-key',
            'session.secure' => true,
            'security.hsts' => true,
            'security.trusted_proxies' => [],
        ]);

        $this->artisan('security:doctor')->assertExitCode(1);
    }

    public function test_security_doctor_fails_when_trusting_all_proxies_in_production(): void
    {
        config([
            'app.env' => 'production',
            'app.debug' => false,
            'app.key' => 'base64:'.base64_encode(random_bytes(32)),
            'session.secure' => true,
            'security.hsts' => true,
            'security.trusted_proxies' => ['*'],
        ]);

        $this->artisan('security:doctor')->assertExitCode(1);
    }

    public function test_security_doctor_fails_outside_production(): void
    {
        config(['app.env' => 'local']);

        $this->artisan('security:doctor')->assertExitCode(1);
    }

    public function test_security_doctor_fails_when_debug_in_production(): void
    {
        config([
            'app.env' => 'production',
            'app.debug' => true,
            'app.key' => 'base64:'.base64_encode(random_bytes(32)),
            'session.secure' => false,
            'security.hsts' => false,
            'security.trusted_proxies' => [],
        ]);

        $this->artisan('security:doctor')->assertExitCode(1);
    }

    public function test_security_doctor_passes_when_production_flags_safe(): void
    {
        config([
            'app.env' => 'production',
            'app.debug' => false,
            'app.key' => 'base64:'.base64_encode(random_bytes(32)),
            'session.secure' => true,
            'security.hsts' => true,
            'security.trusted_proxies' => [],
        ]);

        $this->artisan('security:doctor')->assertExitCode(0);
    }
}
