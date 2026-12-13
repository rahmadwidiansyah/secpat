<?php

namespace Tests\Feature\Admin;

use App\Models\Device;
use App\Models\FaceVerification;
use App\Models\IncidentRecipient;
use App\Models\User;
use Illuminate\Support\Str;
use Tests\Feature\Mobile\MobileTestCase;

class OverviewTest extends MobileTestCase
{
    public function test_overview_aggregates_duty_patrol_urgent_review_and_device_counts(): void
    {
        [$guard, $guardDevice, $guardToken] = $this->guardWithDevice();
        ['assignment' => $assignment] = $this->publishedAssignment($guard, ['checkpoint_count' => 1]);
        $dutyId = $this->withToken($guardToken)
            ->postJson('/api/v1/duty-sessions/start', ['assignment_id' => $assignment->id])
            ->assertCreated()->json('data.id');
        $sessionId = $this->withToken($guardToken)
            ->postJson('/api/v1/patrol-sessions', ['duty_session_id' => $dutyId])
            ->assertCreated()->json('data.id');

        [$recipient, $recipientDevice, $recipientToken] = $this->guardWithDevice();
        $recipientAssignment = $this->publishedAssignment($recipient)['assignment'];
        $this->withToken($recipientToken)
            ->postJson('/api/v1/duty-sessions/start', ['assignment_id' => $recipientAssignment->id])
            ->assertCreated();

        $incidentId = $this->withToken($guardToken)
            ->postJson('/api/v1/incidents', [
                'title' => 'Darurat',
                'description' => 'Situasi darurat.',
                'priority' => 'urgent',
                'duty_session_id' => $dutyId,
            ])->assertCreated()->json('data.id');

        $this->withToken($recipientToken)
            ->postJson("/api/v1/incidents/{$incidentId}/acknowledge", [])
            ->assertOk();

        // A second recipient never acknowledges; the ack count must stay 1.
        $unacknowledged = $this->guardUser();
        IncidentRecipient::create([
            'incident_id' => $incidentId,
            'user_id' => $unacknowledged->id,
            'notification_status' => 'sent',
            'queued_at' => now(),
            'sent_at' => now(),
        ]);

        FaceVerification::create([
            'guard_user_id' => $guard->id,
            'device_id' => $guardDevice->id,
            'patrol_session_id' => $sessionId,
            'purpose' => 'random_selfie',
            'result' => 'failed',
            'liveness_result' => 'passed',
            'model_version' => 'test-model',
            'performed_at_device' => now(),
            'received_at_server' => now(),
            'review_status' => 'pending',
        ]);

        $this->device($recipient, 'pending', now()->subDays(2));
        $this->device($recipient, 'revoked', now()->subDays(2));
        // The recipient's existing active device becomes stale.
        Device::whereKey($recipientDevice->id)->update(['last_seen_at' => now()->subDays(2)]);

        [$supervisor, $supervisorToken] = $this->supervisorWithToken();

        $this->withToken($supervisorToken)
            ->getJson('/api/v1/admin/overview')
            ->assertOk()
            ->assertJsonCount(2, 'data.on_duty')
            ->assertJsonPath('data.patrol_today.total', 1)
            ->assertJsonPath('data.patrol_today.in_progress', 1)
            ->assertJsonPath('data.patrol_today.review_required', 1)
            ->assertJsonPath('data.urgent.active_count', 1)
            ->assertJsonPath('data.urgent.unacknowledged_count', 1)
            ->assertJsonPath('data.urgent.incidents.0.recipients_total', 2)
            ->assertJsonPath('data.urgent.incidents.0.recipients_acknowledged', 1)
            ->assertJsonPath('data.review_queue_count', 1)
            ->assertJsonPath('data.device_alerts.pending', 1)
            ->assertJsonPath('data.device_alerts.revoked', 1)
            ->assertJsonPath('data.device_alerts.stale', 1)
            ->assertJsonPath('data.generated_at', fn ($value) => is_string($value) && $value !== '');
    }

    public function test_overview_without_data_returns_zeros_and_empty_arrays(): void
    {
        [, $supervisorToken] = $this->supervisorWithToken();

        $this->withToken($supervisorToken)
            ->getJson('/api/v1/admin/overview')
            ->assertOk()
            ->assertJsonPath('data.on_duty', [])
            ->assertJsonPath('data.patrol_today.total', 0)
            ->assertJsonPath('data.patrol_today.sessions', [])
            ->assertJsonPath('data.urgent.active_count', 0)
            ->assertJsonPath('data.urgent.incidents', [])
            ->assertJsonPath('data.review_queue_count', 0)
            ->assertJsonPath('data.device_alerts.pending', 0)
            ->assertJsonPath('data.device_alerts.revoked', 0)
            ->assertJsonPath('data.device_alerts.stale', 0);
    }

    public function test_guard_cannot_open_overview(): void
    {
        [, $guardToken] = $this->guardWithToken();

        $this->withToken($guardToken)->getJson('/api/v1/admin/overview')->assertForbidden();
    }

    private function device(User $user, string $status, mixed $lastSeenAt = null): Device
    {
        return Device::create([
            'user_id' => $user->id,
            'device_uuid' => (string) Str::uuid(),
            'device_name' => 'Test '.$status,
            'platform' => 'android',
            'status' => $status,
            'registered_at' => now(),
            'last_seen_at' => $lastSeenAt,
        ]);
    }
}
