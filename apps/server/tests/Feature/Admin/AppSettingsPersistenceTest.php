<?php

namespace Tests\Feature\Admin;

use App\Enums\DeviceBindingPolicy;
use App\Models\AppSetting;
use Tests\Feature\ApiTestCase;

class AppSettingsPersistenceTest extends ApiTestCase
{
    public function test_missing_or_invalid_setting_defaults_to_replace(): void
    {
        $this->assertSame(DeviceBindingPolicy::Replace, AppSetting::deviceBindingPolicy());

        AppSetting::query()->create([
            'key' => AppSetting::DEVICE_BINDING_POLICY,
            'value' => 'nonsense',
        ]);

        $this->assertSame(DeviceBindingPolicy::Replace, AppSetting::deviceBindingPolicy());
    }

    public function test_policy_round_trips_and_records_actor(): void
    {
        $supervisor = $this->supervisor();

        AppSetting::setDeviceBindingPolicy(DeviceBindingPolicy::Multi, $supervisor);

        $this->assertSame(DeviceBindingPolicy::Multi, AppSetting::deviceBindingPolicy());
        $this->assertDatabaseHas('app_settings', [
            'key' => AppSetting::DEVICE_BINDING_POLICY,
            'value' => 'multi',
            'updated_by_user_id' => $supervisor->id,
        ]);
    }
}
