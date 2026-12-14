<?php

namespace App\Support\Push;

use RuntimeException;

class PushDeliveryException extends RuntimeException
{
    public function __construct(
        public readonly int $httpStatus,
        public readonly ?string $providerStatus = null,
    ) {
        parent::__construct("Push delivery failed ({$httpStatus}".($providerStatus ? ": {$providerStatus}" : '').').');
    }
}
