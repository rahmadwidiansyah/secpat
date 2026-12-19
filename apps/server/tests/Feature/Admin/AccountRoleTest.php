<?php

namespace Tests\Feature\Admin;

use Tests\Feature\ApiTestCase;

class AccountRoleTest extends ApiTestCase
{
    public function test_supervisor_can_create_and_list_admin_and_security_accounts(): void
    {
        [, $token] = $this->supervisorWithToken();

        $admin = $this->withToken($token)->postJson('/api/v1/admin/guards', [
            'name' => 'Admin Satu',
            'username' => 'admin-satu',
            'email' => 'admin-satu@example.test',
            'password' => 'admin-password',
            'password_confirmation' => 'admin-password',
            'employee_number' => 'ADM-001',
            'role' => 'supervisor',
        ])
            ->assertCreated()
            ->assertJsonPath('data.username', 'admin-satu')
            ->assertJsonPath('data.role', 'supervisor')
            ->assertJsonPath('data.guard_profile.employee_number', 'ADM-001');

        $security = $this->withToken($token)->postJson('/api/v1/admin/guards', [
            'name' => 'Security Satu',
            'username' => 'security-satu',
            'email' => 'security-satu@example.test',
            'password' => 'security-password',
            'password_confirmation' => 'security-password',
            'employee_number' => 'SEC-001',
            'role' => 'guard',
        ])
            ->assertCreated()
            ->assertJsonPath('data.username', 'security-satu')
            ->assertJsonPath('data.role', 'guard')
            ->assertJsonPath('data.guard_profile.employee_number', 'SEC-001');

        $ids = array_column(
            $this->withToken($token)->getJson('/api/v1/admin/guards')->assertOk()->json('data'),
            'id',
        );

        $this->assertContains($admin->json('data.id'), $ids);
        $this->assertContains($security->json('data.id'), $ids);

        $this->withToken($token)
            ->patchJson("/api/v1/admin/guards/{$security->json('data.id')}", ['role' => 'supervisor'])
            ->assertOk()
            ->assertJsonPath('data.role', 'supervisor');
    }

    public function test_role_must_be_a_known_account_role(): void
    {
        [, $token] = $this->supervisorWithToken();

        $this->withToken($token)->postJson('/api/v1/admin/guards', [
            'name' => 'Unknown Role',
            'username' => 'unknown-role',
            'password' => 'secret-password',
            'password_confirmation' => 'secret-password',
            'employee_number' => 'UNK-001',
            'role' => 'owner',
        ])->assertStatus(422)->assertJsonValidationErrors('role');
    }
}
