<?php

namespace Tests\Feature\Auth;

use App\Enums\DeviceBindingPolicy;
use App\Models\AppSetting;
use App\Models\Device;
use App\Models\User;
use Tests\Feature\ApiTestCase;

class DeviceBindingPolicyTest extends ApiTestCase
{
    private function activeDevice(User $guard, string $uuid): Device
    {
        return Device::create([
            'user_id' => $guard->id,
            'device_uuid' => $uuid,
            'device_name' => 'Perangkat lama',
            'status' => 'active',
            'registered_at' => now(),
        ]);
    }

    /** @return array<string, mixed> */
    private function loginPayload(User $guard, string $uuid): array
    {
        return [
            'login' => $guard->username,
            'password' => 'password',
            'device' => [
                'device_uuid' => $uuid,
                'device_name' => 'Perangkat baru',
            ],
        ];
    }

    public function test_same_phone_logging_in_as_another_guard_rebinds_instead_of_crashing(): void
    {
        AppSetting::setDeviceBindingPolicy(DeviceBindingPolicy::Replace);
        $guardA = $this->guardUser();
        $guardB = $this->guardUser();
        $uuid = '33333333-3333-4333-8333-333333333333';
        $this->activeDevice($guardA, $uuid);

        $this->postJson('/api/v1/auth/login', $this->loginPayload($guardB, $uuid))
            ->assertOk();

        $this->assertDatabaseHas('devices', [
            'device_uuid' => $uuid,
            'user_id' => $guardB->id,
            'status' => 'active',
        ]);
        $this->assertDatabaseCount('devices', 1);
    }

    public function test_strict_rejects_a_second_device(): void
    {
        AppSetting::setDeviceBindingPolicy(DeviceBindingPolicy::Strict);
        $guard = $this->guardUser();
        $this->activeDevice($guard, '11111111-1111-4111-8111-111111111111');

        $this->postJson('/api/v1/auth/login', $this->loginPayload($guard, '22222222-2222-4222-8222-222222222222'))
            ->assertStatus(409)
            ->assertJsonPath('code', 'DEVICE_ALREADY_BOUND');
    }

    public function test_replace_revokes_the_old_device_and_lets_the_new_one_in(): void
    {
        AppSetting::setDeviceBindingPolicy(DeviceBindingPolicy::Replace);
        $guard = $this->guardUser();
        $old = $this->activeDevice($guard, '11111111-1111-4111-8111-111111111111');

        $this->postJson('/api/v1/auth/login', $this->loginPayload($guard, '22222222-2222-4222-8222-222222222222'))
            ->assertOk();

        $this->assertDatabaseHas('devices', ['id' => $old->id, 'status' => 'revoked']);
        $this->assertSame(
            1,
            Device::where('user_id', $guard->id)->where('status', 'active')->count(),
        );
    }

    public function test_multi_allows_two_active_devices(): void
    {
        AppSetting::setDeviceBindingPolicy(DeviceBindingPolicy::Multi);
        $guard = $this->guardUser();
        $this->activeDevice($guard, '11111111-1111-4111-8111-111111111111');

        $this->postJson('/api/v1/auth/login', $this->loginPayload($guard, '22222222-2222-4222-8222-222222222222'))
            ->assertOk();

        $this->assertSame(
            2,
            Device::where('user_id', $guard->id)->where('status', 'active')->count(),
        );
    }

    public function test_revoked_device_token_cannot_call_mobile_api(): void
    {
        AppSetting::setDeviceBindingPolicy(DeviceBindingPolicy::Replace);
        $guard = $this->guardUser();

        $first = $this->postJson('/api/v1/auth/login', $this->loginPayload($guard, '11111111-1111-4111-8111-111111111111'))
            ->assertOk()
            ->json('token');

        $this->postJson('/api/v1/auth/login', $this->loginPayload($guard, '22222222-2222-4222-8222-222222222222'))
            ->assertOk();

        $this->withToken($first)
            ->getJson('/api/v1/auth/me')
            ->assertStatus(401)
            ->assertJsonPath('message', 'DEVICE_REVOKED');
    }

    public function test_register_endpoint_uses_the_same_policy(): void
    {
        AppSetting::setDeviceBindingPolicy(DeviceBindingPolicy::Replace);
        $guard = $this->guardUser();
        $old = $this->activeDevice($guard, '11111111-1111-4111-8111-111111111111');
        $token = $this->tokenFor($guard, ['role:guard']);

        $this->withToken($token)->postJson('/api/v1/devices/register', [
            'device_uuid' => '22222222-2222-4222-8222-222222222222',
            'device_name' => 'Perangkat baru',
        ])
            ->assertCreated()
            ->assertJsonPath('meta.replaced_device_ids', [$old->id]);
    }
}
