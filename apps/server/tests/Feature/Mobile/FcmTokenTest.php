<?php

namespace Tests\Feature\Mobile;

use App\Services\DeviceBinder;

class FcmTokenTest extends MobileTestCase
{
    public function test_fcm_token_registers_native_urgent_push_capability(): void
    {
        [, $device, $token] = $this->guardWithDevice();

        $this->withToken($token)
            ->postJson('/api/v1/devices/fcm-token', [
                'device_uuid' => $device->device_uuid,
                'fcm_token' => 'fresh-token',
                'supports_native_urgent_push' => true,
            ])
            ->assertOk()
            ->assertJsonPath('message', 'FCM token updated.');

        $device->refresh();
        $this->assertSame('fresh-token', $device->fcm_token);
        $this->assertTrue($device->supports_native_urgent_push);

        // Klien lama yang tidak mengirim flag tidak boleh menurunkan kapabilitas.
        $this->withToken($token)
            ->postJson('/api/v1/devices/fcm-token', [
                'device_uuid' => $device->device_uuid,
                'fcm_token' => 'old-client-token',
            ])
            ->assertOk();

        $device->refresh();
        $this->assertSame('old-client-token', $device->fcm_token);
        $this->assertTrue($device->supports_native_urgent_push);
    }

    public function test_device_rebind_clears_native_capability_until_token_upload_opts_in_again(): void
    {
        [$user, $device] = $this->guardWithDevice();
        $device->forceFill([
            'fcm_token' => 'tok',
            'supports_native_urgent_push' => true,
        ])->save();

        app(DeviceBinder::class)->bind($user, [
            'device_uuid' => $device->device_uuid,
            'device_name' => $device->device_name,
            'platform' => 'android',
        ]);

        $this->assertFalse($device->refresh()->supports_native_urgent_push);
    }
}
