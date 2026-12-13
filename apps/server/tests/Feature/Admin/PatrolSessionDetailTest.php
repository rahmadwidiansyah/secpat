<?php

namespace Tests\Feature\Admin;

use App\Models\Checkpoint;
use App\Models\FaceVerification;
use App\Models\MediaAsset;
use App\Models\PatrolChecklistResult;
use App\Models\PatrolEvent;
use App\Models\PatrolEventMedia;
use App\Models\PatrolSession;
use App\Models\User;
use Illuminate\Support\Carbon;
use Illuminate\Support\Str;
use Tests\Feature\Mobile\MobileTestCase;

class PatrolSessionDetailTest extends MobileTestCase
{
    public function test_detail_exposes_snapshot_checkpoints_checklist_timeline_media_and_face_review(): void
    {
        [$guard, $device, $guardToken] = $this->guardWithDevice();
        ['assignment' => $assignment] = $this->publishedAssignment($guard, ['checkpoint_count' => 1]);
        $dutyId = $this->withToken($guardToken)
            ->postJson('/api/v1/duty-sessions/start', ['assignment_id' => $assignment->id])
            ->assertCreated()->json('data.id');
        $sessionId = $this->withToken($guardToken)
            ->postJson('/api/v1/patrol-sessions', ['duty_session_id' => $dutyId])
            ->assertCreated()->json('data.id');

        $session = PatrolSession::findOrFail($sessionId);
        $sessionCheckpoint = $session->sessionCheckpoints()->firstOrFail();
        $originalCode = $sessionCheckpoint->checkpoint_code_snapshot;
        $originalName = $sessionCheckpoint->checkpoint_name_snapshot;

        // The checkpoint is renamed after the session snapshot was taken.
        Checkpoint::whereKey($sessionCheckpoint->checkpoint_id)->update(['name' => 'Nama Baru Setelah Sesi']);

        PatrolChecklistResult::create([
            'session_checkpoint_id' => $sessionCheckpoint->id,
            'item_key_snapshot' => 'door_locked',
            'label_snapshot' => 'Pintu terkunci',
            'result' => 'pass',
            'note' => null,
            'checked_at_device' => now(),
        ]);

        $event = PatrolEvent::create([
            'patrol_session_id' => $session->id,
            'duty_session_id' => $session->duty_session_id,
            'session_checkpoint_id' => $sessionCheckpoint->id,
            'checkpoint_id' => $sessionCheckpoint->checkpoint_id,
            'actor_user_id' => $guard->id,
            'device_id' => $device->id,
            'local_sequence' => 1,
            'event_type' => 'checkpoint.scanned',
            'validation_status' => 'valid',
            'occurred_at_device' => '2026-12-09 01:00:00+00',
            'received_at_server' => '2026-12-09 01:05:00+00',
            'latitude' => -6.2,
            'longitude' => 106.8,
            'gps_accuracy_m' => 8.5,
        ]);

        $media = MediaAsset::create([
            'uploaded_by_user_id' => $guard->id,
            'storage_disk' => 'local',
            'storage_key' => 'media/patrol.jpg',
            'original_filename' => 'patrol.jpg',
            'mime_type' => 'image/jpeg',
            'size_bytes' => 10,
            'sha256' => str_repeat('e', 64),
            'storage_status' => 'stored',
        ]);
        PatrolEventMedia::create([
            'patrol_event_id' => $event->id,
            'media_asset_id' => $media->id,
            'media_role' => 'checkpoint_photo',
        ]);

        FaceVerification::create([
            'guard_user_id' => $guard->id,
            'device_id' => $device->id,
            'duty_session_id' => $session->duty_session_id,
            'patrol_session_id' => $session->id,
            'patrol_event_id' => $event->id,
            'purpose' => 'random_selfie',
            'result' => 'failed',
            'liveness_result' => 'passed',
            'model_version' => 'test-model',
            'threshold_profile' => 'default',
            'similarity_score' => 0.1234,
            'performed_at_device' => now(),
            'received_at_server' => now(),
            'review_status' => 'pending',
        ]);

        [, $supervisorToken] = $this->supervisorWithToken();
        $response = $this->withToken($supervisorToken)
            ->getJson("/api/v1/admin/patrol-sessions/{$session->id}")
            ->assertOk()
            ->assertJsonPath('data.checkpoints.0.code', $originalCode)
            ->assertJsonPath('data.checkpoints.0.name', $originalName)
            ->assertJsonPath('data.checkpoints.0.checklist_results.0.result', 'pass')
            ->assertJsonPath('data.face_verifications.0.review_status', 'pending')
            ->assertJsonMissingPath('data.face_verifications.0.similarity_score')
            ->assertJsonMissingPath('data.face_verifications.0.threshold_profile');

        $scanned = collect($response->json('data.events'))->firstWhere('event_type', 'checkpoint.scanned');
        $this->assertNotNull($scanned);
        $this->assertSame('2026-12-09T01:00:00Z', Carbon::parse($scanned['occurred_at_device'])->toIso8601ZuluString());
        $this->assertSame('2026-12-09T01:05:00Z', Carbon::parse($scanned['received_at_server'])->toIso8601ZuluString());
        $this->assertSame("/api/v1/evidences/{$media->id}/download", $scanned['media'][0]['download_path']);
        $this->assertArrayNotHasKey('storage_key', $scanned['media'][0]);
        $this->assertSame('pending', $scanned['face_verification']['review_status']);
        $this->assertArrayNotHasKey('similarity_score', $scanned['face_verification']);
        $this->assertArrayNotHasKey('threshold_profile', $scanned['face_verification']);
    }

    public function test_timeline_keeps_null_device_time_last_and_unstored_media_without_link(): void
    {
        [$guard, $device, $guardToken] = $this->guardWithDevice();
        ['assignment' => $assignment] = $this->publishedAssignment($guard, ['checkpoint_count' => 1]);
        $dutyId = $this->withToken($guardToken)
            ->postJson('/api/v1/duty-sessions/start', ['assignment_id' => $assignment->id])
            ->assertCreated()->json('data.id');
        $sessionId = $this->withToken($guardToken)
            ->postJson('/api/v1/patrol-sessions', ['duty_session_id' => $dutyId])
            ->assertCreated()->json('data.id');
        $session = PatrolSession::findOrFail($sessionId);
        $sessionCheckpoint = $session->sessionCheckpoints()->firstOrFail();

        $base = [
            'patrol_session_id' => $session->id,
            'duty_session_id' => $session->duty_session_id,
            'session_checkpoint_id' => $sessionCheckpoint->id,
            'checkpoint_id' => $sessionCheckpoint->checkpoint_id,
            'actor_user_id' => $guard->id,
            'device_id' => $device->id,
            'validation_status' => 'valid',
        ];
        $timed = PatrolEvent::create($base + [
            'local_sequence' => 1,
            'event_type' => 'checkpoint.scanned',
            'occurred_at_device' => '2026-12-09 01:00:00+00',
            'received_at_server' => '2026-12-09 01:05:00+00',
        ]);
        $untimed = PatrolEvent::create($base + [
            'local_sequence' => 2,
            'event_type' => 'checkpoint.skipped',
            'occurred_at_device' => null,
            'received_at_server' => '2026-12-09 02:00:00+00',
        ]);

        $pending = MediaAsset::create([
            'uploaded_by_user_id' => $guard->id,
            'storage_disk' => 'local',
            'storage_key' => 'media/pending.jpg',
            'original_filename' => 'pending.jpg',
            'mime_type' => 'image/jpeg',
            'size_bytes' => 10,
            'sha256' => str_repeat('f', 64),
            'storage_status' => 'pending',
        ]);
        PatrolEventMedia::create([
            'patrol_event_id' => $untimed->id,
            'media_asset_id' => $pending->id,
            'media_role' => 'checkpoint_photo',
        ]);

        [, $supervisorToken] = $this->supervisorWithToken();
        $response = $this->withToken($supervisorToken)
            ->getJson("/api/v1/admin/patrol-sessions/{$session->id}")
            ->assertOk();

        $events = collect($response->json('data.events'));
        $this->assertSame([$timed->id, $untimed->id], $events->pluck('id')->all());
        $untimedEvent = $events->firstWhere('id', $untimed->id);
        $this->assertSame('checkpoint_photo', $untimedEvent['media'][0]['media_role']);
        $this->assertNull($untimedEvent['media'][0]['download_path']);
    }

    public function test_checkpoint_without_checklist_results_returns_empty_array(): void
    {
        [$guard, , $guardToken] = $this->guardWithDevice();
        ['assignment' => $assignment] = $this->publishedAssignment($guard, ['checkpoint_count' => 1]);
        $dutyId = $this->withToken($guardToken)
            ->postJson('/api/v1/duty-sessions/start', ['assignment_id' => $assignment->id])
            ->assertCreated()->json('data.id');
        $sessionId = $this->withToken($guardToken)
            ->postJson('/api/v1/patrol-sessions', ['duty_session_id' => $dutyId])
            ->assertCreated()->json('data.id');

        [, $supervisorToken] = $this->supervisorWithToken();

        $this->withToken($supervisorToken)
            ->getJson("/api/v1/admin/patrol-sessions/{$sessionId}")
            ->assertOk()
            ->assertJsonPath('data.checkpoints.0.checklist_results', []);
    }

    public function test_guard_cannot_open_admin_patrol_detail(): void
    {
        [$guard, , $guardToken] = $this->guardWithDevice();
        ['assignment' => $assignment] = $this->publishedAssignment($guard, ['checkpoint_count' => 1]);
        $dutyId = $this->withToken($guardToken)
            ->postJson('/api/v1/duty-sessions/start', ['assignment_id' => $assignment->id])
            ->assertCreated()->json('data.id');
        $sessionId = $this->withToken($guardToken)
            ->postJson('/api/v1/patrol-sessions', ['duty_session_id' => $dutyId])
            ->assertCreated()->json('data.id');

        $this->withToken($guardToken)
            ->getJson("/api/v1/admin/patrol-sessions/{$sessionId}")
            ->assertForbidden();
    }

    public function test_list_filters_by_guard_route_and_status_and_includes_names(): void
    {
        [$guard, , $guardToken] = $this->guardWithDevice();
        ['assignment' => $assignment, 'route' => $route] = $this->publishedAssignment($guard, ['checkpoint_count' => 1]);
        $dutyId = $this->withToken($guardToken)
            ->postJson('/api/v1/duty-sessions/start', ['assignment_id' => $assignment->id])
            ->assertCreated()->json('data.id');
        $this->withToken($guardToken)
            ->postJson('/api/v1/patrol-sessions', ['duty_session_id' => $dutyId])
            ->assertCreated();

        [, $supervisorToken] = $this->supervisorWithToken();

        $this->withToken($supervisorToken)
            ->getJson('/api/v1/admin/patrol-sessions')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.guard.name', $guard->name)
            ->assertJsonPath('data.0.route.code', $route->code);

        $this->withToken($supervisorToken)
            ->getJson('/api/v1/admin/patrol-sessions?guard_user_id='.$guard->id)
            ->assertOk()->assertJsonCount(1, 'data');

        $this->withToken($supervisorToken)
            ->getJson('/api/v1/admin/patrol-sessions?route_id='.$route->id)
            ->assertOk()->assertJsonCount(1, 'data');

        $this->withToken($supervisorToken)
            ->getJson('/api/v1/admin/patrol-sessions?guard_user_id='.Str::uuid())
            ->assertOk()->assertJsonCount(0, 'data');

        $this->withToken($supervisorToken)
            ->getJson('/api/v1/admin/patrol-sessions?status=completed')
            ->assertOk()->assertJsonCount(0, 'data');
    }
}
