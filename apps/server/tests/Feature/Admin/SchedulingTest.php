<?php

namespace Tests\Feature\Admin;

use App\Models\Building;
use App\Models\Checkpoint;
use App\Models\Device;
use App\Models\DutySession;
use App\Models\PatrolRoute;
use App\Models\Zone;
use Carbon\CarbonImmutable;
use Illuminate\Support\Str;
use Tests\Feature\ApiTestCase;

class SchedulingTest extends ApiTestCase
{
    public function test_schedule_windows_are_derived_from_shift_including_midnight_crossing(): void
    {
        [, $token] = $this->supervisorWithToken();

        $shift = $this->withToken($token)->postJson('/api/v1/admin/shifts', [
            'code' => 'MALAM',
            'name' => 'Shift Malam',
            'starts_at' => '22:00',
            'ends_at' => '06:00',
            'crosses_midnight' => true,
        ])->assertCreated();

        $schedule = $this->withToken($token)->postJson('/api/v1/admin/schedules', [
            'shift_id' => $shift->json('data.id'),
            'duty_date' => '2026-12-10',
        ])->assertCreated();

        $startsAt = CarbonImmutable::parse($schedule->json('data.starts_at'));
        $endsAt = CarbonImmutable::parse($schedule->json('data.ends_at'));

        $this->assertSame('2026-12-10', $startsAt->toDateString());
        $this->assertSame('2026-12-11', $endsAt->toDateString());
        $this->assertTrue($endsAt->greaterThan($startsAt));
    }

    public function test_overlapping_assignments_for_the_same_guard_are_rejected(): void
    {
        [$supervisor, $token] = $this->supervisorWithToken();
        $guard = $this->guardUser();
        $route = $this->route($supervisor->id);

        $shiftId = $this->withToken($token)->postJson('/api/v1/admin/shifts', [
            'code' => 'PAGI',
            'name' => 'Shift Pagi',
            'starts_at' => '08:00',
            'ends_at' => '16:00',
        ])->assertCreated()->json('data.id');

        $firstScheduleId = $this->createSchedule($token, $shiftId, '2026-12-10');

        $first = $this->withToken($token)->postJson('/api/v1/admin/assignments', [
            'schedule_id' => $firstScheduleId,
            'guard_user_id' => $guard->id,
            'route_id' => $route->id,
        ])->assertCreated();

        $secondScheduleId = $this->createSchedule($token, $shiftId, '2026-12-10');

        $this->withToken($token)->postJson('/api/v1/admin/assignments', [
            'schedule_id' => $secondScheduleId,
            'guard_user_id' => $guard->id,
            'route_id' => $route->id,
        ])
            ->assertStatus(422)
            ->assertJsonPath('code', 'GUARD_SCHEDULE_OVERLAP');

        $this->withToken($token)
            ->deleteJson("/api/v1/admin/assignments/{$first->json('data.id')}")
            ->assertOk();

        $thirdScheduleId = $this->createSchedule($token, $shiftId, '2026-12-10');

        $this->withToken($token)->postJson('/api/v1/admin/assignments', [
            'schedule_id' => $thirdScheduleId,
            'guard_user_id' => $guard->id,
            'route_id' => $route->id,
        ])->assertCreated();
    }

    public function test_assignment_on_a_different_day_is_allowed(): void
    {
        [$supervisor, $token] = $this->supervisorWithToken();
        $guard = $this->guardUser();
        $route = $this->route($supervisor->id);

        $shiftId = $this->withToken($token)->postJson('/api/v1/admin/shifts', [
            'code' => 'PAGI',
            'name' => 'Shift Pagi',
            'starts_at' => '08:00',
            'ends_at' => '16:00',
        ])->assertCreated()->json('data.id');

        $this->withToken($token)->postJson('/api/v1/admin/assignments', [
            'schedule_id' => $this->createSchedule($token, $shiftId, '2026-12-10'),
            'guard_user_id' => $guard->id,
            'route_id' => $route->id,
        ])->assertCreated();

        $this->withToken($token)->postJson('/api/v1/admin/assignments', [
            'schedule_id' => $this->createSchedule($token, $shiftId, '2026-12-11'),
            'guard_user_id' => $guard->id,
            'route_id' => $route->id,
        ])->assertCreated();
    }

    public function test_route_edit_bumps_version_and_duplicate_sequence_is_rejected(): void
    {
        [$supervisor, $token] = $this->supervisorWithToken();

        $building = Building::create(['code' => 'BLD-A', 'name' => 'Gedung A']);
        $zone = Zone::create(['building_id' => $building->id, 'code' => 'Z-1', 'name' => 'Lantai 1']);
        $first = Checkpoint::create(['zone_id' => $zone->id, 'code' => 'CP-1', 'name' => 'Lobby']);
        $second = Checkpoint::create(['zone_id' => $zone->id, 'code' => 'CP-2', 'name' => 'Pos 2']);

        $route = $this->withToken($token)->postJson('/api/v1/admin/routes', [
            'code' => 'R-01',
            'name' => 'Rute Utama',
            'sequence_mode' => 'fixed',
            'checkpoints' => [
                ['checkpoint_id' => $first->id, 'sequence_order' => 1],
                ['checkpoint_id' => $second->id, 'sequence_order' => 2],
            ],
        ])->assertCreated()->assertJsonPath('data.version', 1);

        $routeId = $route->json('data.id');

        $this->withToken($token)->patchJson("/api/v1/admin/routes/{$routeId}", [
            'code' => 'R-01',
            'name' => 'Rute Utama Revisi',
            'sequence_mode' => 'fixed',
            'checkpoints' => [
                ['checkpoint_id' => $first->id, 'sequence_order' => 1],
                ['checkpoint_id' => $second->id, 'sequence_order' => 1],
            ],
        ])
            ->assertStatus(422)
            ->assertJsonValidationErrors('checkpoints');

        $this->withToken($token)->patchJson("/api/v1/admin/routes/{$routeId}", [
            'code' => 'R-01',
            'name' => 'Rute Utama Revisi',
            'sequence_mode' => 'flexible',
        ])
            ->assertOk()
            ->assertJsonPath('data.version', 2)
            ->assertJsonPath('data.sequence_mode', 'flexible');
    }

    public function test_publishing_a_schedule_without_assignments_is_rejected(): void
    {
        [, $token] = $this->supervisorWithToken();

        $shiftId = $this->withToken($token)->postJson('/api/v1/admin/shifts', [
            'code' => 'SORE',
            'name' => 'Shift Sore',
            'starts_at' => '16:00',
            'ends_at' => '22:00',
        ])->assertCreated()->json('data.id');

        $scheduleId = $this->createSchedule($token, $shiftId, '2026-12-12');

        $this->withToken($token)
            ->postJson("/api/v1/admin/schedules/{$scheduleId}/publish")
            ->assertStatus(422)
            ->assertJsonPath('code', 'SCHEDULE_EMPTY');
    }

    public function test_only_cancelled_assignments_can_be_purged(): void
    {
        [$supervisor, $token] = $this->supervisorWithToken();
        $guard = $this->guardUser();
        $route = $this->route($supervisor->id);

        $shiftId = $this->withToken($token)->postJson('/api/v1/admin/shifts', [
            'code' => 'PAGI',
            'name' => 'Shift Pagi',
            'starts_at' => '08:00',
            'ends_at' => '16:00',
        ])->assertCreated()->json('data.id');

        $assignment = $this->withToken($token)->postJson('/api/v1/admin/assignments', [
            'schedule_id' => $this->createSchedule($token, $shiftId, '2026-12-10'),
            'guard_user_id' => $guard->id,
            'route_id' => $route->id,
        ])->assertCreated();

        $assignmentId = $assignment->json('data.id');

        $this->withToken($token)
            ->deleteJson("/api/v1/admin/assignments/{$assignmentId}/purge")
            ->assertStatus(422)
            ->assertJsonPath('code', 'ASSIGNMENT_NOT_CANCELLED');

        $this->withToken($token)
            ->deleteJson("/api/v1/admin/assignments/{$assignmentId}")
            ->assertOk();

        $this->withToken($token)
            ->deleteJson("/api/v1/admin/assignments/{$assignmentId}/purge")
            ->assertOk();

        $this->assertDatabaseMissing('schedule_assignments', ['id' => $assignmentId]);
        $this->assertDatabaseHas('audit_logs', ['action' => 'assignment.purged']);
    }

    public function test_cancelled_schedule_can_be_purged_after_assignments_are_cancelled(): void
    {
        [$supervisor, $token] = $this->supervisorWithToken();
        $guard = $this->guardUser();
        $route = $this->route($supervisor->id);

        $shiftId = $this->withToken($token)->postJson('/api/v1/admin/shifts', [
            'code' => 'SORE',
            'name' => 'Shift Sore',
            'starts_at' => '16:00',
            'ends_at' => '22:00',
        ])->assertCreated()->json('data.id');

        $scheduleId = $this->createSchedule($token, $shiftId, '2026-12-12');
        $assignmentId = $this->withToken($token)->postJson('/api/v1/admin/assignments', [
            'schedule_id' => $scheduleId,
            'guard_user_id' => $guard->id,
            'route_id' => $route->id,
        ])->assertCreated()->json('data.id');

        $this->withToken($token)
            ->deleteJson("/api/v1/admin/schedules/{$scheduleId}/purge")
            ->assertStatus(422)
            ->assertJsonPath('code', 'SCHEDULE_NOT_CANCELLED');

        $this->withToken($token)
            ->patchJson("/api/v1/admin/schedules/{$scheduleId}", ['status' => 'cancelled'])
            ->assertOk();

        $this->assertDatabaseHas('schedule_assignments', [
            'id' => $assignmentId,
            'status' => 'cancelled',
        ]);

        $this->withToken($token)
            ->deleteJson("/api/v1/admin/assignments/{$assignmentId}")
            ->assertOk();
        $this->withToken($token)
            ->deleteJson("/api/v1/admin/assignments/{$assignmentId}/purge")
            ->assertOk();

        $this->withToken($token)
            ->deleteJson("/api/v1/admin/schedules/{$scheduleId}/purge")
            ->assertOk();

        $this->assertDatabaseMissing('patrol_schedules', ['id' => $scheduleId]);
        $this->assertDatabaseHas('audit_logs', ['action' => 'schedule.purged']);
    }

    public function test_schedule_update_rejects_end_before_start_with_validation_error(): void
    {
        [, $token] = $this->supervisorWithToken();

        $shiftId = $this->withToken($token)->postJson('/api/v1/admin/shifts', [
            'code' => 'PAGI',
            'name' => 'Shift Pagi',
            'starts_at' => '08:00',
            'ends_at' => '16:00',
        ])->assertCreated()->json('data.id');

        $scheduleId = $this->createSchedule($token, $shiftId, '2026-12-10');

        $this->withToken($token)->patchJson("/api/v1/admin/schedules/{$scheduleId}", [
            'starts_at' => '2026-12-10T10:15:00Z',
            'ends_at' => '2026-12-09T17:11:00Z',
        ])
            ->assertStatus(422)
            ->assertJsonValidationErrors('ends_at');
    }

    private function createSchedule(string $token, string $shiftId, string $date): string
    {
        return $this->withToken($token)->postJson('/api/v1/admin/schedules', [
            'shift_id' => $shiftId,
            'duty_date' => $date,
        ])->assertCreated()->json('data.id');
    }

    private function route(string $userId): PatrolRoute
    {
        $building = Building::create(['code' => 'BLD-'.substr($userId, 0, 6), 'name' => 'Gedung']);
        $zone = Zone::create(['building_id' => $building->id, 'code' => 'Z-1', 'name' => 'Zona']);
        $checkpoint = Checkpoint::create(['zone_id' => $zone->id, 'code' => 'CP-'.substr($userId, 0, 6), 'name' => 'Titik']);

        $route = PatrolRoute::create([
            'code' => 'R-'.substr($userId, 0, 6),
            'name' => 'Rute',
            'sequence_mode' => 'fixed',
            'created_by_user_id' => $userId,
        ]);

        $route->checkpoints()->create([
            'checkpoint_id' => $checkpoint->id,
            'sequence_order' => 1,
        ]);

        return $route;
    }

    public function test_cancelled_schedule_with_duty_history_cannot_be_purged(): void
    {
        [$supervisor, $token] = $this->supervisorWithToken();
        $guard = $this->guardUser();
        $route = $this->route($supervisor->id);

        $shiftId = $this->withToken($token)->postJson('/api/v1/admin/shifts', [
            'code' => 'PAGI-UJI',
            'name' => 'Shift Pagi Uji',
            'starts_at' => '08:00',
            'ends_at' => '16:00',
        ])->assertCreated()->json('data.id');

        $scheduleId = $this->createSchedule($token, $shiftId, '2026-12-15');
        $assignmentId = $this->withToken($token)->postJson('/api/v1/admin/assignments', [
            'schedule_id' => $scheduleId,
            'guard_user_id' => $guard->id,
            'route_id' => $route->id,
        ])->assertCreated()->json('data.id');

        $device = Device::create([
            'user_id' => $guard->id,
            'device_uuid' => (string) Str::uuid(),
            'device_name' => 'Test device',
            'platform' => 'android',
            'status' => 'active',
            'registered_at' => now(),
        ]);
        DutySession::create([
            'assignment_id' => $assignmentId,
            'guard_user_id' => $guard->id,
            'device_id' => $device->id,
            'check_in_server_at' => now(),
            'status' => 'completed',
        ]);

        $this->withToken($token)
            ->patchJson("/api/v1/admin/schedules/{$scheduleId}", ['status' => 'cancelled'])
            ->assertOk();

        $this->withToken($token)
            ->deleteJson("/api/v1/admin/schedules/{$scheduleId}/purge")
            ->assertStatus(422)
            ->assertJsonPath('code', 'SCHEDULE_IN_USE');

        $this->assertDatabaseHas('schedule_assignments', ['id' => $assignmentId]);
        $this->assertDatabaseHas('patrol_schedules', ['id' => $scheduleId]);
    }
}
