<?php

namespace Tests\Feature\Admin;

use App\Enums\ScheduleStatus;
use App\Enums\SequenceMode;
use App\Models\Building;
use App\Models\Checkpoint;
use App\Models\Device;
use App\Models\DutySession;
use App\Models\PatrolRoute;
use App\Models\PatrolSchedule;
use App\Models\PatrolSession;
use App\Models\ScheduleAssignment;
use App\Models\Shift;
use App\Models\Zone;
use App\Services\Admin\AssignmentProgressService;
use Carbon\Carbon;
use Illuminate\Support\Str;
use Tests\Feature\ApiTestCase;

class AssignmentFlowTest extends ApiTestCase
{
    public function test_shift_routes_template_crud_and_validation(): void
    {
        [$supervisor, $token] = $this->supervisorWithToken();
        $first = $this->route($supervisor->id);
        $second = $this->route($supervisor->id);
        $inactive = $this->route($supervisor->id, ['is_active' => false]);

        $created = $this->withToken($token)->postJson('/api/v1/admin/shifts', [
            'code' => 'PAGI',
            'name' => 'Shift Pagi',
            'starts_at' => '06:00',
            'ends_at' => '14:00',
            'routes' => [
                ['route_id' => $first->id, 'expected_patrol_count' => 2, 'sort_order' => 0],
                ['route_id' => $second->id, 'expected_patrol_count' => 1, 'sort_order' => 1],
            ],
        ])->assertCreated()
            ->assertJsonCount(2, 'data.routes')
            ->assertJsonPath('data.routes.0.route_id', $first->id)
            ->assertJsonPath('data.routes.0.route_code', $first->code)
            ->assertJsonPath('data.routes.0.expected_patrol_count', 2);

        $shiftId = $created->json('data.id');

        $this->withToken($token)->getJson("/api/v1/admin/shifts/{$shiftId}")
            ->assertOk()
            ->assertJsonCount(2, 'data.routes')
            ->assertJsonPath('data.routes.1.route_name', $second->name);

        $this->withToken($token)->patchJson("/api/v1/admin/shifts/{$shiftId}", [
            'code' => 'PAGI',
            'name' => 'Shift Pagi',
            'starts_at' => '06:00',
            'ends_at' => '14:00',
            'routes' => [
                ['route_id' => $first->id, 'expected_patrol_count' => 1],
                ['route_id' => $first->id, 'expected_patrol_count' => 3],
            ],
        ])->assertStatus(422)->assertJsonValidationErrors('routes.1.route_id');

        $this->withToken($token)->patchJson("/api/v1/admin/shifts/{$shiftId}", [
            'code' => 'PAGI',
            'name' => 'Shift Pagi',
            'starts_at' => '06:00',
            'ends_at' => '14:00',
            'routes' => [
                ['route_id' => $first->id, 'expected_patrol_count' => 0],
            ],
        ])->assertStatus(422);

        $this->withToken($token)->patchJson("/api/v1/admin/shifts/{$shiftId}", [
            'code' => 'PAGI',
            'name' => 'Shift Pagi',
            'starts_at' => '06:00',
            'ends_at' => '14:00',
            'routes' => [
                ['route_id' => $inactive->id, 'expected_patrol_count' => 1],
            ],
        ])->assertStatus(422);

        $this->withToken($token)->patchJson("/api/v1/admin/shifts/{$shiftId}", [
            'code' => 'PAGI',
            'name' => 'Shift Pagi',
            'starts_at' => '06:00',
            'ends_at' => '14:00',
            'routes' => [],
        ])->assertOk()->assertJsonCount(0, 'data.routes');
    }

    public function test_schedule_with_guards_copies_shift_routes_and_reports_progress(): void
    {
        [$supervisor, $token] = $this->supervisorWithToken();
        $guard = $this->guardUser();
        $first = $this->route($supervisor->id);
        $second = $this->route($supervisor->id);

        $shiftId = $this->withToken($token)->postJson('/api/v1/admin/shifts', [
            'code' => 'PAGI',
            'name' => 'Shift Pagi',
            'starts_at' => '06:00',
            'ends_at' => '14:00',
            'routes' => [
                ['route_id' => $first->id, 'expected_patrol_count' => 2],
                ['route_id' => $second->id, 'expected_patrol_count' => 1],
            ],
        ])->assertCreated()->json('data.id');

        $schedule = $this->withToken($token)->postJson('/api/v1/admin/schedules', [
            'shift_id' => $shiftId,
            'duty_date' => now()->addDay()->toDateString(),
            'status' => 'published',
            'guard_user_ids' => [$guard->id],
        ])->assertCreated()
            ->assertJsonCount(1, 'data.assignments')
            ->assertJsonCount(2, 'data.assignments.0.routes')
            ->assertJsonPath('data.assignments.0.guard_user_id', $guard->id)
            ->assertJsonPath('data.assignments.0.execution_status', 'not_started')
            ->assertJsonPath('data.assignments.0.execution_label', 'Belum mulai')
            ->assertJsonPath('data.assignments.0.target_met', false)
            ->assertJsonPath('data.assignments.0.routes.0.target', 2)
            ->assertJsonPath('data.assignments.0.routes.1.target', 1)
            ->assertJsonPath('data.assignment_summary.not_started', 1);

        $scheduleId = $schedule->json('data.id');

        $this->withToken($token)->getJson('/api/v1/admin/schedules')
            ->assertOk()
            ->assertJsonPath('data.0.id', $scheduleId)
            ->assertJsonPath('data.0.assignments.0.execution_status', 'not_started')
            ->assertJsonPath('data.0.assignments.0.routes.0.route_code', $first->code);

        // A shift without default routes cannot create assignments in bulk.
        $emptyShiftId = $this->withToken($token)->postJson('/api/v1/admin/shifts', [
            'code' => 'KOSONG',
            'name' => 'Shift Kosong',
            'starts_at' => '15:00',
            'ends_at' => '18:00',
        ])->assertCreated()->json('data.id');

        $this->withToken($token)->postJson('/api/v1/admin/schedules', [
            'shift_id' => $emptyShiftId,
            'duty_date' => now()->addDays(2)->toDateString(),
            'guard_user_ids' => [$guard->id],
        ])->assertStatus(422)->assertJsonValidationErrors('guard_user_ids');
    }

    public function test_assignment_routes_editable_before_duty_and_locked_after_check_in(): void
    {
        [$supervisor, $token] = $this->supervisorWithToken();
        $guard = $this->guardUser();
        $device = $this->deviceFor($guard);
        $first = $this->route($supervisor->id);
        $second = $this->route($supervisor->id);

        $shiftId = Shift::create([
            'code' => 'PAGI', 'name' => 'Shift Pagi', 'starts_at' => '00:00', 'ends_at' => '23:59',
        ])->id;

        $schedule = PatrolSchedule::create([
            'shift_id' => $shiftId,
            'created_by_user_id' => $supervisor->id,
            'duty_date' => now()->toDateString(),
            'starts_at' => now()->subHour(),
            'ends_at' => now()->addHours(5),
            'status' => ScheduleStatus::Published,
        ]);

        $created = $this->withToken($token)->postJson('/api/v1/admin/assignments', [
            'schedule_id' => $schedule->id,
            'guard_user_id' => $guard->id,
            'routes' => [
                ['route_id' => $first->id, 'expected_patrol_count' => 2],
                ['route_id' => $second->id, 'expected_patrol_count' => 1],
            ],
        ])->assertCreated()
            ->assertJsonCount(2, 'data.routes')
            ->assertJsonPath('data.routes.0.expected_patrol_count', 2)
            ->assertJsonPath('data.execution_status', 'not_started');

        $assignmentId = $created->json('data.id');

        $this->withToken($token)->patchJson("/api/v1/admin/assignments/{$assignmentId}", [
            'routes' => [
                ['route_id' => $first->id, 'expected_patrol_count' => 3],
            ],
        ])->assertOk()
            ->assertJsonCount(1, 'data.routes')
            ->assertJsonPath('data.routes.0.expected_patrol_count', 3);

        DutySession::create([
            'assignment_id' => $assignmentId,
            'guard_user_id' => $guard->id,
            'device_id' => $device->id,
            'check_in_server_at' => now(),
            'status' => 'active',
        ]);

        $this->withToken($token)->patchJson("/api/v1/admin/assignments/{$assignmentId}", [
            'routes' => [
                ['route_id' => $second->id, 'expected_patrol_count' => 1],
            ],
        ])->assertStatus(422)->assertJsonPath('code', 'ASSIGNMENT_ROUTES_LOCKED');

        $this->withToken($token)->patchJson("/api/v1/admin/assignments/{$assignmentId}", [
            'status' => 'completed',
        ])->assertStatus(422);

        $this->withToken($token)->deleteJson("/api/v1/admin/assignments/{$assignmentId}")
            ->assertStatus(422)
            ->assertJsonPath('code', 'ASSIGNMENT_HAS_ACTIVE_WORK');
    }

    public function test_reassigning_a_cancelled_guard_creates_a_new_assignment_row(): void
    {
        [$supervisor, $token] = $this->supervisorWithToken();
        $guard = $this->guardUser();
        $route = $this->route($supervisor->id);

        $shiftId = Shift::create([
            'code' => 'PAGI', 'name' => 'Shift Pagi', 'starts_at' => '00:00', 'ends_at' => '23:59',
        ])->id;

        $schedule = PatrolSchedule::create([
            'shift_id' => $shiftId,
            'created_by_user_id' => $supervisor->id,
            'duty_date' => now()->addDays(2)->toDateString(),
            'starts_at' => now()->addDays(2),
            'ends_at' => now()->addDays(2)->addHours(8),
            'status' => ScheduleStatus::Published,
        ]);

        $first = $this->withToken($token)->postJson('/api/v1/admin/assignments', [
            'schedule_id' => $schedule->id,
            'guard_user_id' => $guard->id,
            'routes' => [['route_id' => $route->id, 'expected_patrol_count' => 1]],
        ])->assertCreated()->json('data.id');

        $this->withToken($token)->deleteJson("/api/v1/admin/assignments/{$first}")->assertOk();

        $second = $this->withToken($token)->postJson('/api/v1/admin/assignments', [
            'schedule_id' => $schedule->id,
            'guard_user_id' => $guard->id,
            'routes' => [['route_id' => $route->id, 'expected_patrol_count' => 2]],
        ])->assertCreated()->json('data.id');

        $this->assertNotSame($first, $second);
        $this->assertDatabaseHas('schedule_assignments', ['id' => $first, 'status' => 'cancelled']);
        $this->assertDatabaseHas('schedule_assignments', ['id' => $second, 'status' => 'assigned']);
    }

    public function test_schedule_cancellation_cancels_assignments_but_blocks_active_work(): void
    {
        [$supervisor, $token] = $this->supervisorWithToken();
        $guard = $this->guardUser();
        $otherGuard = $this->guardUser();
        $device = $this->deviceFor($guard);
        $route = $this->route($supervisor->id);

        $shiftId = Shift::create([
            'code' => 'PAGI', 'name' => 'Shift Pagi', 'starts_at' => '00:00', 'ends_at' => '23:59',
        ])->id;

        $createSchedule = function () use ($supervisor, $shiftId) {
            return PatrolSchedule::create([
                'shift_id' => $shiftId,
                'created_by_user_id' => $supervisor->id,
                'duty_date' => now()->toDateString(),
                'starts_at' => now()->subHour(),
                'ends_at' => now()->addHours(5),
                'status' => ScheduleStatus::Published,
            ]);
        };

        $plain = $createSchedule();
        $assignment = $this->makeAssignment($plain, $guard, $route);

        $this->withToken($token)->patchJson("/api/v1/admin/schedules/{$plain->id}", ['status' => 'cancelled'])
            ->assertOk()
            ->assertJsonPath('data.status', 'cancelled');

        $this->assertDatabaseHas('schedule_assignments', ['id' => $assignment->id, 'status' => 'cancelled']);

        $active = $createSchedule();
        $activeAssignment = $this->makeAssignment($active, $otherGuard, $route);
        DutySession::create([
            'assignment_id' => $activeAssignment->id,
            'guard_user_id' => $otherGuard->id,
            'device_id' => $device->id,
            'check_in_server_at' => now(),
            'status' => 'active',
        ]);

        $this->withToken($token)->patchJson("/api/v1/admin/schedules/{$active->id}", ['status' => 'cancelled'])
            ->assertStatus(422)
            ->assertJsonPath('code', 'SCHEDULE_HAS_ACTIVE_WORK');

        $this->assertDatabaseHas('schedule_assignments', ['id' => $activeAssignment->id, 'status' => 'assigned']);
    }

    public function test_derived_execution_statuses_cover_all_states(): void
    {
        $this->travelTo(Carbon::parse('2026-12-17 12:00:00'));

        $supervisor = $this->supervisor();
        $guard = $this->guardUser();
        $device = $this->deviceFor($guard);
        $routeA = $this->route($supervisor->id);
        $routeB = $this->route($supervisor->id);
        $service = app(AssignmentProgressService::class);

        $shift = Shift::create([
            'code' => 'PAGI', 'name' => 'Shift Pagi', 'starts_at' => '06:00', 'ends_at' => '14:00',
        ]);

        $scheduleAt = function (string $startsAt, string $endsAt, int $grace = 0) use ($supervisor, $shift) {
            return PatrolSchedule::create([
                'shift_id' => $shift->id,
                'created_by_user_id' => $supervisor->id,
                'duty_date' => Carbon::parse($startsAt)->toDateString(),
                'starts_at' => Carbon::parse($startsAt),
                'ends_at' => Carbon::parse($endsAt),
                'late_grace_minutes' => $grace,
                'status' => ScheduleStatus::Published,
            ]);
        };

        // not_started: future window without a duty session.
        $upcoming = $scheduleAt('2026-12-17 14:00', '2026-12-17 22:00');
        $notStarted = $this->makeAssignment($upcoming, $this->guardUser(), $routeA);
        $this->assertSame('not_started', $service->decorateAssignment($notStarted, $upcoming)['execution_status']);

        // missed: window ended beyond grace.
        $past = $scheduleAt('2026-12-17 06:00', '2026-12-17 07:00', 30);
        $missed = $this->makeAssignment($past, $this->guardUser(), $routeA);
        $this->assertSame('missed', $service->decorateAssignment($missed, $past)['execution_status']);

        // on_duty then patrolling.
        $dutyGuard = $this->guardUser();
        $dutyDevice = $this->deviceFor($dutyGuard);
        $current = $scheduleAt('2026-12-17 06:00', '2026-12-17 18:00');
        $dutyAssignment = $this->makeAssignment($current, $dutyGuard, $routeA);
        $dutyAssignment->routes()->firstOrFail()->update(['expected_patrol_count' => 1]);
        $duty = DutySession::create([
            'assignment_id' => $dutyAssignment->id,
            'guard_user_id' => $dutyGuard->id,
            'device_id' => $dutyDevice->id,
            'check_in_server_at' => now(),
            'status' => 'active',
        ]);
        $onDuty = $service->decorateAssignment($dutyAssignment->fresh(), $current);
        $this->assertSame('on_duty', $onDuty['execution_status']);
        $this->assertSame('Sedang bertugas', $onDuty['execution_label']);

        $this->makePatrol($duty, $dutyGuard, $routeA, 1, 'in_progress', $dutyAssignment->routes()->firstOrFail());
        $patrolling = $service->decorateAssignment($dutyAssignment->fresh(), $current);
        $this->assertSame('patrolling', $patrolling['execution_status']);
        $this->assertSame('Sedang patroli', $patrolling['execution_label']);
        $this->assertTrue($patrolling['routes'][0]['in_progress']);

        // not_patrolled: shift is over, duty still open, no round was done.
        $this->travelTo(Carbon::parse('2026-12-17 19:00:00'));
        $staleSchedule = $scheduleAt('2026-12-17 06:00', '2026-12-17 07:00', 0);
        $staleGuard = $this->guardUser();
        $staleDevice = $this->deviceFor($staleGuard);
        $staleAssignment = $this->makeAssignment($staleSchedule, $staleGuard, $routeA);
        DutySession::create([
            'assignment_id' => $staleAssignment->id,
            'guard_user_id' => $staleGuard->id,
            'device_id' => $staleDevice->id,
            'check_in_server_at' => Carbon::parse('2026-12-17 06:30'),
            'status' => 'active',
        ]);
        $notPatrolled = $service->decorateAssignment($staleAssignment->fresh(), $staleSchedule);
        $this->assertSame('not_patrolled', $notPatrolled['execution_status']);
        $this->assertSame('Tidak dikerjakan', $notPatrolled['execution_label']);

        // completed with two routes; exceeding the target is reported as-is.
        $completedSchedule = $scheduleAt('2026-12-17 06:00', '2026-12-17 18:00');
        $doneAssignment = ScheduleAssignment::create([
            'schedule_id' => $completedSchedule->id,
            'guard_user_id' => $guard->id,
            'window_start_at' => $completedSchedule->starts_at,
            'window_end_at' => $completedSchedule->ends_at,
        ]);
        $doneRouteA = $doneAssignment->routes()->create(['route_id' => $routeA->id, 'expected_patrol_count' => 1]);
        $doneRouteB = $doneAssignment->routes()->create(['route_id' => $routeB->id, 'expected_patrol_count' => 1]);
        $doneDuty = DutySession::create([
            'assignment_id' => $doneAssignment->id,
            'guard_user_id' => $guard->id,
            'device_id' => $device->id,
            'check_in_server_at' => now()->subHours(2),
            'check_out_server_at' => now()->subMinutes(10),
            'status' => 'completed',
        ]);
        $this->makePatrol($doneDuty, $guard, $routeA, 1, 'completed', $doneRouteA);
        $this->makePatrol($doneDuty, $guard, $routeA, 2, 'completed', $doneRouteA);
        $incomplete = $service->decorateAssignment($doneAssignment->fresh(), $completedSchedule);
        $this->assertSame('incomplete', $incomplete['execution_status']);
        $this->assertSame('Tidak lengkap', $incomplete['execution_label']);
        $this->assertSame(2, $incomplete['routes'][0]['completed_runs']);
        $this->assertFalse($incomplete['target_met']);

        $this->makePatrol($doneDuty, $guard, $routeB, 1, 'completed', $doneRouteB);
        $completed = $service->decorateAssignment($doneAssignment->fresh(), $completedSchedule);
        $this->assertSame('completed', $completed['execution_status']);
        $this->assertSame('Selesai', $completed['execution_label']);
        $this->assertTrue($completed['target_met']);
        $this->assertSame(3, $completed['total_completed']);

        // cancelled lifecycle wins over session state.
        $cancelled = $this->makeAssignment($upcoming, $this->guardUser(), $routeA, 'cancelled');
        $this->assertSame('cancelled', $service->decorateAssignment($cancelled, $upcoming)['execution_status']);
        $this->assertSame('Dibatalkan', $service->decorateAssignment($cancelled, $upcoming)['execution_label']);
    }

    public function test_assignment_rejects_admin_user(): void
    {
        [$supervisor, $token] = $this->supervisorWithToken();
        $adminTarget = $this->supervisor(['name' => 'Admin Target']);
        $guard = $this->guardUser();
        $route = $this->route($supervisor->id);

        $shiftId = $this->withToken($token)->postJson('/api/v1/admin/shifts', [
            'code' => 'MALAM',
            'name' => 'Shift Malam',
            'starts_at' => '22:00',
            'ends_at' => '06:00',
            'routes' => [
                ['route_id' => $route->id, 'expected_patrol_count' => 1],
            ],
        ])->assertCreated()->json('data.id');

        $this->withToken($token)->postJson('/api/v1/admin/schedules', [
            'shift_id' => $shiftId,
            'duty_date' => now()->addDay()->toDateString(),
            'guard_user_ids' => [$adminTarget->id],
        ])->assertStatus(422)->assertJsonValidationErrors('guard_user_ids');

        $scheduleId = $this->withToken($token)->postJson('/api/v1/admin/schedules', [
            'shift_id' => $shiftId,
            'duty_date' => now()->addDays(2)->toDateString(),
            'status' => 'published',
            'guard_user_ids' => [$guard->id],
        ])->assertCreated()->json('data.id');

        $this->withToken($token)->postJson('/api/v1/admin/assignments', [
            'schedule_id' => $scheduleId,
            'guard_user_id' => $adminTarget->id,
            'routes' => [
                ['route_id' => $route->id, 'expected_patrol_count' => 1],
            ],
        ])->assertStatus(422)
            ->assertJsonPath('code', 'INVALID_GUARD');
    }

    private function makeAssignment(
        PatrolSchedule $schedule,
        $guard,
        PatrolRoute $route,
        string $status = 'assigned',
    ): ScheduleAssignment {
        $assignment = ScheduleAssignment::create([
            'schedule_id' => $schedule->id,
            'guard_user_id' => $guard->id,
            'window_start_at' => $schedule->starts_at,
            'window_end_at' => $schedule->ends_at,
            'status' => $status,
        ]);
        $assignment->routes()->create([
            'route_id' => $route->id,
            'expected_patrol_count' => 1,
            'sort_order' => 0,
        ]);

        return $assignment;
    }

    private function makePatrol(
        DutySession $duty,
        $guard,
        PatrolRoute $route,
        int $runNumber,
        string $status,
        $assignmentRoute,
    ): PatrolSession {
        return PatrolSession::create([
            'duty_session_id' => $duty->id,
            'guard_user_id' => $guard->id,
            'assignment_id' => $duty->assignment_id,
            'assignment_route_id' => $assignmentRoute->id,
            'route_id' => $route->id,
            'route_version_snapshot' => $route->version,
            'run_number' => $runNumber,
            'sequence_mode_snapshot' => $route->sequence_mode->value,
            'started_at_server' => now()->subMinutes(30),
            'completed_at_server' => $status === 'completed' ? now()->subMinutes(5) : null,
            'status' => $status,
        ]);
    }

    private function deviceFor($user): Device
    {
        return Device::create([
            'user_id' => $user->id,
            'device_uuid' => (string) Str::uuid(),
            'device_name' => 'Test Android',
            'platform' => 'android',
            'status' => 'active',
            'registered_at' => now(),
            'last_seen_at' => now(),
        ]);
    }

    private function route(string $userId, array $attributes = []): PatrolRoute
    {
        $suffix = Str::upper(Str::random(6));
        $building = Building::create(['code' => 'BLD-'.$suffix, 'name' => 'Gedung']);
        $zone = Zone::create(['building_id' => $building->id, 'code' => 'Z-'.$suffix, 'name' => 'Zona']);
        $checkpoint = Checkpoint::create(['zone_id' => $zone->id, 'code' => 'CP-'.$suffix, 'name' => 'Titik']);

        $route = PatrolRoute::create([
            'code' => 'R-'.$suffix,
            'name' => 'Rute '.$suffix,
            'sequence_mode' => SequenceMode::Fixed,
            'created_by_user_id' => $userId,
            ...$attributes,
        ]);

        $route->checkpoints()->create([
            'checkpoint_id' => $checkpoint->id,
            'sequence_order' => 1,
            'is_required' => true,
            'photo_required' => false,
        ]);

        return $route;
    }
}
