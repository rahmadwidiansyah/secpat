<?php

namespace App\Http\Controllers\Api\V1\Mobile\Concerns;

use App\Enums\DeviceStatus;
use App\Exceptions\ApiException;
use App\Models\Device;
use Illuminate\Http\Request;

trait ResolvesBoundDevice
{
    protected function boundDevice(Request $request): Device
    {
        $token = $request->user()?->currentAccessToken();
        $abilities = $token?->abilities ?? [];

        foreach ($abilities as $ability) {
            if (! str_starts_with($ability, 'device:')) {
                continue;
            }

            $device = Device::find(substr($ability, 7));

            if ($device === null || $device->status !== DeviceStatus::Active || $device->revoked_at !== null) {
                throw new ApiException('DEVICE_REVOKED', 401);
            }

            return $device;
        }

        throw new ApiException('DEVICE_NOT_BOUND', 403);
    }
}
