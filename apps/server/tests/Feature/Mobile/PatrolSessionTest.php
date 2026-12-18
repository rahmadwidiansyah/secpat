<?php

namespace Tests\Feature\Mobile;

use App\Models\Checkpoint;
use App\Models\CheckpointChecklistItem;
use App\Models\Device;
use App\Models\FaceVerification;
use App\Models\MediaAsset;
use App\Models\PatrolEvent;
use App\Models\PatrolEventMedia;
use App\Models\PatrolSession;
use App\Models\User;
use App\Models\Zone;
use Illuminate\Support\Str;

class PatrolSessionTest extends MobileTestCase
{
    public function test_guard_can_start_a_patrol_session_and_receives_an_immutable_snapshot(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        ['assignment' => $assignment, 'route' => $route, 'checkpoints' => $checkpoints] = $this->publishedAssignment($guard);
        $dutyId = $this->startDuty($token, $assignment->id);

        $response = $this->withToken($token)
            ->postJson('/api/v1/patrol-sessions', [
                'duty_session_id' => $dutyId,
                'started_at_device' => now()->toIso8601String(),
            ])
            ->assertCreated()
            ->assertJsonPath('data.status', 'in_progress')
            ->assertJsonPath('data.sequence_mode_snapshot', 'fixed')
            ->assertJsonPath('data.route_version_snapshot', $route->version)
            ->assertJsonPath('data.run_number', 1)
            ->assertJsonCount(2, 'data.session_checkpoints');

        $this->assertSame($checkpoints[0]->id, $response->json('data.session_checkpoints.0.checkpoint_id'));

        // Master changes after start must not rewrite the snapshot.
        $route->forceFill(['name' => 'Changed After Start', 'version' => 99])->save();

        $this->withToken($token)
            ->getJson("/api/v1/patrol-sessions/{$response->json('data.id')}")
            ->assertOk()
            ->assertJsonPath('data.route_version_snapshot', $route->version - 98)
            ->assertJsonPath('data.session_checkpoints.0.checkpoint_name_snapshot', 'Titik 1');
    }

    public function test_patrol_session_sync_payload_carries_the_server_selfie_challenge_plan(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        ['assignment' => $assignment, 'route' => $route, 'checkpoints' => $checkpoints] = $this->publishedAssignment($guard, ['checkpoint_count' => 1]);
        $checkpoints[0]->forceFill(['selfie_eligible' => true])->save();
        $route->forceFill(['selfie_min' => 1, 'selfie_max' => 1])->save();
        $dutyId = $this->startDuty($token, $assignment->id);

        $this->withToken($token)
            ->postJson('/api/v1/patrol-sessions', ['duty_session_id' => $dutyId])
            ->assertCreated();

        $change = \App\Models\SyncChange::where('entity_type', 'patrol_session')->latest('cursor')->firstOrFail();

        $this->assertSame([$checkpoints[0]->id], $change->payload['selfie_challenges']);
    }

    public function test_client_selfie_plan_is_stored_verbatim_when_within_bounds(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        ['assignment' => $assignment, 'route' => $route, 'checkpoints' => $checkpoints] = $this->publishedAssignment($guard);
        $checkpoints[0]->forceFill(['selfie_eligible' => true])->save();
        $checkpoints[1]->forceFill(['selfie_eligible' => true])->save();
        $route->forceFill(['selfie_min' => 0, 'selfie_max' => 2])->save();
        $dutyId = $this->startDuty($token, $assignment->id);

        $response = $this->withToken($token)
            ->postJson('/api/v1/patrol-sessions', [
                'duty_session_id' => $dutyId,
                'selfie_challenges' => [$checkpoints[1]->id],
            ])
            ->assertCreated();

        $session = PatrolSession::findOrFail($response->json('data.id'));
        $this->assertSame([$checkpoints[1]->id], $session->route_snapshot['selfie_challenges']);
    }

    public function test_client_selfie_plan_is_truncated_above_the_maximum(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        ['assignment' => $assignment, 'route' => $route, 'checkpoints' => $checkpoints] = $this->publishedAssignment($guard);
        $checkpoints[0]->forceFill(['selfie_eligible' => true])->save();
        $checkpoints[1]->forceFill(['selfie_eligible' => true])->save();
        $route->forceFill(['selfie_min' => 0, 'selfie_max' => 1])->save();
        $dutyId = $this->startDuty($token, $assignment->id);

        $response = $this->withToken($token)
            ->postJson('/api/v1/patrol-sessions', [
                'duty_session_id' => $dutyId,
                'selfie_challenges' => [$checkpoints[0]->id, $checkpoints[1]->id],
            ])
            ->assertCreated();

        $session = PatrolSession::findOrFail($response->json('data.id'));
        $this->assertSame([$checkpoints[0]->id], $session->route_snapshot['selfie_challenges']);
    }

    public function test_client_selfie_plan_is_not_filled_up_by_the_server(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        ['assignment' => $assignment, 'route' => $route, 'checkpoints' => $checkpoints] = $this->publishedAssignment($guard);
        $checkpoints[0]->forceFill(['selfie_eligible' => true])->save();
        $checkpoints[1]->forceFill(['selfie_eligible' => true])->save();
        $route->forceFill(['selfie_min' => 2, 'selfie_max' => 2])->save();
        $dutyId = $this->startDuty($token, $assignment->id);

        $response = $this->withToken($token)
            ->postJson('/api/v1/patrol-sessions', [
                'duty_session_id' => $dutyId,
                'selfie_challenges' => [$checkpoints[0]->id],
            ])
            ->assertCreated();

        $session = PatrolSession::findOrFail($response->json('data.id'));
        $this->assertSame([$checkpoints[0]->id], $session->route_snapshot['selfie_challenges']);
    }

    public function test_client_selfie_plan_drops_ineligible_checkpoints_without_replacing_them(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        ['assignment' => $assignment, 'route' => $route, 'checkpoints' => $checkpoints] = $this->publishedAssignment($guard);
        $checkpoints[0]->forceFill(['selfie_eligible' => true])->save();
        $checkpoints[1]->forceFill(['selfie_eligible' => false])->save();
        $route->forceFill(['selfie_min' => 1, 'selfie_max' => 1])->save();
        $dutyId = $this->startDuty($token, $assignment->id);

        $response = $this->withToken($token)
            ->postJson('/api/v1/patrol-sessions', [
                'duty_session_id' => $dutyId,
                'selfie_challenges' => [$checkpoints[1]->id],
            ])
            ->assertCreated();

        $session = PatrolSession::findOrFail($response->json('data.id'));
        $this->assertSame([], $session->route_snapshot['selfie_challenges']);
    }

    public function test_patrol_start_is_idempotent_for_an_in_progress_session_on_the_same_duty(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        ['assignment' => $assignment] = $this->publishedAssignment($guard);
        $dutyId = $this->startDuty($token, $assignment->id);

        $first = $this->withToken($token)
            ->postJson('/api/v1/patrol-sessions', ['duty_session_id' => $dutyId])
            ->assertCreated();

        // A retried start (lost response, app restart) must return the same
        // session instead of a 409 that the client retries forever.
        $second = $this->withToken($token)
            ->postJson('/api/v1/patrol-sessions', ['duty_session_id' => $dutyId])
            ->assertCreated()
            ->assertJsonPath('data.id', $first->json('data.id'));

        $this->assertDatabaseCount('patrol_sessions', 1);
        $this->assertSame($first->json('data.id'), $second->json('data.id'));
    }

    public function test_patrol_start_requires_an_active_duty_session(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        ['assignment' => $assignment] = $this->publishedAssignment($guard);
        $dutyId = $this->startDuty($token, $assignment->id);

        $this->withToken($token)
            ->postJson("/api/v1/duty-sessions/{$dutyId}/end")
            ->assertOk();

        $this->withToken($token)
            ->postJson('/api/v1/patrol-sessions', ['duty_session_id' => $dutyId])
            ->assertStatus(422)
            ->assertJsonPath('code', 'DUTY_SESSION_NOT_ACTIVE');
    }

    public function test_guard_cannot_start_a_patrol_on_another_guards_duty_session(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        $otherGuard = $this->guardUser();
        ['assignment' => $assignment] = $this->publishedAssignment($otherGuard);
        $otherDutyId = $this->startDutyFor($otherGuard, $assignment->id);

        $this->withToken($token)
            ->postJson('/api/v1/patrol-sessions', ['duty_session_id' => $otherDutyId])
            ->assertStatus(403)
            ->assertJsonPath('code', 'DUTY_SESSION_NOT_OWNED');
    }

    public function test_fixed_route_rejects_a_scan_that_skips_a_required_checkpoint(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        ['assignment' => $assignment, 'checkpoints' => $checkpoints] = $this->publishedAssignment($guard);
        $patrolId = $this->startPatrol($token, $assignment->id);

        $response = $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/events", $this->scanPayload($patrolId, $checkpoints[1]->id, 1))
            ->assertStatus(422)
            ->assertJsonPath('data.status', 'rejected')
            ->assertJsonPath('data.error_code', 'FIXED_ROUTE_ORDER_VIOLATION');

        $this->assertNotNull($response->json('data.event_id'));

        $this->assertDatabaseHas('patrol_session_checkpoints', [
            'patrol_session_id' => $patrolId,
            'checkpoint_id' => $checkpoints[1]->id,
            'status' => 'pending',
        ]);
    }

    public function test_skipping_a_checkpoint_with_a_reason_allows_the_next_fixed_route_scan(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        ['assignment' => $assignment, 'checkpoints' => $checkpoints] = $this->publishedAssignment($guard);
        $patrolId = $this->startPatrol($token, $assignment->id);

        $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/events", [
                'event_id' => (string) Str::uuid(),
                'event_type' => 'patrol.checkpoint_skipped',
                'schema_version' => 1,
                'local_sequence' => 1,
                'occurred_at' => now()->toIso8601String(),
                'context' => [
                    'patrol_session_id' => $patrolId,
                    'checkpoint_id' => $checkpoints[0]->id,
                ],
                'data' => [
                    'checkpoint_id' => $checkpoints[0]->id,
                    'reason' => 'QR rusak / tidak terbaca',
                ],
            ])
            ->assertCreated()
            ->assertJsonPath('data.status', 'accepted');

        $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/events", $this->scanPayload($patrolId, $checkpoints[1]->id, 2))
            ->assertCreated()
            ->assertJsonPath('data.status', 'accepted')
            ->assertJsonPath('data.validation_status', 'valid');
    }

    public function test_flexible_route_allows_any_visit_order(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        ['assignment' => $assignment, 'checkpoints' => $checkpoints] = $this->publishedAssignment($guard, [
            'sequence_mode' => 'flexible',
        ]);
        $patrolId = $this->startPatrol($token, $assignment->id);

        $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/events", $this->scanPayload($patrolId, $checkpoints[1]->id, 1))
            ->assertCreated()
            ->assertJsonPath('data.status', 'accepted');
    }

    public function test_scan_of_a_checkpoint_outside_the_snapshot_is_rejected(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        ['assignment' => $assignment] = $this->publishedAssignment($guard);
        $patrolId = $this->startPatrol($token, $assignment->id);

        $foreign = Checkpoint::create([
            'zone_id' => Zone::first()->id,
            'code' => 'FOREIGN-'.Str::upper(Str::random(5)),
            'name' => 'Foreign',
        ]);

        $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/events", $this->scanPayload($patrolId, $foreign->id, 1))
            ->assertStatus(422)
            ->assertJsonPath('data.error_code', 'CHECKPOINT_NOT_IN_SESSION');
    }

    public function test_checklist_results_are_persisted(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        ['assignment' => $assignment, 'checkpoints' => $checkpoints] = $this->publishedAssignment($guard);

        $item = CheckpointChecklistItem::create([
            'checkpoint_id' => $checkpoints[0]->id,
            'item_key' => 'lampu',
            'label' => 'Lampu menyala',
        ]);

        $patrolId = $this->startPatrol($token, $assignment->id);

        $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/events", [
                'event_id' => (string) Str::uuid(),
                'event_type' => 'checklist.submitted',
                'schema_version' => 1,
                'local_sequence' => 1,
                'occurred_at' => now()->toIso8601String(),
                'context' => [
                    'patrol_session_id' => $patrolId,
                    'checkpoint_id' => $checkpoints[0]->id,
                ],
                'data' => [
                    'checkpoint_id' => $checkpoints[0]->id,
                    'results' => [
                        ['item_key' => 'lampu', 'result' => 'pass', 'note' => 'OK'],
                    ],
                ],
            ])
            ->assertCreated();

        $this->assertDatabaseHas('patrol_checklist_results', [
            'checklist_item_id' => $item->id,
            'item_key_snapshot' => 'lampu',
            'result' => 'pass',
        ]);
    }

    public function test_guard_can_complete_a_patrol_when_all_required_checkpoints_are_visited(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        ['assignment' => $assignment, 'checkpoints' => $checkpoints] = $this->publishedAssignment($guard);
        $patrolId = $this->startPatrol($token, $assignment->id);

        foreach ($checkpoints as $index => $checkpoint) {
            $this->withToken($token)
                ->postJson("/api/v1/patrol-sessions/{$patrolId}/events", $this->scanPayload($patrolId, $checkpoint->id, $index + 1))
                ->assertCreated();
        }

        $first = $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/complete", [
                'completed_at_device' => now()->toIso8601String(),
            ])
            ->assertOk()
            ->assertJsonPath('data.status', 'completed')
            ->assertJsonPath('data.completion_summary.visited', 2)
            ->assertJsonPath('data.completion_summary.pending', 0);

        // A lost response makes the client retry; completion must be idempotent
        // instead of returning a 422 that is retried forever.
        $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/complete")
            ->assertOk()
            ->assertJsonPath('data.id', $first->json('data.id'))
            ->assertJsonPath('data.status', 'completed');
    }

    public function test_completion_is_rejected_when_required_checkpoints_are_missing(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        ['assignment' => $assignment, 'checkpoints' => $checkpoints] = $this->publishedAssignment($guard);
        $patrolId = $this->startPatrol($token, $assignment->id);

        $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/complete")
            ->assertStatus(422)
            ->assertJsonPath('code', 'PATROL_INCOMPLETE')
            ->assertJsonPath('missing_checkpoint_ids', [$checkpoints[0]->id, $checkpoints[1]->id]);
    }

    public function test_completion_rejects_a_visited_photo_required_checkpoint_without_evidence(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        ['assignment' => $assignment, 'route' => $route, 'checkpoints' => $checkpoints] = $this->publishedAssignment($guard, ['checkpoint_count' => 1]);
        $route->checkpoints()->update(['photo_required' => true]);
        $patrolId = $this->startPatrol($token, $assignment->id);

        $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/events", $this->scanPayload($patrolId, $checkpoints[0]->id, 1))
            ->assertCreated();

        $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/complete")
            ->assertStatus(422)
            ->assertJsonPath('code', 'EVIDENCE_MISSING')
            ->assertJsonPath('data.checkpoints.0.checkpoint_id', $checkpoints[0]->id)
            ->assertJsonPath('data.checkpoints.0.missing', ['photo']);
    }

    public function test_completion_rejects_a_selfie_challenge_checkpoint_without_selfie(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        ['assignment' => $assignment, 'route' => $route, 'checkpoints' => $checkpoints] = $this->publishedAssignment($guard, ['checkpoint_count' => 1]);
        $checkpoints[0]->forceFill(['selfie_eligible' => true])->save();
        $route->forceFill(['selfie_min' => 1, 'selfie_max' => 1])->save();
        $patrolId = $this->startPatrol($token, $assignment->id);

        $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/events", $this->scanPayload($patrolId, $checkpoints[0]->id, 1))
            ->assertCreated();

        $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/complete")
            ->assertStatus(422)
            ->assertJsonPath('code', 'EVIDENCE_MISSING')
            ->assertJsonPath('data.checkpoints.0.missing', ['selfie']);
    }

    public function test_completion_accepts_a_photo_exception_with_a_reason(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        ['assignment' => $assignment, 'route' => $route, 'checkpoints' => $checkpoints] = $this->publishedAssignment($guard, ['checkpoint_count' => 1]);
        $route->checkpoints()->update(['photo_required' => true]);
        $patrolId = $this->startPatrol($token, $assignment->id);

        $payload = $this->scanPayload($patrolId, $checkpoints[0]->id, 1);
        $payload['data']['photo_status'] = 'unavailable';
        $payload['data']['photo_unavailable_reason'] = 'Kamera perangkat rusak';

        $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/events", $payload)
            ->assertCreated();

        $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/complete")
            ->assertOk()
            ->assertJsonPath('data.status', 'completed')
            ->assertJsonPath('data.completion_summary.photo_exceptions', 1);
    }

    public function test_completion_accepts_linked_photo_and_selfie_media(): void
    {
        [$guard, $device, $token] = $this->guardWithDevice();
        ['assignment' => $assignment, 'route' => $route, 'checkpoints' => $checkpoints] = $this->publishedAssignment($guard, ['checkpoint_count' => 1]);
        $route->checkpoints()->update(['photo_required' => true]);
        $checkpoints[0]->forceFill(['selfie_eligible' => true])->save();
        $route->forceFill(['selfie_min' => 1, 'selfie_max' => 1])->save();
        $patrolId = $this->startPatrol($token, $assignment->id);

        $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/events", $this->scanPayload($patrolId, $checkpoints[0]->id, 1))
            ->assertCreated();

        $event = PatrolEvent::query()->where('patrol_session_id', $patrolId)->firstOrFail();
        $this->linkMedia($guard->id, $device->id, $event->id, 'checkpoint_photo');
        $this->linkMedia($guard->id, $device->id, $event->id, 'random_selfie');

        $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/complete")
            ->assertOk()
            ->assertJsonPath('data.status', 'completed');
    }

    public function test_completion_does_not_require_a_selfie_for_a_skipped_challenge_checkpoint(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        ['assignment' => $assignment, 'route' => $route, 'checkpoints' => $checkpoints] = $this->publishedAssignment($guard);
        $checkpoints[0]->forceFill(['selfie_eligible' => false])->save();
        $checkpoints[1]->forceFill(['selfie_eligible' => true])->save();
        $route->forceFill(['selfie_min' => 1, 'selfie_max' => 1])->save();
        $patrolId = $this->startPatrol($token, $assignment->id);

        $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/events", $this->scanPayload($patrolId, $checkpoints[0]->id, 1))
            ->assertCreated();

        $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/events", [
                'event_id' => (string) Str::uuid(),
                'event_type' => 'patrol.checkpoint_skipped',
                'schema_version' => 1,
                'local_sequence' => 2,
                'occurred_at' => now()->toIso8601String(),
                'context' => [
                    'patrol_session_id' => $patrolId,
                    'checkpoint_id' => $checkpoints[1]->id,
                ],
                'data' => ['checkpoint_id' => $checkpoints[1]->id, 'reason' => 'Area terkunci'],
            ])
            ->assertCreated();

        $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/complete")
            ->assertOk()
            ->assertJsonPath('data.status', 'completed');
    }

    private function linkMedia(string $userId, string $deviceId, string $eventId, string $role): void
    {
        $asset = MediaAsset::create([
            'uploaded_by_user_id' => $userId,
            'device_id' => $deviceId,
            'storage_disk' => 'local',
            'storage_key' => 'media/'.Str::uuid().'/evidence.jpg',
            'original_filename' => 'evidence.jpg',
            'mime_type' => 'image/jpeg',
            'size_bytes' => 16,
            'sha256' => str_repeat('a', 64),
            'storage_status' => 'stored',
            'received_at_server' => now(),
        ]);

        PatrolEventMedia::create([
            'patrol_event_id' => $eventId,
            'media_asset_id' => $asset->id,
            'media_role' => $role,
        ]);
    }

    public function test_run_number_increments_for_successive_patrols_in_one_duty(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        ['assignment' => $assignment, 'checkpoints' => $checkpoints] = $this->publishedAssignment($guard);
        $dutyId = $this->startDuty($token, $assignment->id);

        $patrolId = $this->withToken($token)
            ->postJson('/api/v1/patrol-sessions', ['duty_session_id' => $dutyId])
            ->assertCreated()
            ->json('data.id');

        foreach ($checkpoints as $index => $checkpoint) {
            $this->withToken($token)
                ->postJson("/api/v1/patrol-sessions/{$patrolId}/events", $this->scanPayload($patrolId, $checkpoint->id, $index + 1))
                ->assertCreated();
        }

        $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/complete")
            ->assertOk();

        $this->withToken($token)
            ->postJson('/api/v1/patrol-sessions', ['duty_session_id' => $dutyId])
            ->assertCreated()
            ->assertJsonPath('data.run_number', 2);
    }

    public function test_checkpoint_scan_is_idempotent_by_event_id(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        ['assignment' => $assignment, 'checkpoints' => $checkpoints] = $this->publishedAssignment($guard);
        $patrolId = $this->startPatrol($token, $assignment->id);

        $payload = $this->scanPayload($patrolId, $checkpoints[0]->id, 1);

        $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/events", $payload)
            ->assertCreated();

        $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/events", $payload)
            ->assertOk()
            ->assertJsonPath('data.status', 'duplicate');

        $this->assertDatabaseCount('patrol_events', 1);
        $this->assertDatabaseHas('patrol_session_checkpoints', [
            'patrol_session_id' => $patrolId,
            'checkpoint_id' => $checkpoints[0]->id,
            'visit_count' => 1,
        ]);
    }

    public function test_rescanning_a_visited_checkpoint_is_recorded_as_a_warning(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        ['assignment' => $assignment, 'checkpoints' => $checkpoints] = $this->publishedAssignment($guard);
        $patrolId = $this->startPatrol($token, $assignment->id);

        $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/events", $this->scanPayload($patrolId, $checkpoints[0]->id, 1))
            ->assertCreated();

        $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/events", $this->scanPayload($patrolId, $checkpoints[0]->id, 2))
            ->assertCreated()
            ->assertJsonPath('data.status', 'accepted')
            ->assertJsonPath('data.validation_status', 'warning')
            ->assertJsonPath('data.validation_reason', 'CHECKPOINT_REVISITED');

        $this->assertDatabaseHas('patrol_session_checkpoints', [
            'patrol_session_id' => $patrolId,
            'checkpoint_id' => $checkpoints[0]->id,
            'visit_count' => 2,
        ]);
    }

    public function test_guard_cannot_view_another_guards_patrol_session(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        $otherGuard = $this->guardUser();
        ['assignment' => $assignment] = $this->publishedAssignment($otherGuard);
        $otherDutyId = $this->startDutyFor($otherGuard, $assignment->id);
        $otherPatrol = PatrolSession::create([
            'duty_session_id' => $otherDutyId,
            'guard_user_id' => $otherGuard->id,
            'assignment_id' => $assignment->id,
            'route_id' => $assignment->routes()->firstOrFail()->route_id,
            'route_version_snapshot' => 1,
            'run_number' => 1,
            'sequence_mode_snapshot' => 'fixed',
            'started_at_server' => now(),
            'status' => 'in_progress',
        ]);

        $this->withToken($token)
            ->getJson("/api/v1/patrol-sessions/{$otherPatrol->id}")
            ->assertStatus(403)
            ->assertJsonPath('code', 'PATROL_SESSION_NOT_OWNED');
    }

    public function test_face_verification_stores_only_metadata_and_creates_review_queue_for_failure(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        ['assignment' => $assignment] = $this->publishedAssignment($guard);
        $patrolId = $this->startPatrol($token, $assignment->id);
        $eventId = (string) Str::uuid();

        $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/events", [
                'event_id' => $eventId,
                'event_type' => 'face.verification_failed',
                'schema_version' => 1,
                'local_sequence' => 90,
                'occurred_at' => now()->toIso8601String(),
                'context' => ['patrol_session_id' => $patrolId],
                'data' => [
                    'purpose' => 'random_selfie',
                    'result' => 'manual_review',
                    'liveness_result' => 'inconclusive',
                    'model_version' => 'mobilefacenet-v1',
                    'threshold_profile' => 'default-v1',
                    'performed_at_device' => now()->toIso8601String(),
                ],
            ])
            ->assertCreated()
            ->assertJsonPath('data.status', 'accepted');

        $verification = FaceVerification::where('patrol_event_id', $eventId)->firstOrFail();
        $this->assertSame('manual_review', $verification->result);
        $this->assertSame('pending', $verification->review_status);
        $event = PatrolEvent::findOrFail($eventId);
        $this->assertArrayNotHasKey('embedding', $event->payload['data']);
        $this->assertArrayNotHasKey('similarity_score', $event->payload['data']);

        [, $supervisorToken] = $this->supervisorWithToken();
        $this->withToken($supervisorToken)
            ->getJson('/api/v1/admin/face-verifications/review-queue')
            ->assertOk()
            ->assertJsonPath('data.0.id', $verification->id);

        $this->withToken($supervisorToken)
            ->patchJson("/api/v1/admin/face-verifications/{$verification->id}/review", [
                'review_note' => 'Foto tidak cukup jelas; perlu pengecekan manual.',
            ])
            ->assertOk()
            ->assertJsonPath('data.review_status', 'reviewed');
    }

    public function test_face_verification_endpoint_rejects_embedding_payload(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        ['assignment' => $assignment] = $this->publishedAssignment($guard);
        $patrolId = $this->startPatrol($token, $assignment->id);

        $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/events", [
                'event_id' => (string) Str::uuid(),
                'event_type' => 'face.verification_completed',
                'local_sequence' => 91,
                'data' => [
                    'result' => 'passed',
                    'liveness_result' => 'passed',
                    'embedding' => [0.1, 0.2],
                ],
            ])
            ->assertStatus(422);

        $this->assertDatabaseCount('face_verifications', 0);
    }

    private function startDuty(string $token, string $assignmentId): string
    {
        return $this->withToken($token)
            ->postJson('/api/v1/duty-sessions/start', ['assignment_id' => $assignmentId])
            ->assertCreated()
            ->json('data.id');
    }

    private function startDutyFor(User $guard, string $assignmentId): string
    {
        $device = Device::create([
            'user_id' => $guard->id,
            'device_uuid' => (string) Str::uuid(),
            'device_name' => 'Other',
            'status' => 'active',
            'registered_at' => now(),
        ]);
        $token = $this->tokenFor($guard, ['role:guard', 'device:'.$device->id]);
        $this->setPresence($guard, 'online', $device);

        return $this->startDuty($token, $assignmentId);
    }

    private function startPatrol(string $token, string $assignmentId): string
    {
        $dutyId = $this->startDuty($token, $assignmentId);

        return $this->withToken($token)
            ->postJson('/api/v1/patrol-sessions', ['duty_session_id' => $dutyId])
            ->assertCreated()
            ->json('data.id');
    }

    private function dutyIdFor(string $patrolId): string
    {
        return PatrolSession::findOrFail($patrolId)->duty_session_id;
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
                'gps' => [
                    'latitude' => -6.2,
                    'longitude' => 106.8,
                    'accuracy_meters' => 8.5,
                ],
            ],
            'payload_hash' => hash('sha256', $patrolId.$checkpointId.$sequence),
        ];
    }
}
