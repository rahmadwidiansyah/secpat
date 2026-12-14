<?php

namespace App\Support\Push;

interface PushSender
{
    /**
     * Deliver one push message and return the provider message id when known.
     *
     * @throws PushDeliveryException
     */
    public function send(PushMessage $message): ?string;
}
