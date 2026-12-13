<?php

namespace Tests\Feature\Auth;

use Illuminate\Foundation\Http\Middleware\ValidateCsrfToken;
use Tests\Feature\ApiTestCase;

class SessionLogoutTest extends ApiTestCase
{
    public function test_supervisor_can_logout_from_the_dashboard_session_flow(): void
    {
        $user = $this->supervisor([
            'username' => 'web-supervisor',
            'password' => 'secret-password',
        ]);

        $this->withoutMiddleware(ValidateCsrfToken::class);

        $this->postJson('/api/v1/auth/session-login', [
            'login' => 'web-supervisor',
            'password' => 'secret-password',
        ])->assertOk();

        $this->postJson('/api/v1/auth/logout')->assertOk();

        // Sanctum's request guard caches the resolved user for the app lifetime.
        $this->app['auth']->forgetGuards();

        $this->assertGuest('web');
        $this->getJson('/api/v1/admin/guards')->assertUnauthorized();
    }

    public function test_token_logout_revokes_the_current_token_only(): void
    {
        [$user, $token] = $this->supervisorWithToken();
        $user->createToken('other-device', ['role:supervisor']);

        $this->withToken($token)->postJson('/api/v1/auth/logout')->assertOk();

        $this->assertDatabaseCount('personal_access_tokens', 1);
        $this->assertDatabaseHas('personal_access_tokens', ['name' => 'other-device']);
        $this->assertDatabaseMissing('personal_access_tokens', ['name' => 'test']);
    }
}
