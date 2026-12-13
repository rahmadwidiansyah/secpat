<?php

namespace Tests\Feature\Admin;

use App\Models\FaceVerification;
use App\Models\MediaAsset;
use App\Models\PatrolEvent;
use App\Models\PatrolEventMedia;
use App\Models\PatrolSession;
use Tests\Feature\Mobile\MobileTestCase;

class FaceReviewQueueTest extends MobileTestCase
{
    public function test_review_queue_includes_event_media_and_gps_without_scores(): void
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

        $event = PatrolEvent::create([
            'patrol_session_id' => $session->id,
            'duty_session_id' => $session->duty_session_id,
            'actor_user_id' => $guard->id,
            'device_id' => $device->id,
            'local_sequence' => 1,
            'event_type' => 'checkpoint.scanned',
            'validation_status' => 'valid',
            'occurred_at_device' => now(),
            'received_at_server' => now(),
            'latitude' => -6.2,
            'longitude' => 106.8,
            'gps_accuracy_m' => 8.5,
        ]);
        $media = MediaAsset::create([
            'uploaded_by_user_id' => $guard->id,
            'storage_disk' => 'local',
            'storage_key' => 'media/selfie.jpg',
            'original_filename' => 'selfie.jpg',
            'mime_type' => 'image/jpeg',
            'size_bytes' => 10,
            'sha256' => str_repeat('a', 64),
            'storage_status' => 'stored',
        ]);
        PatrolEventMedia::create([
            'patrol_event_id' => $event->id,
            'media_asset_id' => $media->id,
            'media_role' => 'random_selfie',
        ]);
        FaceVerification::create([
            'guard_user_id' => $guard->id,
            'device_id' => $device->id,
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
            ->getJson('/api/v1/admin/face-verifications/review-queue')
            ->assertOk()
            ->assertJsonPath('data.0.guard.name', $guard->name)
            ->assertJsonPath('data.0.media.0.media_role', 'random_selfie')
            ->assertJsonPath('data.0.media.0.download_path', "/api/v1/evidences/{$media->id}/download")
            ->assertJsonMissingPath('data.0.similarity_score')
            ->assertJsonMissingPath('data.0.threshold_profile');

        $this->assertEquals(-6.2, $response->json('data.0.gps.latitude'));
        $this->assertEquals(106.8, $response->json('data.0.gps.longitude'));
        $this->assertEquals(8.5, $response->json('data.0.gps.accuracy_m'));
    }

    public function test_verification_without_event_has_empty_media_and_null_gps(): void
    {
        [$guard, $device] = $this->guardWithDevice();
        FaceVerification::create([
            'guard_user_id' => $guard->id,
            'device_id' => $device->id,
            'purpose' => 'manual_check',
            'result' => 'manual_review',
            'liveness_result' => 'inconclusive',
            'review_status' => 'pending',
        ]);

        [, $supervisorToken] = $this->supervisorWithToken();

        $this->withToken($supervisorToken)
            ->getJson('/api/v1/admin/face-verifications/review-queue')
            ->assertOk()
            ->assertJsonPath('data.0.media', [])
            ->assertJsonPath('data.0.gps', null);
    }

    public function test_guard_cannot_read_review_queue(): void
    {
        [, $guardToken] = $this->guardWithToken();

        $this->withToken($guardToken)
            ->getJson('/api/v1/admin/face-verifications/review-queue')
            ->assertForbidden();
    }
}
