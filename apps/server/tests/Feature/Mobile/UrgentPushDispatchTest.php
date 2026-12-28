<?php

namespace Tests\Feature\Mobile;

use App\Jobs\DispatchUrgentIncidentPush;
use App\Models\Device;
use App\Models\User;
use App\Support\Push\PushDeliveryException;
use App\Support\Push\PushMessage;
use App\Support\Push\PushSender;
use Illuminate\Support\Facades\Queue;
use Illuminate\Support\Str;

class UrgentPushDispatchTest extends MobileTestCase
{
    public function test_urgent_job_marks_recipients_sent_or_failed_by_token(): void
    {
        Queue::fake();

        [$guard, , $token] = $this->guardWithDevice();
        ['assignment' => $assignment] = $this->publishedAssignment($guard);
        $dutyId = $this->startDuty($token, $assignment->id);

        [$reachableGuard, $reachableDevice] = $this->guardWithDevice();
        $reachableDevice->forceFill([
            'fcm_token' => 'tok-ok',
            'supports_native_urgent_push' => true,
        ])->save();
        $this->startDutyFor($reachableGuard, $this->publishedAssignment($reachableGuard)['assignment']->id);

        [$deadGuard, $deadDevice] = $this->guardWithDevice();
        $deadDevice->forceFill(['fcm_token' => 'tok-dead'])->save();
        $this->startDutyFor($deadGuard, $this->publishedAssignment($deadGuard)['assignment']->id);

        $incidentId = $this->withToken($token)
            ->postJson('/api/v1/incidents', [
                'title' => 'Pagar timur rusak',
                'description' => 'Pagar ditemukan rusak.',
                'priority' => 'urgent',
                'duty_session_id' => $dutyId,
            ])
            ->assertCreated()
            ->json('data.id');

        $sender = new class implements PushSender
        {
            /** @var list<PushMessage> */
            public array $messages = [];

            public function send(PushMessage $message): ?string
            {
                $this->messages[] = $message;

                if ($message->token === 'tok-dead') {
                    throw new PushDeliveryException(404, 'UNREGISTERED');
                }

                return 'msg-1';
            }
        };

        (new DispatchUrgentIncidentPush($incidentId))->handle($sender);

        $this->assertSame(
            ['tok-ok', 'tok-dead'],
            array_map(fn (PushMessage $message) => $message->token, $sender->messages),
        );
        $this->assertTrue($sender->messages[0]->dataOnly);
        $this->assertFalse($sender->messages[1]->dataOnly);
        $this->assertDatabaseHas('incident_recipients', [
            'incident_id' => $incidentId,
            'user_id' => $reachableGuard->id,
            'notification_status' => 'sent',
            'provider_message_id' => 'msg-1',
        ]);
        $this->assertDatabaseHas('incident_recipients', [
            'incident_id' => $incidentId,
            'user_id' => $deadGuard->id,
            'notification_status' => 'failed',
        ]);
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
        $device = Device::where('user_id', $guard->id)
            ->where('status', 'active')
            ->first();

        $token = $this->tokenFor($guard, ['role:guard', 'device:'.$device->id]);

        return $this->startDuty($token, $assignmentId);
    }
}
