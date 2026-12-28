<?php

namespace Tests\Feature\Admin;

use App\Models\Device;
use App\Models\FaceVerification;
use App\Models\GuardPresence;
use App\Models\IncidentRecipient;
use App\Models\User;
use App\Services\Admin\AssignmentProgressService;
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
            ->assertJsonPath('data.online_count', 2)
            ->assertJsonPath('data.patrol_today.total', 1)
            ->assertJsonPath('data.patrol_today.in_progress', 1)
            ->assertJsonPath('data.patrol_today.review_required', 1)
            ->assertJsonPath('data.assignment_summary.by_execution_status.on_duty', 1)
            ->assertJsonPath('data.assignment_summary.by_execution_status.patrolling', 1)
            ->assertJsonPath('data.assignment_summary.in_progress', 2)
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

    public function test_overview_urgent_group_count_uses_all_active_incidents_not_limited_list(): void
    {
        [$guard,, $guardToken] = $this->guardWithDevice();
        ['assignment' => $assignment] = $this->publishedAssignment($guard, ['checkpoint_count' => 1]);
        $dutyId = $this->withToken($guardToken)
            ->postJson('/api/v1/duty-sessions/start', ['assignment_id' => $assignment->id])
            ->assertCreated()->json('data.id');

        for ($i = 1; $i <= 12; $i++) {
            $this->withToken($guardToken)
                ->postJson('/api/v1/incidents', [
                    'title' => 'SOS Darurat',
                    'description' => "SOS ke-{$i}",
                    'priority' => 'urgent',
                    'duty_session_id' => $dutyId,
                ])->assertCreated();
        }

        [$supervisor, $supervisorToken] = $this->supervisorWithToken();

        $response = $this->withToken($supervisorToken)
            ->getJson('/api/v1/admin/overview')
            ->assertOk()
            ->assertJsonPath('data.urgent.active_count', 12)
            ->assertJsonPath('data.urgent.unacknowledged_count', 12)
            ->assertJsonCount(10, 'data.urgent.incidents');

        $incidents = $response->json('data.urgent.incidents');
        $this->assertNotEmpty($incidents);
        foreach ($incidents as $incident) {
            $this->assertSame(12, $incident['group_active_count']);
            $this->assertSame($guard->id, $incident['reporter_user_id']);
        }
    }

    public function test_overview_on_duty_lists_only_fresh_online_presence(): void
    {
        [$onlineGuard, $onlineDevice] = $this->guardWithDevice();
        [$staleGuard, $staleDevice] = $this->guardWithDevice();
        [$offlineGuard, $offlineDevice] = $this->guardWithDevice();
        [$noPresenceGuard] = $this->guardWithDevice();

        GuardPresence::query()->where('user_id', $staleGuard->id)->update([
            'last_seen_at' => now()->subMinutes(GuardPresence::ONLINE_WINDOW_MINUTES + 5),
        ]);
        $this->setPresence($offlineGuard, 'offline', $offlineDevice);
        GuardPresence::query()->where('user_id', $noPresenceGuard->id)->delete();

        [, $supervisorToken] = $this->supervisorWithToken();

        $response = $this->withToken($supervisorToken)
            ->getJson('/api/v1/admin/overview')
            ->assertOk()
            ->assertJsonCount(1, 'data.on_duty')
            ->assertJsonPath('data.on_duty.0.guard_user_id', $onlineGuard->id)
            ->assertJsonPath('data.on_duty.0.guard_name', $onlineGuard->name)
            ->assertJsonPath('data.on_duty.0.username', $onlineGuard->username)
            ->assertJsonPath('data.on_duty.0.device_name', $onlineDevice->device_name)
            ->assertJsonPath('data.on_duty.0.online', true);

        $this->assertNotNull($response->json('data.on_duty.0.last_seen_at'));

        // A guard who is online but not checked in must still appear.
        $this->assertDatabaseMissing('duty_sessions', ['guard_user_id' => $onlineGuard->id]);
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

    public function test_overview_includes_in_progress_patrol_started_before_today(): void
    {
        [$guard, , $guardToken] = $this->guardWithDevice();
        ['assignment' => $assignment] = $this->publishedAssignment($guard, ['checkpoint_count' => 1]);
        $dutyId = $this->withToken($guardToken)
            ->postJson('/api/v1/duty-sessions/start', ['assignment_id' => $assignment->id])
            ->assertCreated()->json('data.id');
        $sessionId = $this->withToken($guardToken)
            ->postJson('/api/v1/patrol-sessions', ['duty_session_id' => $dutyId])
            ->assertCreated()->json('data.id');

        \App\Models\PatrolSession::query()->whereKey($sessionId)->update([
            'started_at_server' => now()->subDay()->setTime(21, 41),
            'started_at_device' => now()->subDay()->setTime(21, 41),
        ]);

        [, $supervisorToken] = $this->supervisorWithToken();

        $this->withToken($supervisorToken)
            ->getJson('/api/v1/admin/overview')
            ->assertOk()
            ->assertJsonPath('data.patrol_today.total', 1)
            ->assertJsonPath('data.patrol_today.in_progress', 1)
            ->assertJsonPath('data.patrol_today.sessions.0.id', $sessionId)
            ->assertJsonPath('data.patrol_today.sessions.0.status', 'in_progress');
    }

    public function test_overview_counts_urgent_incident_without_recipients_as_unhandled(): void
    {
        [$guard, , $guardToken] = $this->guardWithDevice();

        $incidentId = $this->withToken($guardToken)
            ->postJson('/api/v1/incidents', [
                'title' => 'SOS: butuh bantuan',
                'description' => 'Darurat tanpa penerima.',
                'priority' => 'urgent',
            ])->assertCreated()->json('data.id');

        \App\Models\IncidentRecipient::query()->where('incident_id', $incidentId)->delete();

        [, $supervisorToken] = $this->supervisorWithToken();

        $this->withToken($supervisorToken)
            ->getJson('/api/v1/admin/overview')
            ->assertOk()
            ->assertJsonPath('data.urgent.active_count', 1)
            ->assertJsonPath('data.urgent.unacknowledged_count', 1)
            ->assertJsonPath('data.urgent.incidents.0.id', $incidentId)
            ->assertJsonPath('data.urgent.incidents.0.recipients_total', 0)
            ->assertJsonPath('data.urgent.incidents.0.recipients_acknowledged', 0);
    }

    public function test_assignment_summary_keeps_each_execution_status_separate(): void
    {
        $summary = app(AssignmentProgressService::class)->summary([
            ['execution_status' => 'on_duty'],
            ['execution_status' => 'patrolling'],
            ['execution_status' => 'missed'],
            ['execution_status' => 'not_patrolled'],
        ]);

        $this->assertSame(1, $summary['by_execution_status']['on_duty']);
        $this->assertSame(1, $summary['by_execution_status']['patrolling']);
        $this->assertSame(1, $summary['by_execution_status']['missed']);
        $this->assertSame(1, $summary['by_execution_status']['not_patrolled']);
        $this->assertSame(2, $summary['in_progress']);
        $this->assertSame(1, $summary['not_started']);
        $this->assertSame(1, $summary['incomplete']);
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
