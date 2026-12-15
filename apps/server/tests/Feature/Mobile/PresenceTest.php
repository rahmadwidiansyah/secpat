<?php

namespace Tests\Feature\Mobile;

use App\Models\GuardPresence;

class PresenceTest extends MobileTestCase
{
    public function test_guard_can_go_online_and_read_presence(): void
    {
        [$guard, $device, $token] = $this->guardWithDevice();

        $this->withToken($token)
            ->postJson('/api/v1/presence', [
                'status' => 'online',
                'latitude' => -7.039,
                'longitude' => 110.487,
            ])
            ->assertOk()
            ->assertJsonPath('data.status', 'online')
            ->assertJsonPath('data.online', true);

        $this->assertDatabaseHas('guard_presences', [
            'user_id' => $guard->id,
            'device_id' => $device->id,
            'status' => 'online',
        ]);

        $this->withToken($token)
            ->getJson('/api/v1/presence')
            ->assertOk()
            ->assertJsonPath('data.online', true);
    }

    public function test_going_offline_clears_the_heartbeat(): void
    {
        [$guard, , $token] = $this->guardWithDevice();

        $this->withToken($token)
            ->postJson('/api/v1/presence', ['status' => 'offline'])
            ->assertOk()
            ->assertJsonPath('data.online', false);

        $this->assertDatabaseHas('guard_presences', [
            'user_id' => $guard->id,
            'status' => 'offline',
            'last_seen_at' => null,
        ]);
    }

    public function test_duty_start_requires_on_duty_presence(): void
    {
        [$guard, $device, $token] = $this->guardWithDevice();
        $this->setPresence($guard, 'offline', $device);
        ['assignment' => $assignment] = $this->publishedAssignment($guard);

        $this->withToken($token)
            ->postJson('/api/v1/duty-sessions/start', ['assignment_id' => $assignment->id])
            ->assertStatus(403)
            ->assertJsonPath('code', 'GUARD_NOT_ON_DUTY');
    }

    public function test_stale_online_presence_does_not_count_as_on_duty(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        GuardPresence::query()->where('user_id', $guard->id)->update([
            'last_seen_at' => now()->subMinutes(GuardPresence::ONLINE_WINDOW_MINUTES + 1),
        ]);
        ['assignment' => $assignment] = $this->publishedAssignment($guard);

        $this->withToken($token)
            ->postJson('/api/v1/duty-sessions/start', ['assignment_id' => $assignment->id])
            ->assertStatus(403)
            ->assertJsonPath('code', 'GUARD_NOT_ON_DUTY');
    }

    public function test_supervisor_can_list_presences(): void
    {
        $this->guardWithDevice();
        [, $token] = $this->supervisorWithToken();

        $this->withToken($token)
            ->getJson('/api/v1/admin/presences')
            ->assertOk()
            ->assertJsonStructure(['data']);
    }

    public function test_on_duty_outside_the_office_area_is_rejected(): void
    {
        [, , $token] = $this->guardWithDevice();

        $this->withToken($token)
            ->postJson('/api/v1/presence', [
                'status' => 'online',
                'latitude' => -6.2,
                'longitude' => 106.8,
            ])
            ->assertStatus(422)
            ->assertJsonPath('code', 'OUTSIDE_OFFICE_AREA')
            ->assertJsonPath('data.radius_m', 300);
    }

    public function test_on_duty_requires_location_when_the_geofence_is_on(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        GuardPresence::query()->where('user_id', $guard->id)->delete();

        $this->withToken($token)
            ->postJson('/api/v1/presence', ['status' => 'online'])
            ->assertStatus(422)
            ->assertJsonPath('code', 'LOCATION_REQUIRED');
    }

    public function test_supervisor_can_disable_the_presence_geofence(): void
    {
        [, $token] = $this->supervisorWithToken();

        $this->withToken($token)
            ->putJson('/api/v1/admin/settings/presence-geofence', [
                'enabled' => false,
                'latitude' => -7.0394,
                'longitude' => 110.487,
                'radius_m' => 300,
            ])
            ->assertOk()
            ->assertJsonPath('data.presence_geofence.enabled', false);

        $this->assertDatabaseHas('audit_logs', [
            'action' => 'setting.presence_geofence_updated',
        ]);

        [$guard, , $guardToken] = $this->guardWithDevice();
        GuardPresence::query()->where('user_id', $guard->id)->delete();

        $this->withToken($guardToken)
            ->postJson('/api/v1/presence', ['status' => 'online'])
            ->assertOk()
            ->assertJsonPath('data.online', true);
    }

    public function test_heartbeat_keeps_the_last_known_location(): void
    {
        [$guard, , $token] = $this->guardWithDevice();

        $this->withToken($token)
            ->postJson('/api/v1/presence', [
                'status' => 'online',
                'latitude' => -7.0394,
                'longitude' => 110.487,
            ])
            ->assertOk();

        $this->withToken($token)
            ->postJson('/api/v1/presence', ['status' => 'online'])
            ->assertOk();

        $presence = GuardPresence::query()->where('user_id', $guard->id)->first();
        $this->assertNotNull($presence);
        $this->assertSame('online', $presence->status);
        $this->assertNotNull($presence->latitude);
    }
}
