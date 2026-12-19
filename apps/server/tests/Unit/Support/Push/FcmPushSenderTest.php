<?php

namespace Tests\Unit\Support\Push;

use App\Support\Push\FcmPushSender;
use App\Support\Push\PushDeliveryException;
use App\Support\Push\PushMessage;
use Illuminate\Support\Facades\Http;
use Tests\TestCase;

class FcmPushSenderTest extends TestCase
{
    public function test_sends_high_priority_message_to_the_device_token(): void
    {
        config([
            'push.fcm.project_id' => 'secpat-demo',
            'push.fcm.access_token' => 'test-token',
        ]);
        Http::fake([
            'fcm.googleapis.com/*' => Http::response(['name' => 'projects/secpat-demo/messages/42']),
        ]);

        $id = (new FcmPushSender())->send(new PushMessage(
            token: 'device-token',
            title: 'Insiden URGENT',
            body: 'Pagar timur rusak',
            data: ['incident_id' => 'inc-1', 'type' => 'urgent_incident'],
        ));

        $this->assertSame('42', $id);
        Http::assertSent(function ($request) {
            return $request->url() === 'https://fcm.googleapis.com/v1/projects/secpat-demo/messages:send'
                && $request['message']['token'] === 'device-token'
                && $request['message']['android']['priority'] === 'HIGH'
                && $request['message']['data']['incident_id'] === 'inc-1'
                && $request->hasHeader('Authorization', 'Bearer test-token');
        });
    }

    public function test_urgent_message_uses_alarm_channel_and_long_vibration(): void
    {
        config(['push.fcm.project_id' => 'secpat-demo', 'push.fcm.access_token' => 'test-token']);
        Http::fake(['fcm.googleapis.com/*' => Http::response(['name' => 'projects/secpat-demo/messages/7'])]);

        (new FcmPushSender())->send(new PushMessage('tok', 'T', 'B', urgent: true));

        Http::assertSent(fn ($request) => $request['message']['android']['notification']['channel_id'] === 'secpat_urgent_v2'
            && $request['message']['android']['notification']['sound'] === 'urgent_bib'
            && $request['message']['android']['notification']['notification_priority'] === 'PRIORITY_MAX'
            && count($request['message']['android']['notification']['vibrate_timings']) > 4);
    }

    public function test_throws_when_fcm_rejects_the_message(): void
    {
        config(['push.fcm.project_id' => 'secpat-demo', 'push.fcm.access_token' => 'test-token']);
        Http::fake([
            'fcm.googleapis.com/*' => Http::response(['error' => ['status' => 'UNREGISTERED']], 404),
        ]);

        $this->expectException(PushDeliveryException::class);
        (new FcmPushSender())->send(new PushMessage('dead-token', 'T', 'B'));
    }
}
