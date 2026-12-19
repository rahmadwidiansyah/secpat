<?php

namespace Tests\Feature\Mobile;

use App\Models\PatrolSession;
use Illuminate\Support\Facades\DB;

class FaceVerificationTest extends MobileTestCase
{
    public function test_guard_can_record_a_face_verification_result_without_embedding(): void
    {
        [$guard, $device, $token] = $this->guardWithDevice();

        $response = $this->withToken($token)
            ->postJson('/api/v1/face-verifications', [
                'purpose' => 'random_selfie',
                'result' => 'passed',
                'liveness_result' => 'passed',
                'model_version' => 'mobilefacenet-x',
                'threshold_profile' => 'default',
                'similarity_score' => 0.93,
                'performed_at_device' => now()->toIso8601String(),
                'event_type' => 'face.verification_completed',
            ])
            ->assertCreated();

        $id = $response->json('data.id');
        $this->assertNotNull($id);

        $this->assertDatabaseHas('face_verifications', [
            'id' => $id,
            'guard_user_id' => $guard->id,
            'device_id' => $device->id,
            'result' => 'passed',
            'liveness_result' => 'passed',
            'review_status' => 'not_required',
        ]);

        // raw similarity is stored but not exposed in the sync payload
        $sync = DB::table('sync_changes')
            ->where('entity_type', 'face_verification')->where('entity_id', $id)->first();
        $this->assertNotNull($sync);
        $payload = json_decode($sync->payload, true);
        $this->assertArrayNotHasKey('similarity_score', $payload);
        $this->assertArrayNotHasKey('embedding', $payload);
        $this->assertArrayNotHasKey('template', $payload);
        $this->assertArrayNotHasKey('landmark', $payload);
    }

    public function test_embedding_or_template_payload_is_rejected(): void
    {
        [, , $token] = $this->guardWithDevice();

        foreach (['embedding', 'template', 'face_template', 'landmark', 'raw_image_base64', 'encrypted_template'] as $key) {
            $this->withToken($token)
                ->postJson('/api/v1/face-verifications', [
                    'purpose' => 'random_selfie',
                    'result' => 'passed',
                    $key => ['x'],
                ])->assertStatus(422);
        }

        $this->assertDatabaseCount('face_verifications', 0);
    }

    public function test_unknown_result_is_rejected(): void
    {
        [, , $token] = $this->guardWithDevice();

        $this->withToken($token)
            ->postJson('/api/v1/face-verifications', ['purpose' => 'random_selfie', 'result' => 'nope'])
            ->assertStatus(422);

        $this->assertDatabaseCount('face_verifications', 0);
    }

    public function test_unknown_liveness_result_is_rejected(): void
    {
        [, , $token] = $this->guardWithDevice();

        $this->withToken($token)
            ->postJson('/api/v1/face-verifications', ['purpose' => 'random_selfie', 'result' => 'passed', 'liveness_result' => 'nope'])
            ->assertStatus(422);

        $this->assertDatabaseCount('face_verifications', 0);
    }

    public function test_similarity_score_out_of_range_is_rejected(): void
    {
        [, , $token] = $this->guardWithDevice();

        foreach ([1.5, -0.1, 'nan'] as $score) {
            $this->withToken($token)
                ->postJson('/api/v1/face-verifications', ['purpose' => 'random_selfie', 'result' => 'passed', 'similarity_score' => $score])
                ->assertStatus(422);
        }

        $this->assertDatabaseCount('face_verifications', 0);
    }

    public function test_manual_review_and_unavailable_require_supervisor_review(): void
    {
        [, , $token] = $this->guardWithDevice();

        foreach (['manual_review', 'unavailable'] as $result) {
            $this->withToken($token)
                ->postJson('/api/v1/face-verifications', ['purpose' => 'random_selfie', 'result' => $result])
                ->assertCreated()
                ->assertJsonPath('data.review_status', 'pending');
        }
    }

    public function test_failed_face_verification_does_not_accuse_or_change_patrol(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        ['assignment' => $assignment] = $this->publishedAssignment($guard);
        $dutyId = $this->withToken($token)->postJson('/api/v1/duty-sessions/start', ['assignment_id' => $assignment->id])->assertCreated()->json('data.id');
        $patrolId = $this->withToken($token)->postJson('/api/v1/patrol-sessions', ['duty_session_id' => $dutyId])->assertCreated()->json('data.id');

        $before = PatrolSession::find($patrolId)->status;

        $this->withToken($token)
            ->postJson('/api/v1/face-verifications', [
                'purpose' => 'random_selfie',
                'result' => 'failed',
                'liveness_result' => 'inconclusive',
                'patrol_session_id' => $patrolId,
                'event_type' => 'face.verification_failed',
            ])->assertCreated();

        $this->assertSame($before, PatrolSession::find($patrolId)->status);
    }

    public function test_face_verification_requires_bound_device(): void
    {
        [$guard] = $this->guardWithDevice();
        $token = $this->tokenFor($guard, ['role:guard']);

        $this->withToken($token)
            ->postJson('/api/v1/face-verifications', ['purpose' => 'random_selfie', 'result' => 'passed'])
            ->assertStatus(403)
            ->assertJsonPath('code', 'DEVICE_NOT_BOUND');
    }

    public function test_admin_face_verification_requires_a_bound_device(): void
    {
        [, $supToken] = $this->supervisorWithToken();

        $this->withToken($supToken)
            ->postJson('/api/v1/face-verifications', ['purpose' => 'random_selfie', 'result' => 'passed'])
            ->assertStatus(403)
            ->assertJsonPath('code', 'DEVICE_NOT_BOUND');
    }

    public function test_owner_or_supervisor_can_view_other_cannot(): void
    {
        [$guardA, , $tokenA] = $this->guardWithDevice();
        [, , $tokenB] = $this->guardWithDevice();

        $id = $this->withToken($tokenA)
            ->postJson('/api/v1/face-verifications', ['purpose' => 'random_selfie', 'result' => 'passed'])
            ->assertCreated()->json('data.id');

        $this->withToken($tokenA)->getJson("/api/v1/face-verifications/{$id}")->assertOk();
        $this->withToken($tokenB)->getJson("/api/v1/face-verifications/{$id}")->assertStatus(403);

        [, $supToken] = $this->supervisorWithToken();
        $this->withToken($supToken)->getJson("/api/v1/face-verifications/{$id}")->assertOk();
    }

    public function test_guard_cannot_set_review_status_on_create(): void
    {
        [, , $token] = $this->guardWithDevice();

        $this->withToken($token)
            ->postJson('/api/v1/face-verifications', ['purpose' => 'random_selfie', 'result' => 'manual_review', 'review_status' => 'reviewed'])
            ->assertCreated()
            ->assertJsonPath('data.review_status', 'pending');
    }

    public function test_face_verification_failed_event_maps_to_failed_result(): void
    {
        [, , $token] = $this->guardWithDevice();

        $this->withToken($token)
            ->postJson('/api/v1/face-verifications', [
                'purpose' => 'random_selfie',
                'result' => 'failed',
                'event_type' => 'face.verification_failed',
            ])->assertCreated()->assertJsonPath('data.result', 'failed');
    }
}
