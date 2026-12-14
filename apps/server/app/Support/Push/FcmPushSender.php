<?php

namespace App\Support\Push;

use Illuminate\Support\Facades\Http;

/**
 * FCM HTTP v1 sender. Kept stateless so it can be swapped or faked in tests.
 */
class FcmPushSender implements PushSender
{
    public function send(PushMessage $message): ?string
    {
        $projectId = (string) config('push.fcm.project_id');
        $accessToken = (string) config('push.fcm.access_token');

        $response = Http::withToken($accessToken)
            ->acceptJson()
            ->post("https://fcm.googleapis.com/v1/projects/{$projectId}/messages:send", [
                'message' => [
                    'token' => $message->token,
                    'notification' => [
                        'title' => $message->title,
                        'body' => $message->body,
                    ],
                    'android' => [
                        'priority' => $message->highPriority ? 'HIGH' : 'NORMAL',
                    ],
                    'data' => array_map('strval', $message->data),
                ],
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
}
