<?php

namespace Tests\Feature\Mobile;

use App\Models\PatrolEvent;
use Illuminate\Support\Str;

class CheckpointIntegrityTest extends MobileTestCase
{
    public function test_scan_without_gps_is_rejected_when_checkpoint_requires_it(): void
    {
        [$device, $token, $patrolId, $checkpointId] = $this->patrolWith([
            'latitude' => -7.05, 'longitude' => 110.4,
            'gps_required' => true, 'gps_radius_m' => 50,
        ]);

        $this->withToken($token)
            ->postJson('/api/v1/sync/push', $this->pushBody($device->id, [
                $this->scanPayload($patrolId, $checkpointId, 1),
            ]))
            ->assertOk()
            ->assertJsonPath('results.0.status', 'rejected')
            ->assertJsonPath('results.0.error_code', 'GPS_REQUIRED');

        $this->assertSame('GPS_REQUIRED', PatrolEvent::latest('created_at')->value('validation_reason'));
    }

    public function test_scan_outside_radius_is_rejected(): void
    {
        [$device, $token, $patrolId, $checkpointId] = $this->patrolWith([
            'latitude' => -7.05, 'longitude' => 110.4,
            'gps_required' => true, 'gps_radius_m' => 50,
        ]);

        // ~111 m south of the checkpoint, accuracy 5 m.
        $this->withToken($token)
            ->postJson('/api/v1/sync/push', $this->pushBody($device->id, [
                $this->scanPayload($patrolId, $checkpointId, 1, gps: [
                    'latitude' => -7.0510, 'longitude' => 110.4, 'accuracy_meters' => 5,
                ]),
            ]))
            ->assertOk()
            ->assertJsonPath('results.0.status', 'rejected')
            ->assertJsonPath('results.0.error_code', 'OUTSIDE_GEOFENCE');
    }

    public function test_scan_before_minimum_dwell_is_rejected(): void
    {
        [$device, $token, $patrolId, $checkpointId] = $this->patrolWith(
            ['latitude' => -7.05, 'longitude' => 110.4, 'gps_radius_m' => 50],
            ['minimum_dwell_seconds' => 30],
        );

        $this->withToken($token)
            ->postJson('/api/v1/sync/push', $this->pushBody($device->id, [
                $this->scanPayload($patrolId, $checkpointId, 1, gps: [
                    'latitude' => -7.0501, 'longitude' => 110.4, 'accuracy_meters' => 5,
                ], dwell: 5),
            ]))
            ->assertOk()
            ->assertJsonPath('results.0.status', 'rejected')
            ->assertJsonPath('results.0.error_code', 'MINIMUM_DWELL_NOT_MET');
    }

    public function test_scan_inside_radius_with_enough_dwell_is_accepted(): void
    {
        [$device, $token, $patrolId, $checkpointId] = $this->patrolWith(
            ['latitude' => -7.05, 'longitude' => 110.4, 'gps_radius_m' => 50],
            ['minimum_dwell_seconds' => 30],
        );

        $this->withToken($token)
            ->postJson('/api/v1/sync/push', $this->pushBody($device->id, [
                $this->scanPayload($patrolId, $checkpointId, 1, gps: [
                    'latitude' => -7.0501, 'longitude' => 110.4, 'accuracy_meters' => 5,
                ], dwell: 31),
            ]))
            ->assertOk()
            ->assertJsonPath('results.0.status', 'accepted');
    }

    /**
     * @return array{0: \App\Models\Device, 1: string, 2: string, 3: string}
     */
    private function patrolWith(array $checkpointAttrs, array $routeCheckpointAttrs = []): array
    {
        [$guard, $device, $token] = $this->guardWithDevice();
        ['assignment' => $assignment, 'route' => $route, 'checkpoints' => $checkpoints] = $this->publishedAssignment($guard);

        $checkpoints[0]->forceFill($checkpointAttrs)->save();
        if ($routeCheckpointAttrs !== []) {
            $route->checkpoints()->first()->forceFill($routeCheckpointAttrs)->save();
        }

        $patrolId = $this->startPatrol($token, $assignment->id);

        return [$device, $token, $patrolId, $checkpoints[0]->id];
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

    private function scanPayload(
        string $patrolId,
        string $checkpointId,
        int $sequence,
        ?array $gps = null,
        ?int $dwell = null,
    ): array {
        $data = ['checkpoint_id' => $checkpointId, 'qr_signature_valid' => true];
        if ($gps !== null) {
            $data['gps'] = $gps;
        }
        if ($dwell !== null) {
            $data['dwell_seconds'] = $dwell;
        }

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
            'data' => $data,
            'payload_hash' => hash('sha256', $patrolId.$checkpointId.$sequence),
        ];
    }
}
