<?php

namespace Tests\Feature\Admin;

use App\Models\Checkpoint;
use App\Models\Incident;
use App\Models\PatrolEvent;
use App\Models\PatrolSession;
use Illuminate\Support\Str;
use Tests\Feature\Mobile\MobileTestCase;

class ReportsTest extends MobileTestCase
{
    private const CSV_HEADER = 'section,period,guard,route,schedules,assignments,patrol_sessions,completed_sessions,completion_rate,checkpoints_expected,checkpoints_visited,checkpoint_visit_rate,sequence_violations,incidents,resolved_incidents,avg_resolution_minutes,execution_status,target_rounds,completed_rounds,patrol_sessions_detail,force_complete_reason';

    public function test_report_computes_summary_metrics_from_filtered_data(): void
    {
        [$guard, $device, $guardToken] = $this->guardWithDevice();
        ['assignment' => $assignment, 'checkpoints' => $checkpoints] = $this->publishedAssignment($guard, ['checkpoint_count' => 1]);
        $dutyId = $this->withToken($guardToken)
            ->postJson('/api/v1/duty-sessions/start', ['assignment_id' => $assignment->id])
            ->assertCreated()->json('data.id');
        $sessionId = $this->withToken($guardToken)
            ->postJson('/api/v1/patrol-sessions', ['duty_session_id' => $dutyId])
            ->assertCreated()->json('data.id');
        $session = PatrolSession::findOrFail($sessionId);
        $session->sessionCheckpoints()->firstOrFail()->update(['status' => 'visited']);

        PatrolEvent::create([
            'patrol_session_id' => $session->id,
            'duty_session_id' => $session->duty_session_id,
            'actor_user_id' => $guard->id,
            'device_id' => $device->id,
            'local_sequence' => 1,
            'event_type' => 'checkpoint.scanned',
            'validation_status' => 'rejected',
            'validation_reason' => 'FIXED_ROUTE_ORDER_VIOLATION',
            'occurred_at_device' => now(),
            'received_at_server' => now(),
        ]);

        $incidentId = $this->withToken($guardToken)
            ->postJson('/api/v1/incidents', ['title' => 'x', 'description' => 'y'])
            ->assertCreated()->json('data.id');
        $incident = Incident::findOrFail($incidentId);
        $incident->forceFill([
            'status' => 'resolved',
            'resolved_at' => $incident->received_at_server->copy()->addMinutes(30),
        ])->save();

        [, $supervisorToken] = $this->supervisorWithToken();
        $from = now()->subDay()->toDateString();
        $to = now()->addDay()->toDateString();

        $this->withToken($supervisorToken)
            ->getJson("/api/v1/admin/reports/operations?from={$from}&to={$to}")
            ->assertOk()
            ->assertJsonPath('data.range.from', $from)
            ->assertJsonPath('data.range.to', $to)
            ->assertJsonPath('data.summary.schedules', 1)
            ->assertJsonPath('data.summary.assignments', 1)
            ->assertJsonPath('data.summary.patrol_sessions', 1)
            ->assertJsonPath('data.summary.completed_sessions', 0)
            ->assertJsonPath('data.summary.completion_rate', 0)
            ->assertJsonPath('data.summary.checkpoints_expected', 1)
            ->assertJsonPath('data.summary.checkpoints_visited', 1)
            ->assertJsonPath('data.summary.checkpoint_visit_rate', 100)
            ->assertJsonPath('data.summary.sequence_violations', 1)
            ->assertJsonPath('data.summary.incidents', 1)
            ->assertJsonPath('data.summary.resolved_incidents', 1)
            ->assertJsonPath('data.summary.avg_resolution_minutes', 30)
            ->assertJsonPath('data.by_guard.0.guard_user_id', $guard->id)
            ->assertJsonPath('data.by_route.0.route_id', $assignment->routes()->firstOrFail()->route_id)
            ->assertJsonPath('data.assignment_execution.rows.0.execution_status', 'patrolling')
            ->assertJsonPath('data.assignment_execution.rows.0.target_rounds', 1)
            ->assertJsonPath('data.assignment_execution.rows.0.completed_rounds', 0)
            ->assertJsonCount(1, 'data.incidents_by_category')
            ->assertJsonCount(1, 'data.incidents_by_priority');

        $buildingId = Checkpoint::findOrFail($checkpoints[0]->id)->zone->building_id;

        $this->withToken($supervisorToken)
            ->getJson("/api/v1/admin/reports/operations?from={$from}&to={$to}&guard_user_id={$guard->id}")
            ->assertOk()
            ->assertJsonPath('data.summary.patrol_sessions', 1)
            ->assertJsonPath('data.summary.incidents', 1);

        $this->withToken($supervisorToken)
            ->getJson("/api/v1/admin/reports/operations?from={$from}&to={$to}&guard_user_id=".Str::uuid())
            ->assertOk()
            ->assertJsonPath('data.summary.patrol_sessions', 0)
            ->assertJsonPath('data.summary.schedules', 0)
            ->assertJsonPath('data.summary.incidents', 0);

        $this->withToken($supervisorToken)
            ->getJson("/api/v1/admin/reports/operations?from={$from}&to={$to}&building_id={$buildingId}")
            ->assertOk()
            ->assertJsonPath('data.summary.patrol_sessions', 1)
            // The incident has no building_id, so it is excluded by the building filter.
            ->assertJsonPath('data.summary.incidents', 0);

        $this->withToken($supervisorToken)
            ->getJson("/api/v1/admin/reports/operations?from={$from}&to={$to}&route_id={$assignment->routes()->firstOrFail()->route_id}")
            ->assertOk()
            ->assertJsonPath('data.summary.patrol_sessions', 1)
            // Incidents without a patrol session are excluded by the route filter.
            ->assertJsonPath('data.summary.incidents', 0);
    }

    public function test_report_requires_a_valid_range(): void
    {
        [, $supervisorToken] = $this->supervisorWithToken();

        $this->withToken($supervisorToken)
            ->getJson('/api/v1/admin/reports/operations?from=2026-12-10&to=2026-12-01')
            ->assertStatus(422);

        $this->withToken($supervisorToken)
            ->getJson('/api/v1/admin/reports/operations')
            ->assertStatus(422);
    }

    public function test_csv_export_uses_the_same_filters_and_escapes_cells(): void
    {
        [$guard, , $guardToken] = $this->guardWithDevice();
        ['assignment' => $assignment] = $this->publishedAssignment($guard, ['checkpoint_count' => 1]);
        $dutyId = $this->withToken($guardToken)
            ->postJson('/api/v1/duty-sessions/start', ['assignment_id' => $assignment->id])
            ->assertCreated()->json('data.id');
        $this->withToken($guardToken)
            ->postJson('/api/v1/patrol-sessions', ['duty_session_id' => $dutyId])
            ->assertCreated();

        [, $supervisorToken] = $this->supervisorWithToken();
        $from = now()->subDay()->toDateString();
        $to = now()->addDay()->toDateString();

        $response = $this->withToken($supervisorToken)
            ->get("/api/v1/admin/reports/operations?from={$from}&to={$to}&format=csv")
            ->assertOk()
            ->assertHeader('content-type', 'text/csv; charset=UTF-8');

        $this->assertStringContainsString('attachment; filename="operations-', $response->headers->get('content-disposition'));

        $lines = preg_split('/\r?\n/', trim($response->getContent()));
        $this->assertSame(self::CSV_HEADER, $lines[0]);
        $this->assertStringStartsWith('summary,,', $lines[1]);

        $columnCount = count(explode(',', self::CSV_HEADER));
        foreach (array_slice($lines, 1) as $line) {
            $this->assertCount($columnCount, str_getcsv($line));
        }
    }

    public function test_closed_incident_without_resolved_at_counts_as_resolved_but_not_in_average(): void
    {
        [$guard, , $guardToken] = $this->guardWithDevice();
        $incidentId = $this->withToken($guardToken)
            ->postJson('/api/v1/incidents', ['title' => 'x', 'description' => 'y'])
            ->assertCreated()->json('data.id');
        Incident::findOrFail($incidentId)->forceFill(['status' => 'closed', 'resolved_at' => null])->save();

        [, $supervisorToken] = $this->supervisorWithToken();
        $from = now()->subDay()->toDateString();
        $to = now()->addDay()->toDateString();

        // Ruling: resolved_incidents follows spec §8.7 (status resolved/closed);
        // the average only uses incidents that actually have resolved_at.
        $this->withToken($supervisorToken)
            ->getJson("/api/v1/admin/reports/operations?from={$from}&to={$to}")
            ->assertOk()
            ->assertJsonPath('data.summary.resolved_incidents', 1)
            ->assertJsonPath('data.summary.avg_resolution_minutes', 0);
    }

    public function test_guard_cannot_read_reports(): void
    {
        [, $guardToken] = $this->guardWithToken();

        $this->withToken($guardToken)
            ->getJson('/api/v1/admin/reports/operations?from=2026-12-01&to=2026-12-09')
            ->assertForbidden();
    }
}
