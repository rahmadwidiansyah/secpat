<?php

namespace Tests\Feature\Mobile;

use App\Models\DutySession;
use App\Models\PatrolSession;

class DutySessionTest extends MobileTestCase
{
    public function test_guard_can_start_a_duty_session_for_their_published_assignment(): void
    {
        [$guard, $device, $token] = $this->guardWithDevice();
        ['assignment' => $assignment] = $this->publishedAssignment($guard);

        $response = $this->withToken($token)
            ->postJson('/api/v1/duty-sessions/start', [
                'assignment_id' => $assignment->id,
                'check_in_device_at' => now()->toIso8601String(),
                'start_location' => [
                    'latitude' => -6.2,
                    'longitude' => 106.8,
                    'accuracy_meters' => 12.5,
                ],
            ])
            ->assertCreated()
            ->assertJsonPath('data.status', 'active')
            ->assertJsonPath('data.assignment_id', $assignment->id)
            ->assertJsonPath('data.device_id', $device->id);

        $this->assertNotNull($response->json('data.check_in_server_at'));

        $this->assertDatabaseHas('duty_sessions', [
            'id' => $response->json('data.id'),
            'guard_user_id' => $guard->id,
            'assignment_id' => $assignment->id,
            'device_id' => $device->id,
            'status' => 'active',
        ]);
    }

    public function test_replayed_duty_start_returns_the_existing_session(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        ['assignment' => $assignment] = $this->publishedAssignment($guard);

        $first = $this->withToken($token)
            ->postJson('/api/v1/duty-sessions/start', ['assignment_id' => $assignment->id])
            ->assertCreated();

        $this->withToken($token)
            ->postJson('/api/v1/duty-sessions/start', ['assignment_id' => $assignment->id])
            ->assertOk()
            ->assertJsonPath('data.id', $first->json('data.id'));

        $this->assertDatabaseCount('duty_sessions', 1);
    }

    public function test_guard_cannot_start_a_second_active_duty_on_another_assignment(): void
    {
        [$guard, $device, $token] = $this->guardWithDevice();
        ['assignment' => $assignment] = $this->publishedAssignment($guard);
        ['assignment' => $other] = $this->publishedAssignment($guard, [
            'starts_at' => now()->addHours(6),
            'ends_at' => now()->addHours(10),
        ]);

        DutySession::create([
            'assignment_id' => $other->id,
            'guard_user_id' => $guard->id,
            'device_id' => $device->id,
            'check_in_server_at' => now(),
            'status' => 'active',
        ]);

        $this->withToken($token)
            ->postJson('/api/v1/duty-sessions/start', ['assignment_id' => $assignment->id])
            ->assertStatus(409)
            ->assertJsonPath('code', 'DUTY_SESSION_ALREADY_ACTIVE');
    }

    public function test_guard_cannot_start_another_guards_assignment(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        $otherGuard = $this->guardUser();
        ['assignment' => $assignment] = $this->publishedAssignment($otherGuard);

        $this->withToken($token)
            ->postJson('/api/v1/duty-sessions/start', ['assignment_id' => $assignment->id])
            ->assertStatus(403)
            ->assertJsonPath('code', 'ASSIGNMENT_NOT_OWNED');
    }

    public function test_duty_start_rejects_check_in_outside_the_allowed_window(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        ['assignment' => $assignment] = $this->publishedAssignment($guard, [
            'starts_at' => now()->subDays(2),
            'ends_at' => now()->subDays(1),
        ]);

        $this->withToken($token)
            ->postJson('/api/v1/duty-sessions/start', ['assignment_id' => $assignment->id])
            ->assertStatus(422)
            ->assertJsonPath('code', 'OUTSIDE_DUTY_WINDOW');
    }

    public function test_duty_start_requires_a_published_schedule(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        ['assignment' => $assignment] = $this->publishedAssignment($guard, [
            'schedule_status' => 'draft',
        ]);

        $this->withToken($token)
            ->postJson('/api/v1/duty-sessions/start', ['assignment_id' => $assignment->id])
            ->assertStatus(422)
            ->assertJsonPath('code', 'SCHEDULE_NOT_PUBLISHED');
    }

    public function test_duty_start_requires_a_bound_device_token(): void
    {
        [$guard, $token] = $this->guardWithToken();
        ['assignment' => $assignment] = $this->publishedAssignment($guard);

        $this->withToken($token)
            ->postJson('/api/v1/duty-sessions/start', ['assignment_id' => $assignment->id])
            ->assertStatus(403)
            ->assertJsonPath('code', 'DEVICE_NOT_BOUND');
    }

    public function test_guard_can_end_their_active_duty_session(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        ['assignment' => $assignment] = $this->publishedAssignment($guard);

        $started = $this->withToken($token)
            ->postJson('/api/v1/duty-sessions/start', ['assignment_id' => $assignment->id])
            ->assertCreated();

        $this->withToken($token)
            ->postJson("/api/v1/duty-sessions/{$started->json('data.id')}/end", [
                'check_out_device_at' => now()->toIso8601String(),
            ])
            ->assertOk()
            ->assertJsonPath('data.status', 'completed')
            ->assertJsonPath('data.check_out_server_at', fn ($value) => $value !== null);

        $this->assertDatabaseHas('schedule_assignments', [
            'id' => $assignment->id,
            'status' => 'completed',
        ]);
        $this->assertDatabaseHas('sync_changes', [
            'entity_type' => 'assignment',
            'entity_id' => $assignment->id,
        ]);
    }

    public function test_duty_start_after_checkout_is_rejected_as_completed(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        ['assignment' => $assignment] = $this->publishedAssignment($guard);

        $started = $this->withToken($token)
            ->postJson('/api/v1/duty-sessions/start', ['assignment_id' => $assignment->id])
            ->assertCreated();

        $this->withToken($token)
            ->postJson("/api/v1/duty-sessions/{$started->json('data.id')}/end")
            ->assertOk();

        $this->withToken($token)
            ->postJson('/api/v1/duty-sessions/start', ['assignment_id' => $assignment->id])
            ->assertStatus(422)
            ->assertJsonPath('code', 'ASSIGNMENT_ALREADY_COMPLETED');
    }

    public function test_duty_end_is_rejected_while_a_patrol_session_is_in_progress(): void
    {
        [$guard, $device, $token] = $this->guardWithDevice();
        ['assignment' => $assignment, 'route' => $route] = $this->publishedAssignment($guard);

        $duty = DutySession::create([
            'assignment_id' => $assignment->id,
            'guard_user_id' => $guard->id,
            'device_id' => $device->id,
            'check_in_server_at' => now(),
            'status' => 'active',
        ]);

        PatrolSession::create([
            'duty_session_id' => $duty->id,
            'guard_user_id' => $guard->id,
            'assignment_id' => $assignment->id,
            'route_id' => $route->id,
            'route_version_snapshot' => $route->version,
            'run_number' => 1,
            'sequence_mode_snapshot' => 'fixed',
            'started_at_server' => now(),
            'status' => 'in_progress',
        ]);

        $this->withToken($token)
            ->postJson("/api/v1/duty-sessions/{$duty->id}/end")
            ->assertStatus(409)
            ->assertJsonPath('code', 'PATROL_SESSION_IN_PROGRESS');
    }

    public function test_guard_cannot_end_another_guards_duty_session(): void
    {
        [$guard, $device, $token] = $this->guardWithDevice();
        $otherGuard = $this->guardUser();
        ['assignment' => $assignment] = $this->publishedAssignment($otherGuard);

        $duty = DutySession::create([
            'assignment_id' => $assignment->id,
            'guard_user_id' => $otherGuard->id,
            'device_id' => $device->id,
            'check_in_server_at' => now(),
            'status' => 'active',
        ]);

        $this->withToken($token)
            ->postJson("/api/v1/duty-sessions/{$duty->id}/end")
            ->assertStatus(403)
            ->assertJsonPath('code', 'DUTY_SESSION_NOT_OWNED');
    }
}
