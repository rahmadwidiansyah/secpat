<?php

namespace App\Services;

use App\Models\Device;

final class DeviceBindingResult
{
    /**
     * @param  list<string>  $replacedDeviceIds
     */
    public function __construct(
        public readonly Device $device,
        public readonly array $replacedDeviceIds = [],
    ) {}
}
