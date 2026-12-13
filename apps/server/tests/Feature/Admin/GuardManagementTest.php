<?php

namespace Tests\Feature\Admin;

use App\Models\Device;
use Illuminate\Support\Facades\Auth;
use Tests\Feature\ApiTestCase;

class GuardManagementTest extends ApiTestCase
{
    public function test_supervisor_can_create_a_guard_and_guard_can_login(): void
    {
        [, $token] = $this->supervisorWithToken();

        $this->withToken($token)->postJson('/api/v1/admin/guards', [
            'name' => 'Satpam Satu',
            'username' => 'satpam1',
            'email' => 'satpam1@example.test',
            'password' => 'guard-password',
            'password_confirmation' => 'guard-password',
            'employee_number' => 'EMP-001',
        ])
            ->assertCreated()
            ->assertJsonPath('data.username', 'satpam1')
            ->assertJsonPath('data.role', 'guard')
            ->assertJsonPath('data.guard_profile.employee_number', 'EMP-001');

        $this->postJson('/api/v1/auth/login', [
            'login' => 'satpam1',
            'password' => 'guard-password',
        ])->assertOk()->assertJsonStructure(['token']);
    }

    public function test_guard_cannot_access_admin_endpoints(): void
    {
        [, $guardToken] = $this->guardWithToken();

        $this->withToken($guardToken)
            ->getJson('/api/v1/admin/guards')
            ->assertStatus(403);
    }

    public function test_password_reset_revokes_existing_tokens_and_old_password(): void
    {
        [, $supervisorToken] = $this->supervisorWithToken();

        $created = $this->withToken($supervisorToken)->postJson('/api/v1/admin/guards', [
            'name' => 'Satpam Dua',
            'username' => 'satpam2',
            'password' => 'old-password',
            'password_confirmation' => 'old-password',
            'employee_number' => 'EMP-002',
        ])->assertCreated();

        $guardId = $created->json('data.id');

        $login = $this->postJson('/api/v1/auth/login', [
            'login' => 'satpam2',
            'password' => 'old-password',
        ])->assertOk();

        $guardToken = $login->json('token');

        $this->withToken($supervisorToken)
            ->postJson("/api/v1/admin/guards/{$guardId}/reset-password", [
                'password' => 'new-password',
                'password_confirmation' => 'new-password',
            ])
            ->assertOk();

        Auth::forgetGuards();

        $this->withToken($guardToken)
            ->getJson('/api/v1/auth/me')
            ->assertStatus(401);

        $this->postJson('/api/v1/auth/login', [
            'login' => 'satpam2',
            'password' => 'old-password',
        ])->assertStatus(401);

        $this->postJson('/api/v1/auth/login', [
            'login' => 'satpam2',
            'password' => 'new-password',
        ])->assertOk();
    }

    public function test_device_revocation_invalidates_bound_token(): void
    {
        [, $supervisorToken] = $this->supervisorWithToken();

        $this->withToken($supervisorToken)->postJson('/api/v1/admin/guards', [
            'name' => 'Satpam Tiga',
            'username' => 'satpam3',
            'password' => 'guard-password',
            'password_confirmation' => 'guard-password',
            'employee_number' => 'EMP-003',
        ])->assertCreated();

        $login = $this->postJson('/api/v1/auth/login', [
            'login' => 'satpam3',
            'password' => 'guard-password',
            'device' => [
                'device_uuid' => '9f0f8f31-6d64-4a41-b235-6f58c13f42d2',
                'device_name' => 'Pixel Test',
                'platform' => 'android',
            ],
        ])->assertOk()->assertJsonPath('device.status', 'active');

        $deviceId = $login->json('device.id');
        $guardToken = $login->json('token');

        $this->assertDatabaseHas('devices', [
            'id' => $deviceId,
            'status' => 'active',
        ]);

        $this->withToken($supervisorToken)
            ->deleteJson("/api/v1/admin/devices/{$deviceId}", ['reason' => 'lost'])
            ->assertOk();

        Auth::forgetGuards();

        $this->withToken($guardToken)
            ->getJson('/api/v1/auth/me')
            ->assertStatus(401)
            ->assertJsonPath('message', 'DEVICE_REVOKED');

        $this->assertDatabaseHas('devices', [
            'id' => $deviceId,
            'status' => 'revoked',
        ]);
    }

    public function test_guard_deactivation_revokes_tokens_and_devices_without_deleting_history(): void
    {
        [, $supervisorToken] = $this->supervisorWithToken();
        $guard = $this->guardUser(['username' => 'inactive-guard']);
        $device = Device::create([
            'user_id' => $guard->id,
            'device_uuid' => (string) \Illuminate\Support\Str::uuid(),
            'device_name' => 'Inactive test device',
            'status' => 'active',
            'registered_at' => now(),
        ]);
        $guardToken = $this->tokenFor($guard, ['role:guard', 'device:'.$device->id]);

        $this->withToken($supervisorToken)
            ->patchJson("/api/v1/admin/guards/{$guard->id}", ['status' => 'inactive'])
            ->assertOk()
            ->assertJsonPath('data.status', 'inactive');

        $this->assertDatabaseHas('users', ['id' => $guard->id, 'status' => 'inactive']);
        $this->assertDatabaseHas('devices', ['id' => $device->id, 'status' => 'revoked']);
        $this->withToken($guardToken)->getJson('/api/v1/auth/me')->assertUnauthorized();
    }

    public function test_only_one_active_device_per_guard_in_strict_mode(): void
    {
        \App\Models\AppSetting::setDeviceBindingPolicy(\App\Enums\DeviceBindingPolicy::Strict);
        $guard = $this->guardUser();

        Device::create([
            'user_id' => $guard->id,
            'device_uuid' => '11111111-1111-4111-8111-111111111111',
            'device_name' => 'First',
            'status' => 'active',
            'registered_at' => now(),
        ]);

        $this->postJson('/api/v1/auth/login', [
            'login' => $guard->username,
            'password' => 'password',
            'device' => [
                'device_uuid' => '22222222-2222-4222-8222-222222222222',
                'device_name' => 'Second',
            ],
        ])
            ->assertStatus(409)
            ->assertJsonPath('code', 'DEVICE_ALREADY_BOUND');
    }
}
