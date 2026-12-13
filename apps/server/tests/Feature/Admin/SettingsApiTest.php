<?php

namespace Tests\Feature\Admin;

use Tests\Feature\ApiTestCase;

class SettingsApiTest extends ApiTestCase
{
    public function test_supervisor_can_read_and_update_the_policy(): void
    {
        [, $token] = $this->supervisorWithToken();

        $this->withToken($token)
            ->getJson('/api/v1/admin/settings')
            ->assertOk()
            ->assertJsonPath('data.device_binding_policy', 'replace');

        $this->withToken($token)
            ->putJson('/api/v1/admin/settings/device-binding-policy', ['value' => 'strict'])
            ->assertOk()
            ->assertJsonPath('data.device_binding_policy', 'strict');

        $this->assertDatabaseHas('app_settings', [
            'key' => 'device_binding_policy',
            'value' => 'strict',
        ]);
    }

    public function test_guard_cannot_read_settings(): void
    {
        [, $token] = $this->guardWithToken();

        $this->withToken($token)
            ->getJson('/api/v1/admin/settings')
            ->assertForbidden();
    }

    public function test_guard_cannot_update_settings(): void
    {
        [, $token] = $this->guardWithToken();

        $this->withToken($token)
            ->putJson('/api/v1/admin/settings/device-binding-policy', ['value' => 'multi'])
            ->assertForbidden();
    }

    public function test_building_name_overrides_round_trip(): void
    {
        [, $token] = $this->supervisorWithToken();

        $this->withToken($token)
            ->putJson('/api/v1/admin/settings/building-name-overrides', [
                'overrides' => ['STUDIO' => 'Studio Baru', 'GPO' => '  '],
            ])
            ->assertOk()
            ->assertJsonPath('data.building_name_overrides.STUDIO', 'Studio Baru')
            ->assertJsonMissingPath('data.building_name_overrides.GPO');

        $this->withToken($token)
            ->getJson('/api/v1/admin/settings')
            ->assertOk()
            ->assertJsonPath('data.building_name_overrides.STUDIO', 'Studio Baru');
    }

    public function test_building_name_overrides_reject_non_string_values(): void
    {
        [, $token] = $this->supervisorWithToken();

        $this->withToken($token)
            ->putJson('/api/v1/admin/settings/building-name-overrides', [
                'overrides' => ['STUDIO' => ['nested']],
            ])
            ->assertStatus(422);
    }

    public function test_invalid_value_is_rejected_and_not_stored(): void
    {
        [, $token] = $this->supervisorWithToken();

        $this->withToken($token)
            ->putJson('/api/v1/admin/settings/device-binding-policy', ['value' => 'nope'])
            ->assertStatus(422);

        $this->assertDatabaseMissing('app_settings', [
            'key' => 'device_binding_policy',
            'value' => 'nope',
        ]);
    }
}
