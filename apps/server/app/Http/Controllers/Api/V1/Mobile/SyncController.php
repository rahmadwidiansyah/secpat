<?php

namespace App\Http\Controllers\Api\V1\Mobile;

use App\Http\Controllers\Api\V1\Mobile\Concerns\ResolvesBoundDevice;
use App\Http\Controllers\Controller;
use App\Models\DeviceSyncCursor;
use App\Services\Mobile\SyncPushService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class SyncController extends Controller
{
    use ResolvesBoundDevice;

    public const DEFAULT_LIMIT = 200;

    public const MAX_LIMIT = 500;

    public function __construct(private readonly SyncPushService $push) {}

    public function push(Request $request): JsonResponse
    {
        $device = $this->boundDevice($request);

        $data = $request->validate([
            'sync_batch_id' => ['required', 'uuid'],
            'device_id' => ['required', 'uuid'],
            'installation_id' => ['nullable', 'uuid'],
            'client_version' => ['nullable', 'string', 'max:40'],
            'events' => ['required', 'array', 'max:'.SyncPushService::MAX_EVENTS],
        ]);

        $result = $this->push->push($request->user(), $device, $data);

        return response()->json($result);
    }

    public function pull(Request $request): JsonResponse
    {
        $device = $this->boundDevice($request);

        $fromCursor = max(0, (int) $request->query('cursor', 0));
        $limit = min(self::MAX_LIMIT, max(1, (int) $request->query('limit', self::DEFAULT_LIMIT)));

        $maxCursor = (int) DB::table('sync_changes')->max('cursor');
        $minCursor = DB::table('sync_changes')->min('cursor');

        // Cursor can only move forward; a cursor past the end, or before a
        // pruned prefix, means the client must resync from bootstrap.
        if ($fromCursor > $maxCursor
            || ($fromCursor > 0 && $minCursor !== null && $fromCursor < (int) $minCursor - 1)) {
            return response()->json(['message' => 'CURSOR_EXPIRED', 'code' => 'CURSOR_EXPIRED'], 422);
        }

        $user = $request->user();

        $query = DB::table('sync_changes')
            ->where('cursor', '>', $fromCursor)
            ->orderBy('cursor');

        if ($user->isGuard()) {
            $query->where(function ($query) use ($user) {
                $query->whereIn('entity_type', [
                    'route', 'checkpoint', 'qr_key', 'shift', 'schedule',
                    'assignment', 'building', 'zone', 'patrol_route_checkpoint',
                ])->orWhere(function ($query) use ($user) {
                    $query->whereIn('entity_type', ['patrol_session', 'duty_session', 'patrol_finding'])
                        ->whereRaw("payload->>'guard_user_id' = ?", [$user->id]);
                })->orWhere(function ($query) use ($user) {
                    $query->where('entity_type', 'face_verification')
                        ->whereRaw("payload->>'guard_user_id' = ?", [$user->id]);
                })->orWhere(function ($query) use ($user) {
                    $query->where('entity_type', 'incident')
                        ->where(function ($query) use ($user) {
                            $query->whereRaw("payload->>'reporter_user_id' = ?", [$user->id])
                                ->orWhereRaw("jsonb_exists(payload->'recipient_user_ids', ?)", [$user->id]);
                        });
                });
            });
        }

        $rows = $query->limit($limit + 1)->get();
        $hasMore = $rows->count() > $limit;
        $rows = $rows->take($limit);

        $changes = $rows->map(fn ($row) => [
            'change_id' => (int) $row->cursor,
            'entity_type' => $row->entity_type,
            'entity_id' => $row->entity_id,
            'operation' => $row->change_type,
            'payload' => json_decode($row->payload, true),
        ])->values();

        $nextCursor = $changes->last()['change_id'] ?? $fromCursor;

        DeviceSyncCursor::updateOrCreate(
            ['device_id' => $device->id],
            ['last_pull_cursor' => $nextCursor, 'last_successful_sync_at' => now()],
        );

        return response()->json([
            'from_cursor' => $fromCursor,
            'next_cursor' => $nextCursor,
            'has_more' => $hasMore,
            'server_time' => now()->toIso8601ZuluString(),
            'changes' => $changes,
        ]);
    }

    public function status(Request $request): JsonResponse
    {
        $device = $this->boundDevice($request);

        $cursor = DeviceSyncCursor::firstOrCreate(
            ['device_id' => $device->id],
            ['last_pull_cursor' => 0, 'last_successful_sync_at' => null],
        );

        return response()->json([
            'data' => [
                'device_id' => $device->id,
                'last_pull_cursor' => $cursor->last_pull_cursor,
                'last_successful_sync_at' => $cursor->last_successful_sync_at?->toIso8601ZuluString(),
                'latest_cursor' => (int) DB::table('sync_changes')->max('cursor'),
                'server_time' => now()->toIso8601ZuluString(),
            ],
        ]);
    }
}
