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
use App\Services\Admin\AssignmentProgressService;
use App\Services\Mobile\SyncChangeRecorder;
use App\Support\AuditLogger;
use Illuminate\Database\QueryException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

class AssignmentController extends Controller
{
    public function __construct(
        private readonly AssignmentProgressService $progress,
        private readonly SyncChangeRecorder $changes,
    ) {}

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
                'routes.route:id,code,name,sequence_mode,version',
                'dutySession',
                'patrolSessions',
            ])
            ->when($data['schedule_id'] ?? null, fn ($query, $id) => $query->where('schedule_id', $id))
            ->when($data['guard_user_id'] ?? null, fn ($query, $id) => $query->where('guard_user_id', $id))
            ->when($data['route_id'] ?? null, fn ($query, $id) => $query->whereHas('routes', fn ($q) => $q->where('route_id', $id)))
            ->when($data['status'] ?? null, fn ($query, $status) => $query->where('status', $status))
            ->when($data['from'] ?? null, fn ($query, $from) => $query->where('window_start_at', '>=', $from))
            ->when($data['to'] ?? null, fn ($query, $to) => $query->where('window_end_at', '<=', $to))
            ->orderBy('window_start_at')
            ->paginate($data['per_page'] ?? 100)
            ->through(fn (ScheduleAssignment $assignment) => $this->progress->decorateAssignment($assignment));

        return response()->json($assignments);
    }

    public function store(Request $request): JsonResponse
    {
        $data = $request->validate([
            'schedule_id' => ['required', 'uuid', 'exists:patrol_schedules,id'],
            'guard_user_id' => ['required', 'uuid', 'exists:users,id'],
            'routes' => ['sometimes', 'array', 'min:1'],
            'routes.*.route_id' => ['required', 'uuid', 'exists:patrol_routes,id'],
            'routes.*.expected_patrol_count' => ['nullable', 'integer', 'min:1', 'max:50'],
            'routes.*.sort_order' => ['nullable', 'integer', 'min:0'],
            'route_id' => ['nullable', 'uuid', 'exists:patrol_routes,id'],
            'expected_patrol_count' => ['nullable', 'integer', 'min:1', 'max:50'],
        ]);

        $schedule = PatrolSchedule::findOrFail($data['schedule_id']);

        if ($schedule->status->value === 'cancelled') {
            return response()->json([
                'message' => 'Tidak bisa menambah petugas pada jadwal yang sudah dibatalkan.',
                'code' => 'SCHEDULE_CANCELLED',
            ], 422);
        }

        $guard = User::findOrFail($data['guard_user_id']);

        if ($guard->role !== UserRole::Guard || $guard->status !== UserStatus::Active) {
            return response()->json([
                'message' => 'Hanya akun Security aktif yang bisa ditugaskan.',
                'code' => 'INVALID_GUARD',
            ], 422);
        }

        $rawRoutes = $this->routesFromRequest($data);
        $routes = $this->normalizeRoutes($rawRoutes);

        $overlap = ScheduleAssignment::query()
            ->where('guard_user_id', $guard->id)
            ->where('status', '!=', AssignmentStatus::Cancelled->value)
            ->where('window_start_at', '<', $schedule->ends_at)
            ->where('window_end_at', '>', $schedule->starts_at)
            ->exists();

        if ($overlap) {
            return response()->json([
                'message' => 'Satpam sudah punya penugasan yang tumpang tindih dengan jam ini.',
                'code' => 'GUARD_SCHEDULE_OVERLAP',
            ], 422);
        }

        try {
            $assignment = DB::transaction(function () use ($schedule, $guard, $routes) {
                $assignment = ScheduleAssignment::create([
                    'schedule_id' => $schedule->id,
                    'guard_user_id' => $guard->id,
                    'window_start_at' => $schedule->starts_at,
                    'window_end_at' => $schedule->ends_at,
                ]);

                $this->writeRoutes($assignment, $routes);
                $this->changes->record('assignment', $assignment->id, $this->progress->syncPayload($assignment->fresh(['routes.route'])));

                return $assignment;
            });
        } catch (QueryException $e) {
            if ($e->getCode() === '23P01') {
                return response()->json([
                    'message' => 'Satpam sudah punya penugasan yang tumpang tindih dengan jam ini.',
                    'code' => 'GUARD_SCHEDULE_OVERLAP',
                ], 422);
            }

            if ($e->getCode() === '23505') {
                return response()->json([
                    'message' => 'Satpam sudah ditugaskan pada jadwal ini.',
                    'code' => 'GUARD_ALREADY_ASSIGNED',
                ], 422);
            }

            throw $e;
        }

        AuditLogger::log('assignment.created', $assignment, [], [
            'schedule_id' => $schedule->id,
            'guard_user_id' => $guard->id,
            'route_ids' => array_column($routes, 'route_id'),
        ]);

        return response()->json([
            'data' => $this->progress->decorateAssignment($assignment->fresh(['schedule.shift', 'guardUser', 'routes.route', 'dutySession', 'patrolSessions'])),
        ], 201);
    }

    public function update(Request $request, ScheduleAssignment $assignment): JsonResponse
    {
        $data = $request->validate([
            'routes' => ['sometimes', 'array', 'min:1'],
            'routes.*.route_id' => ['required', 'uuid', 'exists:patrol_routes,id'],
            'routes.*.expected_patrol_count' => ['nullable', 'integer', 'min:1', 'max:50'],
            'routes.*.sort_order' => ['nullable', 'integer', 'min:0'],
            'status' => ['sometimes', Rule::in(['cancelled'])],
        ]);

        if (($data['status'] ?? null) === 'cancelled') {
            return $this->cancel($assignment);
        }

        if ($assignment->status === AssignmentStatus::Cancelled) {
            return response()->json([
                'message' => 'Penugasan yang sudah dibatalkan tidak bisa diubah.',
                'code' => 'ASSIGNMENT_CANCELLED',
            ], 422);
        }

        if (! array_key_exists('routes', $data)) {
            return response()->json([
                'message' => 'Tidak ada perubahan rute yang dikirim.',
                'code' => 'NO_CHANGES',
            ], 422);
        }

        if ($assignment->dutySession()->exists()) {
            return response()->json([
                'message' => 'Rute penugasan tidak bisa diubah karena sesi tugas sudah dimulai.',
                'code' => 'ASSIGNMENT_ROUTES_LOCKED',
            ], 422);
        }

        $routes = $this->normalizeRoutes($data['routes']);
        $assignment->load('routes');
        $beforeRoutes = $assignment->routes->map->only(['route_id', 'expected_patrol_count', 'sort_order'])->values()->all();

        DB::transaction(function () use ($assignment, $routes) {
            $assignment->routes()->delete();
            $this->writeRoutes($assignment, $routes);
            $this->changes->record('assignment', $assignment->id, $this->progress->syncPayload($assignment->fresh(['routes.route'])));
        });

        AuditLogger::log('assignment.updated', $assignment, ['routes' => $beforeRoutes], [
            'routes' => array_map(fn (array $r) => [
                'route_id' => $r['route_id'],
                'expected_patrol_count' => $r['expected_patrol_count'],
                'sort_order' => $r['sort_order'],
            ], $routes),
        ]);

        return response()->json([
            'data' => $this->progress->decorateAssignment($assignment->fresh(['schedule.shift', 'guardUser', 'routes.route', 'dutySession', 'patrolSessions'])),
        ]);
    }

    public function destroy(ScheduleAssignment $assignment): JsonResponse
    {
        return $this->cancel($assignment);
    }

    private function cancel(ScheduleAssignment $assignment): JsonResponse
    {
        $hasActiveWork = $assignment->dutySession()
            ->where('status', 'active')
            ->exists()
            || $assignment->patrolSessions()->where('status', 'in_progress')->exists();

        if ($hasActiveWork) {
            return response()->json([
                'message' => 'Penugasan tidak bisa dibatalkan karena masih ada tugas aktif atau patroli berjalan.',
                'code' => 'ASSIGNMENT_HAS_ACTIVE_WORK',
            ], 422);
        }

        if ($assignment->status !== AssignmentStatus::Cancelled) {
            $assignment->forceFill(['status' => AssignmentStatus::Cancelled])->save();
            $this->changes->record('assignment', $assignment->id, $this->progress->syncPayload($assignment->fresh(['routes.route'])));
            AuditLogger::log('assignment.cancelled', $assignment, [], ['status' => 'cancelled']);
        }

        return response()->json(['message' => 'Penugasan dibatalkan.']);
    }

    public function purge(ScheduleAssignment $assignment): JsonResponse
    {
        if ($assignment->status !== AssignmentStatus::Cancelled) {
            return response()->json([
                'message' => 'Hanya penugasan yang dibatalkan yang bisa dihapus permanen.',
                'code' => 'ASSIGNMENT_NOT_CANCELLED',
            ], 422);
        }

        $before = $assignment->toArray();

        $inUse = DB::table('duty_sessions')->where('assignment_id', $assignment->id)->exists()
            || DB::table('patrol_sessions')->where('assignment_id', $assignment->id)->exists();

        if ($inUse) {
            return response()->json([
                'message' => 'Penugasan punya sesi tugas atau patroli sehingga tidak bisa dihapus permanen.',
                'code' => 'ASSIGNMENT_IN_USE',
            ], 422);
        }

        $assignment->delete();

        AuditLogger::log('assignment.purged', $assignment, $before, []);

        return response()->json(['message' => 'Penugasan dihapus.']);
    }

    /**
     * @param  array<string, mixed>  $data
     * @return array<int, array<string, mixed>>
     */
    private function routesFromRequest(array $data): array
    {
        if (isset($data['routes']) && is_array($data['routes'])) {
            return $data['routes'];
        }

        if (isset($data['route_id'])) {
            return [[
                'route_id' => $data['route_id'],
                'expected_patrol_count' => $data['expected_patrol_count'] ?? 1,
                'sort_order' => 0,
            ]];
        }

        throw ValidationException::withMessages([
            'routes' => ['Pilih minimal satu rute.'],
        ]);
    }

    /**
     * @param  array<int, array<string, mixed>>  $rawRoutes
     * @return array<int, array{route_id: string, expected_patrol_count: int, sort_order: int}>
     */
    private function normalizeRoutes(array $rawRoutes): array
    {
        if ($rawRoutes === []) {
            throw ValidationException::withMessages([
                'routes' => ['Pilih minimal satu rute.'],
            ]);
        }

        $normalized = [];
        $seen = [];

        foreach (array_values($rawRoutes) as $index => $route) {
            $routeId = (string) $route['route_id'];

            if (isset($seen[$routeId])) {
                throw ValidationException::withMessages([
                    "routes.$index.route_id" => ['Rute tidak boleh dipilih lebih dari sekali.'],
                ]);
            }
            $seen[$routeId] = true;

            $model = PatrolRoute::find($routeId);
            if ($model === null || ! $model->is_active) {
                throw ValidationException::withMessages([
                    "routes.$index.route_id" => ['Rute tidak aktif.'],
                ]);
            }

            $normalized[] = [
                'route_id' => $routeId,
                'expected_patrol_count' => (int) ($route['expected_patrol_count'] ?? 1),
                'sort_order' => (int) ($route['sort_order'] ?? $index),
            ];
        }

        return $normalized;
    }

    /**
     * @param  array<int, array{route_id: string, expected_patrol_count: int, sort_order: int}>  $routes
     */
    private function writeRoutes(ScheduleAssignment $assignment, array $routes): void
    {
        foreach ($routes as $route) {
            $assignment->routes()->create($route);
        }
    }
}
