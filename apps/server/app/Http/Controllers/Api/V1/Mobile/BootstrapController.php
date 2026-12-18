<?php

namespace App\Http\Controllers\Api\V1\Mobile;

use App\Enums\UserRole;
use App\Http\Controllers\Controller;
use App\Models\BuildingFloor;
use App\Models\BuildingRoom;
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

        // Read the cursor before loading entities: anything committed during
        // the dump is then replayed by the next pull instead of being skipped.
        $initialChangeCursor = (int) DB::table('sync_changes')->max('cursor');

        $assignments = $user->role === UserRole::Guard
            ? ScheduleAssignment::query()
                ->with(['schedule.shift:id,code,name,starts_at,ends_at', 'routes.route:id,code,name,sequence_mode,version'])
                ->where('guard_user_id', $user->id)
                ->where('status', '!=', 'cancelled')
                ->where('window_end_at', '>=', now()->subDay())
                ->orderBy('window_start_at')
                ->limit(50)
                ->get()
            : collect();

        $checkpoints = Checkpoint::query()
            ->where('is_active', true)
            ->with([
                'zone.building:id,code,name',
                'checklistItems' => fn ($query) => $query
                    ->where('is_active', true)
                    ->orderBy('sort_order'),
            ])
            ->orderBy('name')
            ->get();

        $floors = BuildingFloor::query()
            ->where('is_active', true)
            ->orderBy('building_id')
            ->orderBy('floor_number')
            ->get();

        $rooms = BuildingRoom::query()
            ->where('is_active', true)
            ->orderBy('floor_id')
            ->orderBy('room_code')
            ->get();

        $routes = PatrolRoute::query()
            ->where('is_active', true)
            ->with('checkpoints.checkpoint:id,code,name,requires_photo,selfie_eligible')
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

        $service = app(\App\Services\Admin\AssignmentProgressService::class);
        $assignments = $assignments->map(function (ScheduleAssignment $assignment) use ($service) {
            $data = $assignment->toArray();
            unset($data['routes']);
            $data['routes'] = $service->mobileRoutes($assignment);

            return $data;
        })->values();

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
            'floors' => $floors,
            'rooms' => $rooms,
            'routes' => $routes,
            'qr_keys' => $keys,
            'initial_change_cursor' => $initialChangeCursor,
        ]);
    }
}
