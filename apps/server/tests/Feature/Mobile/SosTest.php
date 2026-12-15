<?php

namespace Tests\Feature\Mobile;

use App\Jobs\DispatchUrgentIncidentPush;
use App\Models\GuardPresence;
use App\Models\IncidentRecipient;
use Illuminate\Support\Facades\Queue;

class SosTest extends MobileTestCase
{
    public function test_sos_buzzes_online_guards_and_not_the_sender(): void
    {
        Queue::fake();

        [$sender, , $token] = $this->guardWithDevice();
        [$onlineGuard] = $this->guardWithDevice();
        [$offlineGuard, $offlineDevice] = $this->guardWithDevice();
        $this->setPresence($offlineGuard, 'offline', $offlineDevice);

        $incidentId = $this->withToken($token)
            ->postJson('/api/v1/sos', [
                'note' => 'Ada orang mencurigakan di gerbang.',
            ])
            ->assertCreated()
            ->assertJsonPath('data.priority.code', 'urgent')
            ->json('data.id');

        $recipientIds = IncidentRecipient::query()
            ->where('incident_id', $incidentId)
            ->pluck('user_id')
            ->all();

        $this->assertContains($onlineGuard->id, $recipientIds);
        $this->assertNotContains($sender->id, $recipientIds);
        $this->assertNotContains($offlineGuard->id, $recipientIds);
        Queue::assertPushed(DispatchUrgentIncidentPush::class);
        $this->assertDatabaseHas('audit_logs', [
            'action' => 'incident.sos',
            'subject_id' => $incidentId,
            'actor_user_id' => $sender->id,
        ]);
    }

    public function test_stale_presence_does_not_receive_sos(): void
    {
        Queue::fake();

        [, , $token] = $this->guardWithDevice();
        [$staleGuard] = $this->guardWithDevice();
        GuardPresence::query()
            ->where('user_id', $staleGuard->id)
            ->update([
                'last_seen_at' => now()->subMinutes(
                    GuardPresence::ONLINE_WINDOW_MINUTES + 1,
                ),
            ]);

        $incidentId = $this->withToken($token)
            ->postJson('/api/v1/sos')
            ->assertCreated()
            ->json('data.id');

        $recipientIds = IncidentRecipient::query()
            ->where('incident_id', $incidentId)
            ->pluck('user_id')
            ->all();

        $this->assertNotContains($staleGuard->id, $recipientIds);
    }
}
