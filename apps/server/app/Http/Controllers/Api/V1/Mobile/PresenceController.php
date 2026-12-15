<?php

namespace App\Http\Controllers\Api\V1\Mobile;

use App\Exceptions\ApiException;
use App\Http\Controllers\Controller;
use App\Models\AppSetting;
use App\Models\Device;
use App\Models\GuardPresence;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/**
 * On-duty presence ("online"), separate from a duty session check-in and from
 * a patrol round. Other guards and the SOS buzzer use it to know who is online.
 */
class PresenceController extends Controller
{
    public function show(Request $request): JsonResponse
    {
        $presence = GuardPresence::query()
            ->where('user_id', $request->user()->id)
            ->first();

        return response()->json(['data' => $this->payload($presence)]);
    }

    public function update(Request $request): JsonResponse
    {
        $data = $request->validate([
            'status' => ['required', 'string', 'in:online,offline'],
            'latitude' => ['nullable', 'numeric', 'between:-90,90'],
            'longitude' => ['nullable', 'numeric', 'between:-180,180'],
        ]);

        $presence = GuardPresence::query()->firstOrNew([
            'user_id' => $request->user()->id,
        ]);

        if ($data['status'] === 'online') {
            $this->assertInsideOffice(
                $data['latitude'] ?? $presence->latitude,
                $data['longitude'] ?? $presence->longitude,
            );
        }

        $presence->fill([
            'device_id' => $this->optionalDevice($request)?->id,
            'status' => $data['status'],
            'latitude' => $data['latitude'] ?? $presence->latitude,
            'longitude' => $data['longitude'] ?? $presence->longitude,
            // last_seen_at is the heartbeat: offline clears it so a stale row
            // can never look online.
            'last_seen_at' => $data['status'] === 'online' ? now() : null,
        ])->save();

        return response()->json(['data' => $this->payload($presence)]);
    }

    /**
     * The office geofence applies when going online, unless a supervisor has
     * switched the location requirement off in settings.
     */
    private function assertInsideOffice(mixed $latitude, mixed $longitude): void
    {
        $geofence = AppSetting::presenceGeofence();

        if (! $geofence['enabled']) {
            return;
        }

        if ($latitude === null || $longitude === null) {
            throw new ApiException('LOCATION_REQUIRED', 422);
        }

        $distance = self::distanceMeters(
            (float) $latitude,
            (float) $longitude,
            $geofence['latitude'],
            $geofence['longitude'],
        );

        if ($distance > $geofence['radius_m']) {
            throw new ApiException('OUTSIDE_OFFICE_AREA', 422, null, [
                'distance_m' => (int) round($distance),
                'radius_m' => $geofence['radius_m'],
            ]);
        }
    }

    private static function distanceMeters(
        float $lat1,
        float $lon1,
        float $lat2,
        float $lon2,
    ): float {
        $earth = 6371000.0;
        $dLat = deg2rad($lat2 - $lat1);
        $dLon = deg2rad($lon2 - $lon1);
        $a = sin($dLat / 2) ** 2
            + cos(deg2rad($lat1)) * cos(deg2rad($lat2)) * sin($dLon / 2) ** 2;

        return 2 * $earth * asin(min(1.0, sqrt($a)));
    }

    private function optionalDevice(Request $request): ?Device
    {
        $abilities = $request->user()?->currentAccessToken()?->abilities ?? [];

        foreach ($abilities as $ability) {
            if (str_starts_with($ability, 'device:')) {
                return Device::find(substr($ability, 7));
            }
        }

        return null;
    }

    /**
     * @return array<string, mixed>
     */
    private function payload(?GuardPresence $presence): array
    {
        return [
            'status' => $presence?->status ?? 'offline',
            'online' => $presence?->isOnline() ?? false,
            'last_seen_at' => $presence?->last_seen_at?->toIso8601ZuluString(),
        ];
    }
}
