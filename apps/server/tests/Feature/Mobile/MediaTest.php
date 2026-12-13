<?php

namespace Tests\Feature\Mobile;

use App\Models\MediaAsset;
use App\Models\PatrolEvent;
use Illuminate\Support\Str;
use Illuminate\Testing\TestResponse;

class MediaTest extends MobileTestCase
{
    public function test_upload_session_links_media_to_the_owning_patrol_event(): void
    {
        [$guard, $device, $token] = $this->guardWithDevice();
        $event = $this->patrolEventFor($guard->id, $device->id);

        $bytes = $this->jpegBytes();
        $sha = hash('sha256', $bytes);

        $response = $this->withToken($token)
            ->postJson('/api/v1/media/upload-sessions', [
                'owner_event_id' => $event->id,
                'media_role' => 'checkpoint_photo',
                'mime_type' => 'image/jpeg',
                'size_bytes' => strlen($bytes),
                'sha256' => $sha,
                'original_filename' => 'titik1.jpg',
            ])
            ->assertCreated();

        $this->assertDatabaseHas('patrol_event_media', [
            'patrol_event_id' => $event->id,
            'media_asset_id' => $response->json('data.media_id'),
            'media_role' => 'checkpoint_photo',
        ]);
    }

    public function test_upload_session_rejects_an_event_owned_by_another_guard(): void
    {
        [, , $token] = $this->guardWithDevice();
        [$other, $otherDevice] = $this->guardWithDevice();
        $event = $this->patrolEventFor($other->id, $otherDevice->id);

        $bytes = $this->jpegBytes();

        $this->withToken($token)
            ->postJson('/api/v1/media/upload-sessions', [
                'owner_event_id' => $event->id,
                'media_role' => 'checkpoint_photo',
                'mime_type' => 'image/jpeg',
                'size_bytes' => strlen($bytes),
                'sha256' => hash('sha256', $bytes),
            ])
            ->assertStatus(403)
            ->assertJsonPath('code', 'OWNER_EVENT_FORBIDDEN');

        $this->assertDatabaseCount('patrol_event_media', 0);
    }

    public function test_admin_patrol_detail_lists_unlinked_guard_media(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        ['assignment' => $assignment] = $this->publishedAssignment($guard);
        $patrolId = $this->startPatrol($token, $assignment->id);

        $bytes = $this->jpegBytes();
        $sha = hash('sha256', $bytes);

        $mediaId = $this->withToken($token)
            ->postJson('/api/v1/media/upload-sessions', [
                'media_role' => 'checkpoint_photo',
                'mime_type' => 'image/jpeg',
                'size_bytes' => strlen($bytes),
                'sha256' => $sha,
            ])
            ->assertCreated()
            ->json('data.media_id');

        $this->putRaw($token, "/api/v1/media/{$mediaId}/content", $bytes)->assertOk();
        $this->withToken($token)
            ->postJson("/api/v1/media/{$mediaId}/complete", ['sha256' => $sha, 'size_bytes' => strlen($bytes)])
            ->assertOk();

        [, $supervisorToken] = $this->supervisorWithToken();

        $this->withToken($supervisorToken)
            ->getJson("/api/v1/admin/patrol-sessions/{$patrolId}")
            ->assertOk()
            ->assertJsonPath('data.unlinked_media.0.media_id', $mediaId)
            ->assertJsonPath('data.unlinked_media.0.media_role', null);
    }

    private function patrolEventFor(string $userId, string $deviceId): PatrolEvent
    {
        return PatrolEvent::create([
            'actor_user_id' => $userId,
            'device_id' => $deviceId,
            'event_type' => 'patrol.checkpoint_scanned',
            'validation_status' => 'valid',
            'received_at_server' => now(),
            'occurred_at_device' => now(),
        ]);
    }

    private function startPatrol(string $token, string $assignmentId): string
    {
        $dutyId = $this->withToken($token)
            ->postJson('/api/v1/duty-sessions/start', ['assignment_id' => $assignmentId])
            ->assertCreated()
            ->json('data.id');

        return $this->withToken($token)
            ->postJson('/api/v1/patrol-sessions', ['duty_session_id' => $dutyId])
            ->assertCreated()
            ->json('data.id');
    }

    public function test_guard_can_create_an_upload_session_and_upload_content_then_complete(): void
    {
        [, , $token] = $this->guardWithDevice();

        $bytes = $this->jpegBytes();
        $sha = hash('sha256', $bytes);

        $session = $this->withToken($token)
            ->postJson('/api/v1/media/upload-sessions', [
                'media_id' => (string) Str::uuid(),
                'media_role' => 'checkpoint_photo',
                'mime_type' => 'image/jpeg',
                'size_bytes' => strlen($bytes),
                'sha256' => $sha,
                'original_filename' => 'titik1.jpg',
                'captured_at_device' => now()->toIso8601String(),
            ])
            ->assertCreated();

        $uploadId = $session->json('data.upload_id');
        $mediaId = $session->json('data.media_id');
        $this->assertNotNull($uploadId);
        $this->assertSame('pending', $session->json('data.status'));

        // Fallback direct content upload.
        $this->putRaw($token, "/api/v1/media/{$uploadId}/content", $bytes)->assertOk();

        $this->withToken($token)
            ->postJson("/api/v1/media/{$uploadId}/complete", ['sha256' => $sha, 'size_bytes' => strlen($bytes)])
            ->assertOk()
            ->assertJsonPath('data.status', 'uploaded')
            ->assertJsonPath('data.server_verified_sha256', $sha);

        $this->assertDatabaseHas('media_assets', ['id' => $mediaId, 'storage_status' => 'stored', 'sha256' => $sha]);
        $this->assertNotNull(MediaAsset::find($mediaId)->received_at_server);
    }

    public function test_upload_session_rejects_disallowed_mime_and_role(): void
    {
        [, , $token] = $this->guardWithDevice();

        $this->withToken($token)
            ->postJson('/api/v1/media/upload-sessions', ['media_role' => 'checkpoint_photo', 'mime_type' => 'application/x-php', 'size_bytes' => 10, 'sha256' => str_repeat('a', 64)])
            ->assertStatus(422);

        $this->withToken($token)
            ->postJson('/api/v1/media/upload-sessions', ['media_role' => 'nonsense', 'mime_type' => 'image/jpeg', 'size_bytes' => 10, 'sha256' => str_repeat('a', 64)])
            ->assertStatus(422);
    }

    public function test_completion_rejects_a_sha256_mismatch_and_quarantines_the_media(): void
    {
        [, , $token] = $this->guardWithDevice();

        $bytes = $this->jpegBytes();
        $sha = hash('sha256', $bytes);

        $uploadId = $this->withToken($token)
            ->postJson('/api/v1/media/upload-sessions', [
                'media_role' => 'checkpoint_photo', 'mime_type' => 'image/jpeg', 'size_bytes' => strlen($bytes), 'sha256' => $sha,
            ])->assertCreated()->json('data.upload_id');

        $this->putRaw($token, "/api/v1/media/{$uploadId}/content", $bytes)->assertOk();

        $this->withToken($token)
            ->postJson("/api/v1/media/{$uploadId}/complete", ['sha256' => str_repeat('0', 64), 'size_bytes' => strlen($bytes)])
            ->assertStatus(422)
            ->assertJsonPath('code', 'MEDIA_INTEGRITY_MISMATCH');

        $this->assertDatabaseHas('media_assets', ['id' => $uploadId, 'storage_status' => 'quarantined']);
    }

    public function test_completion_rejects_a_size_mismatch(): void
    {
        [, , $token] = $this->guardWithDevice();
        $bytes = $this->jpegBytes();
        $sha = hash('sha256', $bytes);

        $uploadId = $this->withToken($token)
            ->postJson('/api/v1/media/upload-sessions', ['media_role' => 'checkpoint_photo', 'mime_type' => 'image/jpeg', 'size_bytes' => strlen($bytes), 'sha256' => $sha])
            ->assertCreated()->json('data.upload_id');

        $this->putRaw($token, "/api/v1/media/{$uploadId}/content", $bytes)->assertOk();

        $this->withToken($token)
            ->postJson("/api/v1/media/{$uploadId}/complete", ['sha256' => $sha, 'size_bytes' => strlen($bytes) + 100])
            ->assertStatus(422)
            ->assertJsonPath('code', 'MEDIA_INTEGRITY_MISMATCH');
    }

    public function test_guard_cannot_download_another_guards_media(): void
    {
        [, , $tokenA] = $this->guardWithDevice();
        [, , $tokenB] = $this->guardWithDevice();

        $bytes = $this->jpegBytes();
        $sha = hash('sha256', $bytes);

        $uploadId = $this->withToken($tokenA)
            ->postJson('/api/v1/media/upload-sessions', ['media_role' => 'checkpoint_photo', 'mime_type' => 'image/jpeg', 'size_bytes' => strlen($bytes), 'sha256' => $sha])
            ->assertCreated()->json('data.upload_id');
        $this->putRaw($tokenA, "/api/v1/media/{$uploadId}/content", $bytes)->assertOk();
        $this->withToken($tokenA)->postJson("/api/v1/media/{$uploadId}/complete", ['sha256' => $sha, 'size_bytes' => strlen($bytes)])->assertOk();

        $this->withToken($tokenB)->getJson("/api/v1/media/{$uploadId}/download")->assertStatus(403);
        $this->withToken($tokenA)->getJson("/api/v1/media/{$uploadId}/download")->assertOk();
    }

    public function test_media_upload_session_is_idempotent_for_the_same_media_id(): void
    {
        [, , $token] = $this->guardWithDevice();
        $mediaId = (string) Str::uuid();
        $bytes = $this->jpegBytes();
        $sha = hash('sha256', $bytes);
        $payload = [
            'media_id' => $mediaId,
            'media_role' => 'checkpoint_photo',
            'mime_type' => 'image/jpeg',
            'size_bytes' => strlen($bytes),
            'sha256' => $sha,
        ];

        $this->withToken($token)
            ->postJson('/api/v1/media/upload-sessions', $payload)
            ->assertCreated()
            ->assertJsonPath('data.media_id', $mediaId);

        $this->withToken($token)
            ->postJson('/api/v1/media/upload-sessions', $payload)
            ->assertCreated()
            ->assertJsonPath('data.media_id', $mediaId);

        $this->assertDatabaseCount('media_assets', 1);
    }

    public function test_media_upload_session_rejects_changed_payload_for_the_same_media_id(): void
    {
        [, , $token] = $this->guardWithDevice();
        $mediaId = (string) Str::uuid();
        $bytes = $this->jpegBytes();
        $sha = hash('sha256', $bytes);

        $this->withToken($token)
            ->postJson('/api/v1/media/upload-sessions', [
                'media_id' => $mediaId,
                'media_role' => 'checkpoint_photo',
                'mime_type' => 'image/jpeg',
                'size_bytes' => strlen($bytes),
                'sha256' => $sha,
            ])
            ->assertCreated();

        $this->withToken($token)
            ->postJson('/api/v1/media/upload-sessions', [
                'media_id' => $mediaId,
                'media_role' => 'checkpoint_photo',
                'mime_type' => 'image/jpeg',
                'size_bytes' => strlen($bytes) + 1,
                'sha256' => str_repeat('0', 64),
            ])
            ->assertStatus(409)
            ->assertJsonPath('code', 'MEDIA_ID_PAYLOAD_MISMATCH');
    }

    public function test_media_upload_requires_a_bound_device(): void
    {
        [$guard] = $this->guardWithDevice();
        $token = $this->tokenFor($guard, ['role:guard']); // no device ability

        $this->withToken($token)
            ->postJson('/api/v1/media/upload-sessions', ['media_role' => 'checkpoint_photo', 'mime_type' => 'image/jpeg', 'size_bytes' => 10, 'sha256' => str_repeat('a', 64)])
            ->assertStatus(403)
            ->assertJsonPath('code', 'DEVICE_NOT_BOUND');
    }

    private function putRaw(string $token, string $uri, string $bytes): TestResponse
    {
        $this->app['auth']->forgetGuards();

        return $this->call(
            'PUT',
            $uri,
            [],
            [],
            [],
            ['HTTP_AUTHORIZATION' => 'Bearer '.$token, 'CONTENT_TYPE' => 'image/jpeg'],
            $bytes,
        );
    }

    private function jpegBytes(): string
    {
        // minimal valid JPEG SOI + EOI bytes; integrity is what we check.
        return "\xFF\xD8\xFF\xE0".str_repeat("\x00", 32)."\xFF\xD9";
    }
}
