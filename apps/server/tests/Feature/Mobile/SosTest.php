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

    public function test_second_sos_after_61_seconds_re_alerts_same_incident(): void
    {
        Queue::fake();

        [$sender, , $token] = $this->guardWithDevice();
        [, $onlineDevice] = $this->guardWithDevice();
        $onlineDevice->forceFill(['fcm_token' => 'token-online'])->save();

        $this->withToken($token)->postJson('/api/v1/sos', ['note' => 'Pertama'])->assertCreated();

        $this->travel(61)->seconds();

        $response = $this->withToken($token)
            ->postJson('/api/v1/sos', ['note' => 'Kedua'])
            ->assertCreated()
            ->assertJsonPath('data.alerted', true);

        $this->assertDatabaseCount('incidents', 1);
        Queue::assertPushed(DispatchUrgentIncidentPush::class, 2);
        $this->assertDatabaseHas('audit_logs', [
            'action' => 'incident.sos_repeat',
            'subject_id' => $response->json('data.id'),
            'actor_user_id' => $sender->id,
        ]);
    }

    public function test_second_sos_within_60_seconds_does_not_realert_when_pushable_recipient_exists(): void
    {
        Queue::fake();

        [$sender, , $token] = $this->guardWithDevice();
        [, $onlineDevice] = $this->guardWithDevice();
        $onlineDevice->forceFill(['fcm_token' => 'token-online'])->save();

        $first = $this->withToken($token)->postJson('/api/v1/sos')->assertCreated()->json('data.id');

        $this->travel(10)->seconds();

        $this->withToken($token)
            ->postJson('/api/v1/sos')
            ->assertCreated()
            ->assertJsonPath('data.id', $first)
            ->assertJsonPath('data.alerted', false);

        Queue::assertPushed(DispatchUrgentIncidentPush::class, 1);
    }

    public function test_repeat_sos_after_61_seconds_clears_acknowledgements(): void
    {
        Queue::fake();

        [, , $token] = $this->guardWithDevice();
        [$onlineGuard, $onlineDevice, $onlineToken] = $this->guardWithDevice();
        $onlineDevice->forceFill(['fcm_token' => 'token-online'])->save();

        $incidentId = $this->withToken($token)->postJson('/api/v1/sos')->assertCreated()->json('data.id');

        $this->withToken($onlineToken)
            ->postJson("/api/v1/incidents/{$incidentId}/acknowledge")
            ->assertOk();

        $this->assertNotNull(
            IncidentRecipient::where('incident_id', $incidentId)
                ->where('user_id', $onlineGuard->id)
                ->value('acknowledged_at')
        );

        $this->travel(61)->seconds();

        $this->withToken($token)->postJson('/api/v1/sos')->assertCreated();

        $recipient = IncidentRecipient::where('incident_id', $incidentId)
            ->where('user_id', $onlineGuard->id)
            ->first();
        $this->assertNull($recipient->acknowledged_at);
        $this->assertNull($recipient->acknowledgement_note);
        Queue::assertPushed(DispatchUrgentIncidentPush::class, 2);
    }

    public function test_sos_realerts_when_no_pushable_recipient_even_within_cooldown(): void
    {
        Queue::fake();

        [, , $token] = $this->guardWithDevice();

        $incidentId = $this->withToken($token)->postJson('/api/v1/sos')->assertCreated()->json('data.id');
        $this->assertSame(0, IncidentRecipient::where('incident_id', $incidentId)->count());
        Queue::assertPushed(DispatchUrgentIncidentPush::class, 1);

        [$onlineGuard, $onlineDevice] = $this->guardWithDevice();
        $onlineDevice->forceFill(['fcm_token' => 'token-online'])->save();

        $this->travel(5)->seconds();

        $response = $this->withToken($token)
            ->postJson('/api/v1/sos')
            ->assertCreated()
            ->assertJsonPath('data.id', $incidentId)
            ->assertJsonPath('data.alerted', true)
            ->assertJsonPath('data.recipient_count', 1);

        $this->assertSame(1, IncidentRecipient::where('incident_id', $incidentId)->count());
        Queue::assertPushed(DispatchUrgentIncidentPush::class, 2);
    }
}
