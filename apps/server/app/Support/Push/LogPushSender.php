<?php

namespace App\Support\Push;

use Illuminate\Support\Facades\Log;

/**
 * Default sender for local development: records the message instead of
 * contacting a provider, so the urgent pipeline can run without credentials.
 */
class LogPushSender implements PushSender
{
    public function send(PushMessage $message): ?string
    {
        Log::info('push_message', [
            'token' => $message->token,
            'title' => $message->title,
            'body' => $message->body,
            'data' => $message->data,
        ]);

        return null;
    }
}
