<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Models\GuardPresence;
use Illuminate\Http\JsonResponse;

class PresenceController extends Controller
{
    public function index(): JsonResponse
    {
        $rows = GuardPresence::query()
            ->with(['user:id,name,username,role', 'device:id,device_name'])
            ->orderByDesc('last_seen_at')
            ->get()
            ->map(fn (GuardPresence $presence) => [
                'user_id' => $presence->user_id,
                'name' => $presence->user?->name,
                'username' => $presence->user?->username,
                'device_name' => $presence->device?->device_name,
                'status' => $presence->status,
                'online' => $presence->isOnline(),
                'latitude' => $presence->latitude,
                'longitude' => $presence->longitude,
                'last_seen_at' => $presence->last_seen_at?->toIso8601ZuluString(),
            ]);

        return response()->json(['data' => $rows]);
    }
}
