<?php

namespace Tests\Feature\Security;

use App\Jobs\DispatchUrgentIncidentPush;
use Illuminate\Support\Facades\Queue;
use Tests\Feature\Mobile\MobileTestCase;

class RateLimitIsolationTest extends MobileTestCase
{
    public function test_api_rate_limit_isolated_per_user(): void
    {
        config()->set('rate-limiting.limits.api', 2);

        [, $tokenA] = $this->guardWithToken();
        [, $tokenB] = $this->guardWithToken();

        $this->withToken($tokenA)->getJson('/api/v1/auth/me')->assertOk();
        $this->withToken($tokenA)->getJson('/api/v1/auth/me')->assertOk();
        $this->withToken($tokenA)->getJson('/api/v1/auth/me')->assertStatus(429);

        $this->withToken($tokenB)->getJson('/api/v1/auth/me')->assertOk();
    }

    public function test_auth_rate_limit_is_isolated_per_username(): void
    {
        config()->set('rate-limiting.limits.api', 100);
        config()->set('rate-limiting.limits.auth', 2);

        $this->guardUser(['username' => 'guard-a', 'password' => 'password123']);
        $this->guardUser(['username' => 'guard-b', 'password' => 'password123']);

        $this->postJson('/api/v1/auth/login', ['login' => 'guard-a', 'password' => 'wrong-password'])
            ->assertStatus(401);
        $this->postJson('/api/v1/auth/login', ['login' => 'guard-a', 'password' => 'wrong-password'])
            ->assertStatus(401);
        $this->postJson('/api/v1/auth/login', ['login' => 'guard-a', 'password' => 'wrong-password'])
            ->assertStatus(429);

        // Different username from same IP must not be blocked.
        $this->postJson('/api/v1/auth/login', ['login' => 'guard-b', 'password' => 'wrong-password'])
            ->assertStatus(401);
    }

    public function test_sos_uses_its_own_limiter_and_is_not_blocked_by_api_quota(): void
    {
        config()->set('rate-limiting.limits.api', 1);
        config()->set('rate-limiting.limits.sos', 10);
        config()->set('rate-limiting.limits.sos_ip', 100);

        Queue::fake();

        [, , $token] = $this->guardWithDevice();

        // Exhaust the API quota for this token.
        $this->withToken($token)->getJson('/api/v1/auth/me')->assertOk();
        $this->withToken($token)->getJson('/api/v1/auth/me')->assertStatus(429);

        // SOS has its own limiter and is excluded from throttle:api.
        $this->withToken($token)
            ->postJson('/api/v1/sos', ['note' => 'Butuh bantuan'])
            ->assertCreated();

        Queue::assertPushed(DispatchUrgentIncidentPush::class);
    }

    public function test_random_bearer_tokens_from_same_ip_are_limited_by_ip(): void
    {
        config()->set('rate-limiting.limits.api', 100);
        config()->set('rate-limiting.limits.api_ip', 2);

        // Token berbeda-beda dari IP yang sama: limit per-token tidak kena, limit per-IP harus kena.
        $this->withToken('random-token-a')->getJson('/api/v1/auth/me')->assertStatus(401);
        $this->withToken('random-token-b')->getJson('/api/v1/auth/me')->assertStatus(401);
        $this->withToken('random-token-c')->getJson('/api/v1/auth/me')->assertStatus(429);
    }

    public function test_many_usernames_from_same_ip_are_limited_by_ip(): void
    {
        config()->set('rate-limiting.limits.api', 100);
        config()->set('rate-limiting.limits.auth', 100);
        config()->set('rate-limiting.limits.auth_ip', 2);

        // Username berbeda-beda dari IP yang sama: limit per-username+IP tidak kena, limit per-IP harus kena.
        $this->postJson('/api/v1/auth/login', ['login' => 'user-a', 'password' => 'wrong-password'])
            ->assertStatus(401);
        $this->postJson('/api/v1/auth/login', ['login' => 'user-b', 'password' => 'wrong-password'])
            ->assertStatus(401);
        $this->postJson('/api/v1/auth/login', ['login' => 'user-c', 'password' => 'wrong-password'])
            ->assertStatus(429);
    }
}
