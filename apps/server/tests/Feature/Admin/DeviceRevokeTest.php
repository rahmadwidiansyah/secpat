<?php

namespace Tests\Feature\Admin;

use App\Models\Device;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Tests\Feature\ApiTestCase;

class DeviceRevokeTest extends ApiTestCase
{
    /** @return array{0: string, 1: string} */
    private function boundDevice(string $username): array
    {
        [, $supervisorToken] = $this->supervisorWithToken();

        $this->withToken($supervisorToken)->postJson('/api/v1/admin/guards', [
            'name' => 'Satpam Revoke',
            'username' => $username,
            'password' => 'guard-password',
            'password_confirmation' => 'guard-password',
            'employee_number' => 'EMP-'.Str::upper(Str::random(6)),
        ])->assertCreated();

        $login = $this->postJson('/api/v1/auth/login', [
            'login' => $username,
            'password' => 'guard-password',
            'device' => [
                'device_uuid' => (string) Str::uuid(),
                'device_name' => 'Revoke Test',
                'platform' => 'android',
                'app_version' => '9.9.9',
            ],
        ])->assertOk();

        return [$supervisorToken, $login->json('device.id')];
    }

    public function test_revoke_requires_a_reason(): void
    {
        [$supervisorToken, $deviceId] = $this->boundDevice('satpam-no-reason');

        $this->withToken($supervisorToken)
            ->deleteJson("/api/v1/admin/devices/{$deviceId}")
            ->assertStatus(422)
            ->assertJsonValidationErrors('reason');

        $this->assertDatabaseHas('devices', [
            'id' => $deviceId,
            'status' => 'active',
        ]);
    }

    public function test_revoke_persists_reason_and_revokes_device_sessions(): void
    {
        [$supervisorToken, $deviceId] = $this->boundDevice('satpam-with-reason');

        DB::table('device_sessions')->insert([
            'id' => (string) Str::uuid(),
            'device_id' => $deviceId,
            'user_id' => Device::findOrFail($deviceId)->user_id,
            'lease_id' => (string) Str::uuid(),
            'issued_at' => now(),
            'expires_at' => now()->addHour(),
            'created_at' => now(),
            'updated_at' => now(),
        ]);

        $this->withToken($supervisorToken)
            ->deleteJson("/api/v1/admin/devices/{$deviceId}", ['reason' => 'Perangkat hilang'])
            ->assertOk();

        $this->assertDatabaseHas('devices', [
            'id' => $deviceId,
            'status' => 'revoked',
            'revocation_reason' => 'Perangkat hilang',
        ]);
        $this->assertNotNull(
            DB::table('device_sessions')->where('device_id', $deviceId)->value('revoked_at'),
        );
    }

    public function test_guard_can_be_deactivated_without_deleting_history_and_access_is_revoked(): void
    {
        [$supervisorToken, $deviceId] = $this->boundDevice('satpam-deactivate');
        $guardId = Device::findOrFail($deviceId)->user_id;
        $guardToken = $this->postJson('/api/v1/auth/login', [
            'login' => 'satpam-deactivate',
            'password' => 'guard-password',
        ])->assertOk()->json('token');

        $this->withToken($supervisorToken)
            ->patchJson("/api/v1/admin/guards/{$guardId}", ['status' => 'inactive'])
            ->assertOk()
            ->assertJsonPath('data.status', 'inactive');

        $this->assertDatabaseHas('users', ['id' => $guardId, 'status' => 'inactive']);
        $this->assertDatabaseHas('devices', ['id' => $deviceId, 'status' => 'revoked']);
        $this->withToken($guardToken)->getJson('/api/v1/auth/me')->assertUnauthorized();
    }
}
