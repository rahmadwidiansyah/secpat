<?php

namespace App\Http\Middleware;

use App\Enums\DeviceStatus;
use App\Models\Device;
use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class EnsureActiveUser
{
    public function handle(Request $request, Closure $next): Response
    {
        $user = $request->user();

        if ($user === null) {
            abort(401, 'UNAUTHENTICATED');
        }

        if (! $user->isActive()) {
            abort(403, 'ACCOUNT_INACTIVE');
        }

        $token = $user->currentAccessToken();
        $abilities = $token?->abilities ?? [];

        foreach ($abilities as $ability) {
            if (! str_starts_with($ability, 'device:')) {
                continue;
            }

            $device = Device::find(substr($ability, 7));

            if ($device === null || $device->status !== DeviceStatus::Active || $device->revoked_at !== null) {
                abort(401, 'DEVICE_REVOKED');
            }
        }

        return $next($request);
    }
}
