<?php

namespace Tests\Feature\Auth;

use App\Models\User;
use Illuminate\Foundation\Http\Middleware\ValidateCsrfToken;
use Tests\Feature\ApiTestCase;

class SetupTest extends ApiTestCase
{
    public function test_status_reports_setup_required_on_empty_database(): void
    {
        $this->getJson('/api/v1/setup/status')
            ->assertOk()
            ->assertJson(['requires_setup' => true]);
    }

    public function test_setup_creates_the_first_supervisor_only_once(): void
    {
        $this->postJson('/api/v1/setup', [
            'name' => 'Supervisor Utama',
            'username' => 'supervisor',
            'email' => 'supervisor@example.test',
            'phone' => '08123456789',
            'password' => 'secret-password',
            'password_confirmation' => 'secret-password',
        ])
            ->assertCreated()
            ->assertJsonPath('user.role', 'supervisor')
            ->assertJsonStructure(['token']);

        $this->assertDatabaseHas('users', [
            'username' => 'supervisor',
            'role' => 'supervisor',
        ]);

        $this->getJson('/api/v1/setup/status')
            ->assertOk()
            ->assertJson(['requires_setup' => false]);

        $this->postJson('/api/v1/setup', [
            'name' => 'Second Supervisor',
            'username' => 'supervisor2',
            'password' => 'another-secret',
            'password_confirmation' => 'another-secret',
        ])->assertStatus(423);
    }

    public function test_supervisor_can_login_with_username_and_token_works(): void
    {
        $this->postJson('/api/v1/setup', [
            'name' => 'Supervisor',
            'username' => 'supervisor',
            'password' => 'secret-password',
            'password_confirmation' => 'secret-password',
        ])->assertCreated();

        $login = $this->postJson('/api/v1/auth/login', [
            'login' => 'supervisor',
            'password' => 'secret-password',
        ])->assertOk()->assertJsonStructure(['token']);

        $this->withToken($login->json('token'))
            ->getJson('/api/v1/auth/me')
            ->assertOk()
            ->assertJsonPath('data.username', 'supervisor');
    }

    public function test_suspended_user_cannot_login(): void
    {
        $guard = User::factory()->create([
            'username' => 'suspended-guard',
            'password' => 'secret-password',
            'status' => 'suspended',
        ]);

        $this->postJson('/api/v1/auth/login', [
            'login' => $guard->username,
            'password' => 'secret-password',
        ])
            ->assertStatus(403)
            ->assertJsonPath('code', 'ACCOUNT_INACTIVE');
    }

    public function test_invalid_credentials_are_rejected(): void
    {
        $this->postJson('/api/v1/auth/login', [
            'login' => 'nobody',
            'password' => 'wrong-password',
        ])
            ->assertStatus(401)
            ->assertJsonPath('code', 'INVALID_CREDENTIALS');
    }

    public function test_supervisor_can_login_through_the_dashboard_session_flow(): void
    {
        $user = $this->supervisor([
            'username' => 'web-supervisor',
            'password' => 'secret-password',
        ]);

        $this->withoutMiddleware(ValidateCsrfToken::class);

        $this->postJson('/api/v1/auth/session-login', [
            'login' => 'web-supervisor',
            'password' => 'secret-password',
        ])
            ->assertOk()
            ->assertJsonPath('user.username', 'web-supervisor');

        $this->assertAuthenticatedAs($user, 'web');
    }
}
