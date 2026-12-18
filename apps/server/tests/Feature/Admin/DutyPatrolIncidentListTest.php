<?php

namespace Tests\Feature\Admin;

use App\Enums\ScheduleStatus;
use App\Enums\SequenceMode;
use App\Models\Building;
use App\Models\Checkpoint;
use App\Models\Device;
use App\Models\GuardPresence;
use App\Models\Incident;
use App\Models\IncidentPriority;
use App\Models\PatrolRoute;
use App\Models\PatrolSession;
use App\Models\PatrolSchedule;
use App\Models\ScheduleAssignment;
use App\Models\Shift;
use App\Models\User;
use App\Models\Zone;
use Illuminate\Support\Str;
use Tests\Feature\ApiTestCase;

class DutyPatrolIncidentListTest extends ApiTestCase
{
    public function test_supervisor_can_list_duty_sessions(): void
    {
        [, $token] = $this->supervisorWithToken();
        $this->withToken($token)->getJson('/api/v1/admin/duty-sessions')->assertOk()->assertJsonStructure(['data']);
    }

    public function test_supervisor_can_list_patrol_sessions(): void
    {
        [, $token] = $this->supervisorWithToken();
        $this->withToken($token)->getJson('/api/v1/admin/patrol-sessions')->assertOk()->assertJsonStructure(['data']);
    }

    public function test_supervisor_can_list_incidents(): void
    {
        [, $token] = $this->supervisorWithToken();
        $this->withToken($token)->getJson('/api/v1/admin/incidents')->assertOk()->assertJsonStructure(['data']);
    }

    public function test_supervisor_can_list_incident_priorities(): void
    {
        [, $token] = $this->supervisorWithToken();
        $resp = $this->withToken($token)->getJson('/api/v1/admin/incident-priorities')->assertOk();
        $codes = array_column($resp->json('data'), 'code');
        $this->assertEqualsCanonicalizing(['low', 'medium', 'high', 'urgent'], $codes);
    }

    public function test_guard_cannot_access_admin_lists(): void
    {
        $guard = $this->guardUser();
        $token = $this->tokenFor($guard, ['role:guard']);
        $this->withToken($token)->getJson('/api/v1/admin/duty-sessions')->assertStatus(403);
        $this->withToken($token)->getJson('/api/v1/admin/patrol-sessions')->assertStatus(403);
        $this->withToken($token)->getJson('/api/v1/admin/incidents')->assertStatus(403);
        $this->withToken($token)->getJson('/api/v1/admin/incident-priorities')->assertStatus(403);
    }

    public function test_incident_list_includes_reporter_identity(): void
    {
        [$supervisor, $token] = $this->supervisorWithToken();
        $reporter = $this->guardUser(['name' => 'John Reporter']);
        $device = Device::create([
            'user_id' => $reporter->id,
            'device_uuid' => (string) Str::uuid(),
            'device_name' => 'Test Device',
            'platform' => 'android',
            'status' => 'active',
            'registered_at' => now(),
            'last_seen_at' => now(),
        ]);
        $assignment = $this->publishedAssignment($reporter)['assignment'];
        $dutyId = $this->startDutyFor($reporter, $assignment->id);
        $incident = $this->createIncidentForTest($reporter, $device, $dutyId);

        $resp = $this->withToken($token)->getJson('/api/v1/admin/incidents')->assertOk();
        $data = $resp->json('data');
        $this->assertNotEmpty($data);
        $found = collect($data)->firstWhere('id', $incident->id);
        $this->assertNotNull($found);
        $this->assertArrayHasKey('reporter', $found);
        $this->assertEquals('John Reporter', $found['reporter']['name']);
        $this->assertArrayHasKey('id', $found['reporter']);
        $this->assertArrayNotHasKey('email', $found['reporter']);
        $this->assertArrayNotHasKey('username', $found['reporter']);
    }

    public function test_supervisor_can_force_complete_a_stuck_patrol(): void
    {
        [$supervisor, $token] = $this->supervisorWithToken();
        $guard = $this->guardUser();
        ['assignment' => $assignment, 'route' => $route] = $this->publishedAssignment($guard);
        $dutyId = $this->startDutyFor($guard, $assignment->id);
        $patrol = $this->inProgressPatrol($guard->id, $assignment->id, $route->id, $route->version, $dutyId);

        $reason = 'Aplikasi satpam force close saat scan checkpoint terakhir.';

        $this->withToken($token)
            ->postJson("/api/v1/admin/patrol-sessions/{$patrol->id}/force-complete", [
                'reason' => $reason,
            ])
            ->assertOk()
            ->assertJsonPath('data.status', 'completed');

        $summary = $patrol->fresh()->completion_summary;
        $this->assertSame($reason, $summary['force_completed']['reason']);
        $this->assertSame($supervisor->id, $summary['force_completed']['by_user_id']);
        $this->assertNotNull($summary['force_completed']['at']);

        $this->assertDatabaseHas('audit_logs', [
            'action' => 'patrol.force_completed',
            'subject_id' => $patrol->id,
            'actor_user_id' => $supervisor->id,
        ]);
        $this->assertDatabaseHas('sync_changes', [
            'entity_type' => 'patrol_session',
            'entity_id' => $patrol->id,
        ]);
    }

    public function test_force_complete_requires_a_reason(): void
    {
        [, $token] = $this->supervisorWithToken();
        $guard = $this->guardUser();
        ['assignment' => $assignment, 'route' => $route] = $this->publishedAssignment($guard);
        $dutyId = $this->startDutyFor($guard, $assignment->id);
        $patrol = $this->inProgressPatrol($guard->id, $assignment->id, $route->id, $route->version, $dutyId);

        $this->withToken($token)
            ->postJson("/api/v1/admin/patrol-sessions/{$patrol->id}/force-complete", [])
            ->assertStatus(422);
    }

    public function test_force_complete_rejects_an_already_completed_patrol(): void
    {
        [, $token] = $this->supervisorWithToken();
        $guard = $this->guardUser();
        ['assignment' => $assignment, 'route' => $route] = $this->publishedAssignment($guard);
        $dutyId = $this->startDutyFor($guard, $assignment->id);
        $patrol = $this->inProgressPatrol($guard->id, $assignment->id, $route->id, $route->version, $dutyId);
        $patrol->forceFill(['status' => 'completed', 'completed_at_server' => now()])->save();

        $this->withToken($token)
            ->postJson("/api/v1/admin/patrol-sessions/{$patrol->id}/force-complete", [
                'reason' => 'Aplikasi satpam force close saat scan checkpoint terakhir.',
            ])
            ->assertStatus(422)
            ->assertJsonPath('code', 'PATROL_SESSION_ALREADY_COMPLETED');
    }

    public function test_force_complete_rejects_a_non_running_patrol(): void
    {
        [, $token] = $this->supervisorWithToken();

        foreach (['incomplete', 'cancelled'] as $status) {
            $guard = $this->guardUser();
            ['assignment' => $assignment, 'route' => $route] = $this->publishedAssignment($guard);
            $dutyId = $this->startDutyFor($guard, $assignment->id);
            $patrol = $this->inProgressPatrol($guard->id, $assignment->id, $route->id, $route->version, $dutyId);
            $patrol->forceFill(['status' => $status, 'completed_at_server' => now()])->save();

            $this->withToken($token)
                ->postJson("/api/v1/admin/patrol-sessions/{$patrol->id}/force-complete", [
                    'reason' => 'Aplikasi satpam force close saat scan checkpoint terakhir.',
                ])
                ->assertStatus(422)
                ->assertJsonPath('code', 'PATROL_SESSION_NOT_IN_PROGRESS');
        }
    }

    public function test_guard_cannot_force_complete_a_patrol(): void
    {
        $guard = $this->guardUser();
        ['assignment' => $assignment, 'route' => $route] = $this->publishedAssignment($guard);
        $dutyId = $this->startDutyFor($guard, $assignment->id);
        $patrol = $this->inProgressPatrol($guard->id, $assignment->id, $route->id, $route->version, $dutyId);
        $token = $this->tokenFor($guard, ['role:guard']);

        $this->withToken($token)
            ->postJson("/api/v1/admin/patrol-sessions/{$patrol->id}/force-complete", [
                'reason' => 'Mencoba menutup sendiri.',
            ])
            ->assertStatus(403);
    }

    private function inProgressPatrol(
        string $guardId,
        string $assignmentId,
        string $routeId,
        int $routeVersion,
        string $dutyId,
    ): PatrolSession {
        return PatrolSession::create([
            'duty_session_id' => $dutyId,
            'guard_user_id' => $guardId,
            'assignment_id' => $assignmentId,
            'route_id' => $routeId,
            'route_version_snapshot' => $routeVersion,
            'run_number' => 1,
            'sequence_mode_snapshot' => 'fixed',
            'started_at_server' => now(),
            'status' => 'in_progress',
        ]);
    }

    private function startDutyFor(User $guard, string $assignmentId): string
    {
        $device = Device::where('user_id', $guard->id)
            ->where('status', 'active')
            ->first() ?? Device::create([
                'user_id' => $guard->id,
                'device_uuid' => (string) Str::uuid(),
                'device_name' => 'Other',
                'status' => 'active',
                'registered_at' => now(),
            ]);
        $token = $this->tokenFor($guard, ['role:guard', 'device:'.$device->id]);
        GuardPresence::updateOrCreate(
            ['user_id' => $guard->id],
            ['device_id' => $device->id, 'status' => 'online', 'last_seen_at' => now()],
        );

        return $this->withToken($token)->postJson('/api/v1/duty-sessions/start', ['assignment_id' => $assignmentId])->assertCreated()->json('data.id');
    }

    private function createIncidentForTest(User $reporter, Device $device, string $dutyId): Incident
    {
        $incident = Incident::create([
            'reporter_user_id' => $reporter->id,
            'duty_session_id' => $dutyId,
            'title' => 'Test Incident',
            'description' => 'Test Description',
            'status' => 'submitted',
            'priority_id' => IncidentPriority::where('code', 'medium')->first()->id,
            'occurred_at_device' => now(),
            'reported_at_device' => now(),
            'received_at_server' => now(),
        ]);

        return $incident;
    }

    /**
     * @return array{assignment: ScheduleAssignment, route: PatrolRoute, checkpoints: array<int, Checkpoint>}
     */
    private function publishedAssignment(User $guard, array $options = []): array
    {
        $supervisor = $this->supervisor();

        $building = Building::create([
            'code' => 'BLD-'.Str::upper(Str::random(5)),
            'name' => 'Gedung Test',
        ]);

        $zone = Zone::create([
            'building_id' => $building->id,
            'code' => 'Z-1',
            'name' => 'Lantai 1',
        ]);

        $count = $options['checkpoint_count'] ?? 2;
        $checkpoints = [];

        for ($i = 1; $i <= $count; $i++) {
            $checkpoints[] = Checkpoint::create([
                'zone_id' => $zone->id,
                'code' => 'CP-'.$i.'-'.Str::upper(Str::random(4)),
                'name' => 'Titik '.$i,
                'requires_photo' => false,
            ]);
        }

        $route = PatrolRoute::create([
            'code' => 'R-'.Str::upper(Str::random(5)),
            'name' => 'Rute Test',
            'sequence_mode' => $options['sequence_mode'] ?? SequenceMode::Fixed,
            'selfie_min' => 0,
            'selfie_max' => 0,
            'created_by_user_id' => $supervisor->id,
        ]);

        foreach ($checkpoints as $index => $checkpoint) {
            $route->checkpoints()->create([
                'checkpoint_id' => $checkpoint->id,
                'sequence_order' => $index + 1,
                'is_required' => true,
                'photo_required' => false,
            ]);
        }

        $shift = Shift::create([
            'code' => 'S-'.Str::upper(Str::random(5)),
            'name' => 'Shift Test',
            'starts_at' => '00:00',
            'ends_at' => '23:59',
        ]);

        $startsAt = $options['starts_at'] ?? now()->subHour();
        $endsAt = $options['ends_at'] ?? now()->addHours(4);

        $schedule = PatrolSchedule::create([
            'shift_id' => $shift->id,
            'created_by_user_id' => $supervisor->id,
            'duty_date' => $startsAt->toDateString(),
            'starts_at' => $startsAt,
            'ends_at' => $endsAt,
            'early_start_minutes' => $options['early_start_minutes'] ?? 30,
            'late_grace_minutes' => $options['late_grace_minutes'] ?? 30,
            'status' => $options['schedule_status'] ?? ScheduleStatus::Published,
        ]);

        $assignment = ScheduleAssignment::create([
            'schedule_id' => $schedule->id,
            'guard_user_id' => $guard->id,
            'window_start_at' => $startsAt,
            'window_end_at' => $endsAt,
        ]);
        $assignment->routes()->create([
            'route_id' => $route->id,
            'expected_patrol_count' => $options['expected_patrol_count'] ?? 1,
            'sort_order' => 0,
        ]);

        return [
            'assignment' => $assignment,
            'route' => $route,
            'checkpoints' => $checkpoints,
        ];
    }
}
