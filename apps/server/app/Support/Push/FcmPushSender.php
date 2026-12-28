<?php

namespace App\Support\Push;

use Illuminate\Support\Facades\Http;

/**
 * FCM HTTP v1 sender. Kept stateless so it can be swapped or faked in tests.
 */
class FcmPushSender implements PushSender
{
    public function __construct(private readonly ?FcmAccessTokenProvider $tokens = null) {}

    public function send(PushMessage $message): ?string
    {
        $projectId = (string) config('push.fcm.project_id');
        $accessToken = $this->accessToken();

        $data = array_map('strval', $message->data);
        $android = [
            'priority' => $message->highPriority ? 'HIGH' : 'NORMAL',
        ];
        $payload = [
            'token' => $message->token,
            'android' => $android,
            'data' => $data,
        ];

        if ($message->dataOnly) {
            // Native clients draw their own urgent notification with action
            // buttons and a looping alarm. Keeping this data-only prevents the
            // system from showing a second, actionless notification.
            $payload['android']['priority'] = ($message->highPriority || $message->urgent) ? 'HIGH' : 'NORMAL';
            $payload['data'] = array_merge($data, [
                'title' => $message->title,
                'body' => $message->body,
                'urgent' => $message->urgent ? '1' : '0',
            ]);
        } else {
            $payload['notification'] = [
                'title' => $message->title,
                'body' => $message->body,
            ];
            // Channel, sound, and vibration are defined by the Android app;
            // the payload only selects them.
            $payload['android']['notification'] = $message->urgent
                ? [
                    'channel_id' => 'secpat_urgent_v2',
                    'sound' => 'urgent_bib',
                    'notification_priority' => 'PRIORITY_MAX',
                    'visibility' => 'PUBLIC',
                    'default_vibrate_timings' => false,
                    'vibrate_timings' => ['0s', '0.8s', '0.4s', '0.8s', '0.4s', '0.8s', '0.4s', '0.8s', '0.4s', '1.5s'],
                ]
                : ['channel_id' => 'secpat_normal'];
        }

        $response = Http::withToken($accessToken)
            ->acceptJson()
            ->post("https://fcm.googleapis.com/v1/projects/{$projectId}/messages:send", [
                'message' => $payload,
            ]);

        if ($response->failed()) {
            throw new PushDeliveryException(
                $response->status(),
                $response->json('error.status'),
            );
        }

        $name = (string) $response->json('name');

        return $name === '' ? null : basename($name);
    }

    /** Static token for quick tests; service-account minting otherwise. */
    private function accessToken(): string
    {
        $static = (string) config('push.fcm.access_token');

        if ($static !== '') {
            return $static;
        }

        return ($this->tokens ?? app(FcmAccessTokenProvider::class))->token();
    }
}
