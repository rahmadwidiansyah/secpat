<?php

namespace Tests\Feature\Auth;

use Illuminate\Foundation\Http\Middleware\ValidateCsrfToken;
use Tests\Feature\ApiTestCase;

class SessionRoleGateTest extends ApiTestCase
{
    public function test_admin_account_can_login_through_dashboard_session_flow(): void
    {
        $admin = $this->supervisor([
            'username' => 'web-admin',
            'password' => 'secret-password',
        ]);

        $this->withoutMiddleware(ValidateCsrfToken::class);

        $this->postJson('/api/v1/auth/session-login', [
            'login' => 'web-admin',
            'password' => 'secret-password',
        ])
            ->assertOk()
            ->assertJsonPath('user.username', 'web-admin')
            ->assertJsonPath('user.role', 'supervisor');

        $this->assertAuthenticatedAs($admin, 'web');
    }

    public function test_security_account_cannot_login_through_dashboard_session_flow(): void
    {
        $security = $this->guardUser([
            'username' => 'web-security',
            'password' => 'secret-password',
        ]);

        $this->withoutMiddleware(ValidateCsrfToken::class);

        $this->postJson('/api/v1/auth/session-login', [
            'login' => 'web-security',
            'password' => 'secret-password',
        ])
            ->assertStatus(403)
            ->assertJsonPath('code', 'WEB_ADMIN_ONLY');

        $this->assertGuest('web');
        $this->assertDatabaseMissing('audit_logs', [
            'actor_user_id' => $security->id,
            'action' => 'auth.session_login',
        ]);
    }
}
