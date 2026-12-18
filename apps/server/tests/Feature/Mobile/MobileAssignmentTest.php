<?php

namespace Tests\Feature\Mobile;

use App\Models\PatrolRoute;
use App\Models\PatrolSession;
use Illuminate\Support\Str;

class MobileAssignmentTest extends MobileTestCase
{
    public function test_patrol_runs_are_assigned_per_route_and_numbered_per_route(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        ['assignment' => $assignment, 'route' => $firstRoute, 'checkpoints' => $checkpoints] = $this->publishedAssignment($guard);
        $secondRoute = $this->secondRoute($guard->id, $checkpoints[0]->id);
        $assignment->routes()->create([
            'route_id' => $secondRoute->id,
            'expected_patrol_count' => 2,
            'sort_order' => 1,
        ]);

        $dutyId = $this->withToken($token)
            ->postJson('/api/v1/duty-sessions/start', ['assignment_id' => $assignment->id])
            ->assertCreated()->json('data.id');

        $first = $this->withToken($token)->postJson('/api/v1/patrol-sessions', [
            'duty_session_id' => $dutyId,
            'route_id' => $firstRoute->id,
        ])->assertCreated()
            ->assertJsonPath('data.route_id', $firstRoute->id)
            ->assertJsonPath('data.run_number', 1);

        $firstAssignmentRouteId = $assignment->routes()->where('route_id', $firstRoute->id)->value('id');
        $this->assertSame($firstAssignmentRouteId, $first->json('data.assignment_route_id'));

        // A second route cannot start while one patrol is in progress.
        $this->withToken($token)->postJson('/api/v1/patrol-sessions', [
            'duty_session_id' => $dutyId,
            'route_id' => $secondRoute->id,
        ])->assertCreated();
        $this->assertSame(1, PatrolSession::query()
            ->where('duty_session_id', $dutyId)
            ->where('status', 'in_progress')
            ->count());

        PatrolSession::findOrFail($first->json('data.id'))
            ->forceFill(['status' => 'completed', 'completed_at_server' => now()])
            ->save();

        $second = $this->withToken($token)->postJson('/api/v1/patrol-sessions', [
            'duty_session_id' => $dutyId,
            'route_id' => $secondRoute->id,
        ])->assertCreated()
            ->assertJsonPath('data.route_id', $secondRoute->id)
            ->assertJsonPath('data.run_number', 1);

        PatrolSession::findOrFail($second->json('data.id'))
            ->forceFill(['status' => 'completed', 'completed_at_server' => now()])
            ->save();

        $again = $this->withToken($token)->postJson('/api/v1/patrol-sessions', [
            'duty_session_id' => $dutyId,
            'route_id' => $firstRoute->id,
        ])->assertCreated()
            ->assertJsonPath('data.run_number', 2);

        $this->assertDatabaseHas('patrol_sessions', [
            'id' => $again->json('data.id'),
            'assignment_route_id' => $firstAssignmentRouteId,
        ]);
    }

    public function test_patrol_start_rejects_a_route_not_assigned(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        ['assignment' => $assignment, 'route' => $route, 'checkpoints' => $checkpoints] = $this->publishedAssignment($guard);
        $otherRoute = $this->secondRoute($guard->id, $checkpoints[0]->id);

        $dutyId = $this->withToken($token)
            ->postJson('/api/v1/duty-sessions/start', ['assignment_id' => $assignment->id])
            ->assertCreated()->json('data.id');

        $this->withToken($token)->postJson('/api/v1/patrol-sessions', [
            'duty_session_id' => $dutyId,
            'route_id' => $otherRoute->id,
        ])->assertStatus(422)->assertJsonPath('code', 'ROUTE_NOT_ASSIGNED');

        // Omitting route_id works when the assignment has exactly one route.
        $this->withToken($token)->postJson('/api/v1/patrol-sessions', [
            'duty_session_id' => $dutyId,
        ])->assertCreated()->assertJsonPath('data.route_id', $route->id);
    }

    public function test_my_schedules_returns_routes_with_completed_run_progress(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        ['assignment' => $assignment, 'route' => $firstRoute, 'checkpoints' => $checkpoints] = $this->publishedAssignment($guard, ['expected_patrol_count' => 2]);
        $secondRoute = $this->secondRoute($guard->id, $checkpoints[0]->id);
        $assignment->routes()->create([
            'route_id' => $secondRoute->id,
            'expected_patrol_count' => 1,
            'sort_order' => 1,
        ]);

        $dutyId = $this->withToken($token)
            ->postJson('/api/v1/duty-sessions/start', ['assignment_id' => $assignment->id])
            ->assertCreated()->json('data.id');

        $session = $this->withToken($token)->postJson('/api/v1/patrol-sessions', [
            'duty_session_id' => $dutyId,
            'route_id' => $firstRoute->id,
        ])->assertCreated();

        PatrolSession::findOrFail($session->json('data.id'))
            ->forceFill(['status' => 'completed', 'completed_at_server' => now()])
            ->save();

        $this->withToken($token)->getJson('/api/v1/my/schedules')
            ->assertOk()
            ->assertJsonCount(2, 'data.0.routes')
            ->assertJsonPath('data.0.routes.0.route_id', $firstRoute->id)
            ->assertJsonPath('data.0.routes.0.route_name', $firstRoute->name)
            ->assertJsonPath('data.0.routes.0.expected_patrol_count', 2)
            ->assertJsonPath('data.0.routes.0.sequence_mode', 'fixed')
            ->assertJsonPath('data.0.routes.0.route_version', 1)
            ->assertJsonPath('data.0.routes.0.completed_runs', 1)
            ->assertJsonPath('data.0.routes.1.route_id', $secondRoute->id)
            ->assertJsonPath('data.0.routes.1.completed_runs', 0);
    }

    private function secondRoute(string $userId, string $checkpointId): PatrolRoute
    {
        $route = PatrolRoute::create([
            'code' => 'R-'.Str::upper(Str::random(5)),
            'name' => 'Rute Kedua',
            'sequence_mode' => 'fixed',
            'selfie_min' => 0,
            'selfie_max' => 0,
            'created_by_user_id' => $userId,
        ]);

        $route->checkpoints()->create([
            'checkpoint_id' => $checkpointId,
            'sequence_order' => 1,
            'is_required' => true,
            'photo_required' => false,
        ]);

        return $route;
    }
}
