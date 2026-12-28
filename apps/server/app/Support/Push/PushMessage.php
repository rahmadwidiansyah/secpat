<?php

namespace App\Support\Push;

final readonly class PushMessage
{
    /**
     * @param  array<string, string|int|float|bool>  $data
     */
    public function __construct(
        public string $token,
        public string $title,
        public string $body,
        public array $data = [],
        public bool $highPriority = true,
        public bool $urgent = false,
        public bool $dataOnly = false,
    ) {}
}
