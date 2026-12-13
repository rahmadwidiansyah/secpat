<?php

namespace Tests\Feature\Mobile;

use Illuminate\Support\Str;

class SyncTest extends MobileTestCase
{
    public function test_push_accepts_a_patrol_event_and_reports_a_server_change_id(): void
    {
        [$guard, $device, $token] = $this->guardWithDevice();
        ['assignment' => $assignment, 'checkpoints' => $checkpoints] = $this->publishedAssignment($guard);
        $patrolId = $this->startPatrol($token, $assignment->id);
        $event = $this->scanPayload($patrolId, $checkpoints[0]->id, 1);

        $response = $this->withToken($token)
            ->postJson('/api/v1/sync/push', $this->pushBody($device->id, [$event]))
            ->assertOk()
            ->assertJsonPath('results.0.event_id', $event['event_id'])
            ->assertJsonPath('results.0.status', 'accepted')
            ->assertJsonPath('results.0.retryable', false);

        $this->assertIsInt($response->json('results.0.server_change_id'));
        $this->assertIsInt($response->json('next_pull_cursor'));
        $this->assertSame($event['event_id'], $response->json('results.0.event_id'));
        $this->assertIsString($response->json('results.0.server_event_id'));
        $this->assertDatabaseHas('patrol_events', [
            'id' => $response->json('results.0.server_event_id'),
        ]);
    }

    public function test_push_is_idempotent_for_identical_events(): void
    {
        [$guard, $device, $token] = $this->guardWithDevice();
        ['assignment' => $assignment, 'checkpoints' => $checkpoints] = $this->publishedAssignment($guard);
        $patrolId = $this->startPatrol($token, $assignment->id);
        $event = $this->scanPayload($patrolId, $checkpoints[0]->id, 1);

        $accepted = $this->withToken($token)
            ->postJson('/api/v1/sync/push', $this->pushBody($device->id, [$event]))
            ->assertOk();

        $this->withToken($token)
            ->postJson('/api/v1/sync/push', $this->pushBody($device->id, [$event]))
            ->assertOk()
            ->assertJsonPath('results.0.status', 'duplicate')
            ->assertJsonPath('results.0.server_event_id', $accepted->json('results.0.server_event_id'));

        $this->assertDatabaseCount('patrol_events', 1);
    }

    public function test_push_rejects_a_fixed_route_order_violation_without_failing_the_batch(): void
    {
        [$guard, $device, $token] = $this->guardWithDevice();
        ['assignment' => $assignment, 'checkpoints' => $checkpoints] = $this->publishedAssignment($guard);
        $patrolId = $this->startPatrol($token, $assignment->id);

        $bad = $this->scanPayload($patrolId, $checkpoints[1]->id, 1);
        $good = $this->scanPayload($patrolId, $checkpoints[0]->id, 2);

        $this->withToken($token)
            ->postJson('/api/v1/sync/push', $this->pushBody($device->id, [$bad, $good]))
            ->assertOk()
            ->assertJsonPath('results.0.status', 'rejected')
            ->assertJsonPath('results.0.error_code', 'FIXED_ROUTE_ORDER_VIOLATION')
            ->assertJsonPath('results.0.retryable', false)
            ->assertJsonPath('results.1.status', 'accepted');
    }

    public function test_push_rejects_a_device_mismatch(): void
    {
        [$guard, $device, $token] = $this->guardWithDevice();
        ['assignment' => $assignment, 'checkpoints' => $checkpoints] = $this->publishedAssignment($guard);
        $patrolId = $this->startPatrol($token, $assignment->id);

        $this->withToken($token)
            ->postJson('/api/v1/sync/push', $this->pushBody((string) Str::uuid(), [$this->scanPayload($patrolId, $checkpoints[0]->id, 1)]))
            ->assertStatus(403)
            ->assertJsonPath('code', 'DEVICE_MISMATCH');
    }

    public function test_pull_returns_changes_after_a_cursor_with_pagination(): void
    {
        [$guard, $device, $token] = $this->guardWithDevice();
        ['assignment' => $assignment, 'checkpoints' => $checkpoints] = $this->publishedAssignment($guard);
        $patrolId = $this->startPatrol($token, $assignment->id);

        $this->withToken($token)
            ->postJson('/api/v1/sync/push', $this->pushBody($device->id, [$this->scanPayload($patrolId, $checkpoints[0]->id, 1)]))
            ->assertOk();

        $response = $this->withToken($token)
            ->getJson('/api/v1/sync/pull?cursor=0&limit=1')
            ->assertOk()
            ->assertJsonPath('from_cursor', 0)
            ->assertJsonPath('has_more', true)
            ->assertJsonCount(1, 'changes');

        $firstCursor = $response->json('changes.0.change_id');
        $this->assertIsInt($firstCursor);
        $this->assertSame($firstCursor, $response->json('next_cursor'));
        $this->assertContains($response->json('changes.0.entity_type'), ['duty_session', 'patrol_session']);
        $this->assertSame('upsert', $response->json('changes.0.operation'));

        $second = $this->withToken($token)
            ->getJson('/api/v1/sync/pull?cursor='.$firstCursor.'&limit=50')
            ->assertOk()
            ->assertJsonPath('has_more', false);

        $this->assertNotEmpty($second->json('changes'));
        $this->assertGreaterThan($firstCursor, $second->json('next_cursor'));

        $this->withToken($token)
            ->getJson('/api/v1/sync/pull?cursor='.$second->json('next_cursor').'&limit=50')
            ->assertOk()
            ->assertJsonCount(0, 'changes');
    }

    public function test_push_rejects_payload_hash_mismatch_for_the_same_event_id(): void
    {
        [$guard, $device, $token] = $this->guardWithDevice();
        ['assignment' => $assignment, 'checkpoints' => $checkpoints] = $this->publishedAssignment($guard);
        $patrolId = $this->startPatrol($token, $assignment->id);
        $event = $this->scanPayload($patrolId, $checkpoints[0]->id, 1);

        $this->withToken($token)
            ->postJson('/api/v1/sync/push', $this->pushBody($device->id, [$event]))
            ->assertOk();

        $changed = $event;
        $changed['payload_hash'] = str_repeat('b', 64);

        $this->withToken($token)
            ->postJson('/api/v1/sync/push', $this->pushBody($device->id, [$changed]))
            ->assertOk()
            ->assertJsonPath('results.0.status', 'rejected')
            ->assertJsonPath('results.0.error_code', 'EVENT_ID_PAYLOAD_MISMATCH');

        $this->assertDatabaseHas('audit_logs', ['action' => 'sync.event_payload_mismatch']);
    }

    public function test_push_rejects_duplicate_local_sequence_for_a_different_event(): void
    {
        [$guard, $device, $token] = $this->guardWithDevice();
        ['assignment' => $assignment, 'checkpoints' => $checkpoints] = $this->publishedAssignment($guard);
        $patrolId = $this->startPatrol($token, $assignment->id);
        $first = $this->scanPayload($patrolId, $checkpoints[0]->id, 1);

        $this->withToken($token)
            ->postJson('/api/v1/sync/push', $this->pushBody($device->id, [$first]))
            ->assertOk();

        $second = $this->scanPayload($patrolId, $checkpoints[0]->id, 1);

        $this->withToken($token)
            ->postJson('/api/v1/sync/push', $this->pushBody($device->id, [$second]))
            ->assertOk()
            ->assertJsonPath('results.0.status', 'rejected')
            ->assertJsonPath('results.0.error_code', 'INVALID_SEQUENCE');
    }

    public function test_pull_returns_cursor_expired_for_a_cursor_beyond_the_feed(): void
    {
        [, , $token] = $this->guardWithDevice();

        $this->withToken($token)
            ->getJson('/api/v1/sync/pull?cursor=999999')
            ->assertStatus(422)
            ->assertJsonPath('code', 'CURSOR_EXPIRED');
    }

    public function test_pull_does_not_leak_another_guards_patrol_changes(): void
    {
        [$guardA, , $tokenA] = $this->guardWithDevice();
        [$guardB, $deviceB, $tokenB] = $this->guardWithDevice();

        // Guard B produces changes.
        ['assignment' => $assignmentB, 'checkpoints' => $checkpointsB] = $this->publishedAssignment($guardB);
        $patrolB = $this->startPatrol($tokenB, $assignmentB->id);
        $this->withToken($tokenB)
            ->postJson('/api/v1/sync/push', $this->pushBody($deviceB->id, [$this->scanPayload($patrolB, $checkpointsB[0]->id, 1)]))
            ->assertOk();

        // Guard A pulls; must not see guard B's patrol_session.
        $changes = $this->withToken($tokenA)
            ->getJson('/api/v1/sync/pull?cursor=0&limit=200')
            ->assertOk()
            ->json('changes');

        foreach ($changes as $change) {
            if ($change['entity_type'] === 'patrol_session') {
                $this->assertSame($guardA->id, $change['payload']['guard_user_id']);
            }
        }
    }

    public function test_sync_status_returns_device_cursor(): void
    {
        [, $device, $token] = $this->guardWithDevice();

        $this->withToken($token)
            ->getJson('/api/v1/sync/pull?cursor=0')
            ->assertOk();

        $this->withToken($token)
            ->getJson('/api/v1/sync/status')
            ->assertOk()
            ->assertJsonPath('data.device_id', $device->id)
            ->assertJsonPath('data.last_pull_cursor', 0);
    }

    /**
     * @return array<string, mixed>
     */
    private function pushBody(string $deviceId, array $events): array
    {
        return [
            'sync_batch_id' => (string) Str::uuid(),
            'device_id' => $deviceId,
            'installation_id' => (string) Str::uuid(),
            'client_version' => '1.0.0',
            'events' => $events,
        ];
    }

    private function startPatrol(string $token, string $assignmentId): string
    {
        $dutyId = $this->withToken($token)
            ->postJson('/api/v1/duty-sessions/start', ['assignment_id' => $assignmentId])
            ->assertCreated()->json('data.id');

        return $this->withToken($token)
            ->postJson('/api/v1/patrol-sessions', ['duty_session_id' => $dutyId])
            ->assertCreated()->json('data.id');
    }

    /**
     * @return array<string, mixed>
     */
    private function scanPayload(string $patrolId, string $checkpointId, int $sequence): array
    {
        return [
            'event_id' => (string) Str::uuid(),
            'event_type' => 'patrol.checkpoint_scanned',
            'schema_version' => 1,
            'local_sequence' => $sequence,
            'occurred_at' => now()->toIso8601String(),
            'recorded_at_device' => now()->toIso8601String(),
            'device_timezone' => 'Asia/Jakarta',
            'context' => [
                'patrol_session_id' => $patrolId,
                'checkpoint_id' => $checkpointId,
            ],
            'data' => [
                'checkpoint_id' => $checkpointId,
                'qr_signature_valid' => true,
            ],
            'payload_hash' => hash('sha256', $patrolId.$checkpointId.$sequence),
        ];
    }
}
