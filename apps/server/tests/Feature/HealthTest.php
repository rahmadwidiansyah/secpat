<?php

namespace Tests\Feature;

use Illuminate\Support\Facades\Storage;

class HealthTest extends ApiTestCase
{
    public function test_health_reports_ok_without_authentication(): void
    {
        $this->getJson('/api/v1/health')
            ->assertOk()
            ->assertJsonPath('status', 'ok')
            ->assertJsonPath('checks.database', 'ok')
            ->assertJsonPath('checks.storage', 'ok')
            ->assertJsonPath('checks.cache', 'ok')
            ->assertJsonStructure(['status', 'checks' => ['database', 'storage', 'cache'], 'time']);
    }

    public function test_health_reports_degraded_when_storage_is_unusable(): void
    {
        config(['filesystems.disks.local.root' => '/proc/1/definitely-not-writable']);
        Storage::forgetDisk('local');

        $this->getJson('/api/v1/health')
            ->assertStatus(503)
            ->assertJsonPath('status', 'degraded')
            ->assertJsonPath('checks.storage', 'fail');
    }
}
