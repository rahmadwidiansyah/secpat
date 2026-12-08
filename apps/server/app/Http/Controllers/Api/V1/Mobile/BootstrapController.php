<?php

namespace App\Http\Controllers\Api\V1\Mobile;

use App\Enums\UserRole;
use App\Http\Controllers\Controller;
use App\Models\Checkpoint;
use App\Models\PatrolRoute;
use App\Models\QrSigningKey;
use App\Models\ScheduleAssignment;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class BootstrapController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $user = $request->user();

        $assignments = $user->role === UserRole::Guard
            ? ScheduleAssignment::query()
                ->with(['schedule.shift:id,code,name,starts_at,ends_at', 'route.checkpoints.checkpoint'])
                ->where('guard_user_id', $user->id)
                ->where('status', '!=', 'cancelled')
                ->where('window_end_at', '>=', now()->subDay())
                ->orderBy('window_start_at')
                ->limit(50)
                ->get()
            : collect();

        $checkpoints = Checkpoint::query()
            ->where('is_active', true)
            ->with('zone.building:id,code,name')
            ->orderBy('name')
            ->get();

        $routes = PatrolRoute::query()
            ->where('is_active', true)
            ->with('checkpoints.checkpoint:id,code,name,requires_photo')
            ->orderBy('name')
            ->get();

        $keys = QrSigningKey::query()
            ->whereNull('revoked_at')
            ->orderByDesc('valid_from')
            ->get()
            ->map(fn (QrSigningKey $key) => [
                'key_id' => $key->key_id,
                'algorithm' => $key->algorithm,
                'public_key' => $key->public_key,
                'valid_from' => $key->valid_from?->toIso8601ZuluString(),
                'valid_until' => $key->valid_until?->toIso8601ZuluString(),
            ]);

        return response()->json([
            'server_time' => now()->toIso8601ZuluString(),
            'offline_lease_hours' => (int) config('patrol.offline_lease_hours', 24),
            'user' => [
                'id' => $user->id,
                'name' => $user->name,
                'username' => $user->username,
                'role' => $user->role,
                'status' => $user->status,
            ],
            'assignments' => $assignments,
            'checkpoints' => $checkpoints,
            'routes' => $routes,
            'qr_keys' => $keys,
            'initial_change_cursor' => (int) DB::table('sync_changes')->max('cursor'),
        ]);
    }
}
