<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Enums\AssignmentStatus;
use App\Enums\UserRole;
use App\Enums\UserStatus;
use App\Http\Controllers\Controller;
use App\Models\PatrolRoute;
use App\Models\PatrolSchedule;
use App\Models\ScheduleAssignment;
use App\Models\User;
use App\Support\AuditLogger;
use Illuminate\Database\QueryException;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\DB;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class AssignmentController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $data = $request->validate([
            'schedule_id' => ['nullable', 'uuid'],
            'guard_user_id' => ['nullable', 'uuid'],
            'route_id' => ['nullable', 'uuid'],
            'status' => ['nullable', Rule::enum(AssignmentStatus::class)],
            'from' => ['nullable', 'date'],
            'to' => ['nullable', 'date'],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:200'],
        ]);

        $assignments = ScheduleAssignment::query()
            ->with([
                'schedule.shift:id,code,name',
                'guardUser:id,name,username',
                'route:id,code,name',
            ])
            ->when($data['schedule_id'] ?? null, fn ($query, $id) => $query->where('schedule_id', $id))
            ->when($data['guard_user_id'] ?? null, fn ($query, $id) => $query->where('guard_user_id', $id))
            ->when($data['route_id'] ?? null, fn ($query, $id) => $query->where('route_id', $id))
            ->when($data['status'] ?? null, fn ($query, $status) => $query->where('status', $status))
            ->when($data['from'] ?? null, fn ($query, $from) => $query->where('window_start_at', '>=', $from))
            ->when($data['to'] ?? null, fn ($query, $to) => $query->where('window_end_at', '<=', $to))
            ->orderBy('window_start_at')
            ->paginate($data['per_page'] ?? 100);

        return response()->json($assignments);
    }

    public function store(Request $request): JsonResponse
    {
        $data = $request->validate([
            'schedule_id' => ['required', 'uuid', 'exists:patrol_schedules,id'],
            'guard_user_id' => ['required', 'uuid', 'exists:users,id'],
            'route_id' => ['required', 'uuid', 'exists:patrol_routes,id'],
            'expected_patrol_count' => ['nullable', 'integer', 'min:1', 'max:50'],
        ]);

        $schedule = PatrolSchedule::findOrFail($data['schedule_id']);

        if ($schedule->status->value === 'cancelled') {
            return response()->json([
                'message' => 'Cannot assign a guard to a cancelled schedule.',
                'code' => 'SCHEDULE_CANCELLED',
            ], 422);
        }

        $guard = User::findOrFail($data['guard_user_id']);

        if ($guard->role !== UserRole::Guard || $guard->status !== UserStatus::Active) {
            return response()->json([
                'message' => 'Selected user is not an active guard.',
                'code' => 'INVALID_GUARD',
            ], 422);
        }

        $route = PatrolRoute::findOrFail($data['route_id']);

        if (! $route->is_active) {
            return response()->json([
                'message' => 'Selected route is inactive.',
                'code' => 'ROUTE_INACTIVE',
            ], 422);
        }

        $overlap = ScheduleAssignment::query()
            ->where('guard_user_id', $guard->id)
            ->where('status', '!=', AssignmentStatus::Cancelled->value)
            ->where('window_start_at', '<', $schedule->ends_at)
            ->where('window_end_at', '>', $schedule->starts_at)
            ->exists();

        if ($overlap) {
            return response()->json([
                'message' => 'Guard already has an assignment that overlaps this window.',
                'code' => 'GUARD_SCHEDULE_OVERLAP',
            ], 422);
        }

        try {
            $assignment = ScheduleAssignment::create([
                'schedule_id' => $schedule->id,
                'guard_user_id' => $guard->id,
                'route_id' => $route->id,
                'window_start_at' => $schedule->starts_at,
                'window_end_at' => $schedule->ends_at,
                'expected_patrol_count' => $data['expected_patrol_count'] ?? 1,
            ]);
        } catch (QueryException $e) {
            if ($e->getCode() === '23P01') {
                return response()->json([
                    'message' => 'Guard already has an assignment that overlaps this window.',
                    'code' => 'GUARD_SCHEDULE_OVERLAP',
                ], 422);
            }

            throw $e;
        }

        AuditLogger::log('assignment.created', $assignment, [], [
            'schedule_id' => $schedule->id,
            'guard_user_id' => $guard->id,
            'route_id' => $route->id,
        ]);

        return response()->json([
            'data' => $assignment->load(['schedule.shift', 'guardUser', 'route']),
        ], 201);
    }

    public function update(Request $request, ScheduleAssignment $assignment): JsonResponse
    {
        $data = $request->validate([
            'route_id' => ['sometimes', 'uuid', 'exists:patrol_routes,id'],
            'expected_patrol_count' => ['sometimes', 'integer', 'min:1', 'max:50'],
            'status' => ['sometimes', Rule::enum(AssignmentStatus::class)],
        ]);

        $before = $assignment->only(['route_id', 'expected_patrol_count', 'status']);

        $assignment->update($data);

        AuditLogger::log('assignment.updated', $assignment, $before, $assignment->only([
            'route_id', 'expected_patrol_count', 'status',
        ]));

        return response()->json(['data' => $assignment->fresh(['schedule.shift', 'guardUser', 'route'])]);
    }

    public function destroy(ScheduleAssignment $assignment): JsonResponse
    {
        $assignment->forceFill(['status' => AssignmentStatus::Cancelled])->save();

        AuditLogger::log('assignment.cancelled', $assignment, [], ['status' => 'cancelled']);

        return response()->json(['message' => 'Assignment cancelled.']);
    }

    public function purge(ScheduleAssignment $assignment): JsonResponse
    {
        if ($assignment->status !== AssignmentStatus::Cancelled) {
            return response()->json([
                'message' => 'Only a cancelled assignment can be deleted permanently.',
                'code' => 'ASSIGNMENT_NOT_CANCELLED',
            ], 422);
        }

        $before = $assignment->toArray();

        // FK RESTRICT dari sesi tugas/patroli akan menjadi 500; tolak lebih awal
        // dengan pesan yang jelas.
        $inUse = DB::table('duty_sessions')->where('assignment_id', $assignment->id)->exists()
            || DB::table('patrol_sessions')->where('assignment_id', $assignment->id)->exists();

        if ($inUse) {
            return response()->json([
                'message' => 'Assignment has duty or patrol sessions and cannot be deleted.',
                'code' => 'ASSIGNMENT_IN_USE',
            ], 422);
        }

        $assignment->delete();

        AuditLogger::log('assignment.purged', $assignment, $before, []);

        return response()->json(['message' => 'Assignment deleted.']);
    }
}
