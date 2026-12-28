<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Enums\AssignmentStatus;
use App\Enums\ScheduleStatus;
use App\Enums\UserStatus;
use App\Http\Controllers\Controller;
use App\Models\PatrolSchedule;
use App\Models\ScheduleAssignment;
use App\Models\Shift;
use App\Models\User;
use App\Services\Admin\AssignmentProgressService;
use App\Services\Mobile\SyncChangeRecorder;
use App\Support\AuditLogger;
use Carbon\CarbonImmutable;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

class ScheduleController extends Controller
{
    public function __construct(
        private readonly AssignmentProgressService $progress,
        private readonly SyncChangeRecorder $changes,
    ) {}

    public function index(Request $request): JsonResponse
    {
        $data = $request->validate([
            'from' => ['nullable', 'date'],
            'to' => ['nullable', 'date'],
            'status' => ['nullable', Rule::enum(ScheduleStatus::class)],
            'shift_id' => ['nullable', 'uuid'],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:200'],
        ]);

        $schedules = PatrolSchedule::query()
            ->with([
                'shift:id,code,name,starts_at,ends_at',
                'assignments' => fn ($query) => $query->orderBy('created_at'),
                'assignments.guardUser:id,name,username',
                'assignments.routes.route:id,code,name,sequence_mode,version',
                'assignments.dutySession',
                'assignments.patrolSessions',
            ])
            ->withCount('assignments')
            ->when($data['from'] ?? null, fn ($query, $from) => $query->where('duty_date', '>=', $from))
            ->when($data['to'] ?? null, fn ($query, $to) => $query->where('duty_date', '<=', $to))
            ->when($data['status'] ?? null, fn ($query, $status) => $query->where('status', $status))
            ->when($data['shift_id'] ?? null, fn ($query, $id) => $query->where('shift_id', $id))
            ->orderByDesc('duty_date')
            ->orderBy('starts_at')
            ->paginate($data['per_page'] ?? 50)
            ->through(fn (PatrolSchedule $schedule) => $this->progress->decorateSchedule($schedule));

        return response()->json($schedules);
    }

    public function show(PatrolSchedule $schedule): JsonResponse
    {
        return response()->json([
            'data' => $this->progress->decorateSchedule($schedule),
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $data = $request->validate([
            'shift_id' => ['required', 'uuid', 'exists:shifts,id'],
            'duty_date' => ['required', 'date_format:Y-m-d'],
            'starts_at' => ['nullable', 'date'],
            'ends_at' => ['nullable', 'date', 'required_with:starts_at'],
            'early_start_minutes' => ['nullable', 'integer', 'min:0', 'max:1440'],
            'late_grace_minutes' => ['nullable', 'integer', 'min:0', 'max:1440'],
            'notes' => ['nullable', 'string'],
            'status' => ['nullable', Rule::in(['draft', 'published'])],
            'guard_user_ids' => ['nullable', 'array'],
            'guard_user_ids.*' => ['uuid', 'distinct', 'exists:users,id'],
        ]);

        $shift = Shift::query()->with('routes')->findOrFail($data['shift_id']);

        [$startsAt, $endsAt] = $this->resolveWindow($shift, $data);

        $guardIds = array_values(array_unique($data['guard_user_ids'] ?? []));

        if ($guardIds !== []) {
            if ($shift->routes->isEmpty()) {
                throw ValidationException::withMessages([
                    'guard_user_ids' => ['Shift ini belum punya rute default. Tambahkan rute default di shift atau tambah petugas dengan rute manual.'],
                ]);
            }

            foreach ($guardIds as $guardId) {
                $guard = User::find($guardId);
                if ($guard === null || $guard->role !== \App\Enums\UserRole::Guard || $guard->status !== UserStatus::Active) {
                    throw ValidationException::withMessages([
                        'guard_user_ids' => ['Hanya akun Security aktif yang bisa ditugaskan.'],
                    ]);
                }

                if ($this->hasOverlappingAssignment($guard->id, $startsAt, $endsAt)) {
                    throw ValidationException::withMessages([
                        'guard_user_ids' => ["{$guard->name} sudah punya penugasan di jam yang sama."],
                    ]);
                }
            }
        }

        $schedule = DB::transaction(function () use ($request, $data, $shift, $startsAt, $endsAt, $guardIds) {
            $schedule = PatrolSchedule::create([
                'shift_id' => $shift->id,
                'created_by_user_id' => $request->user()->id,
                'duty_date' => $data['duty_date'],
                'starts_at' => $startsAt,
                'ends_at' => $endsAt,
                'early_start_minutes' => $data['early_start_minutes'] ?? 0,
                'late_grace_minutes' => $data['late_grace_minutes'] ?? 0,
                'status' => $data['status'] ?? 'draft',
                'notes' => $data['notes'] ?? null,
            ]);

            foreach ($guardIds as $guardId) {
                $assignment = ScheduleAssignment::create([
                    'schedule_id' => $schedule->id,
                    'guard_user_id' => $guardId,
                    'window_start_at' => $startsAt,
                    'window_end_at' => $endsAt,
                ]);

                foreach ($shift->routes as $index => $route) {
                    $assignment->routes()->create([
                        'route_id' => $route->route_id,
                        'expected_patrol_count' => $route->expected_patrol_count,
                        'sort_order' => $route->sort_order ?? $index,
                    ]);
                }

                $this->changes->record('assignment', $assignment->id, $this->progress->syncPayload($assignment->fresh(['routes.route'])));
            }

            return $schedule;
        });

        AuditLogger::log('schedule.created', $schedule, [], [
            'duty_date' => $schedule->duty_date?->toDateString(),
            'starts_at' => $schedule->starts_at?->toIso8601ZuluString(),
            'ends_at' => $schedule->ends_at?->toIso8601ZuluString(),
        ]);

        return response()->json(['data' => $this->progress->decorateSchedule($schedule->fresh(['shift']))], 201);
    }

    public function update(Request $request, PatrolSchedule $schedule): JsonResponse
    {
        $data = $request->validate([
            'starts_at' => ['sometimes', 'date'],
            'ends_at' => ['sometimes', 'date'],
            'early_start_minutes' => ['sometimes', 'integer', 'min:0', 'max:1440'],
            'late_grace_minutes' => ['sometimes', 'integer', 'min:0', 'max:1440'],
            'notes' => ['sometimes', 'nullable', 'string'],
            'status' => ['sometimes', Rule::enum(ScheduleStatus::class)],
        ]);

        $before = $schedule->only(['starts_at', 'ends_at', 'status', 'notes']);

        if (array_key_exists('starts_at', $data) || array_key_exists('ends_at', $data)) {
            $startsAt = CarbonImmutable::parse($data['starts_at'] ?? $schedule->starts_at);
            $endsAt = CarbonImmutable::parse($data['ends_at'] ?? $schedule->ends_at);

            if ($endsAt->lessThanOrEqualTo($startsAt)) {
                throw ValidationException::withMessages([
                    'ends_at' => ['Jam selesai harus setelah jam mulai.'],
                ]);
            }
        }

        $cancelling = ($data['status'] ?? null) === ScheduleStatus::Cancelled->value
            || ($data['status'] ?? null) === ScheduleStatus::Cancelled;

        if ($cancelling) {
            $hasActiveWork = $schedule->assignments()
                ->where(function ($query) {
                    $query->whereHas('dutySession', fn ($duty) => $duty->where('status', 'active'))
                        ->orWhereHas('patrolSessions', fn ($patrol) => $patrol->where('status', 'in_progress'));
                })
                ->exists();

            if ($hasActiveWork) {
                return response()->json([
                    'message' => 'Jadwal tidak bisa dibatalkan karena masih ada tugas aktif atau patroli berjalan.',
                    'code' => 'SCHEDULE_HAS_ACTIVE_WORK',
                ], 422);
            }
        }

        DB::transaction(function () use ($schedule, $data, $cancelling) {
            $schedule->update($data);

            if ($cancelling) {
                $assignments = $schedule->assignments()
                    ->where('status', '!=', AssignmentStatus::Cancelled->value)
                    ->get();

                foreach ($assignments as $assignment) {
                    $assignment->forceFill(['status' => AssignmentStatus::Cancelled])->save();
                    $this->changes->record('assignment', $assignment->id, $this->progress->syncPayload($assignment->fresh(['routes.route'])));
                }
            }
        });

        AuditLogger::log('schedule.updated', $schedule, $before, $schedule->only([
            'starts_at', 'ends_at', 'status', 'notes',
        ]));

        return response()->json(['data' => $this->progress->decorateSchedule($schedule->fresh(['shift']))]);
    }

    public function publish(PatrolSchedule $schedule): JsonResponse
    {
        if ($schedule->status === ScheduleStatus::Cancelled) {
            return response()->json([
                'message' => 'Jadwal yang dibatalkan tidak bisa diterbitkan.',
                'code' => 'SCHEDULE_CANCELLED',
            ], 422);
        }

        if ($schedule->assignments()->where('status', '!=', AssignmentStatus::Cancelled->value)->count() === 0) {
            return response()->json([
                'message' => 'Tambahkan minimal satu petugas sebelum menerbitkan jadwal.',
                'code' => 'SCHEDULE_EMPTY',
            ], 422);
        }

        $schedule->forceFill(['status' => ScheduleStatus::Published])->save();

        AuditLogger::log('schedule.published', $schedule, [], ['status' => 'published']);

        return response()->json(['data' => $this->progress->decorateSchedule($schedule->fresh(['shift']))]);
    }

    public function purge(PatrolSchedule $schedule): JsonResponse
    {
        if ($schedule->status !== ScheduleStatus::Cancelled) {
            return response()->json([
                'message' => 'Hanya jadwal yang dibatalkan yang bisa dihapus permanen.',
                'code' => 'SCHEDULE_NOT_CANCELLED',
            ], 422);
        }

        if ($schedule->assignments()->where('status', '!=', AssignmentStatus::Cancelled->value)->exists()) {
            return response()->json([
                'message' => 'Jadwal masih punya penugasan aktif.',
                'code' => 'RESOURCE_IN_USE',
            ], 422);
        }

        $assignmentIds = $schedule->assignments()->pluck('id');
        $hasOperationalHistory = DB::table('duty_sessions')
            ->whereIn('assignment_id', $assignmentIds)
            ->exists()
            || DB::table('patrol_sessions')
                ->whereIn('assignment_id', $assignmentIds)
                ->exists();

        if ($hasOperationalHistory) {
            return response()->json([
                'message' => 'Jadwal punya riwayat tugas atau patroli sehingga tidak bisa dihapus permanen. Batalkan jadwal saja.',
                'code' => 'SCHEDULE_IN_USE',
            ], 422);
        }

        $before = $schedule->toArray();
        DB::transaction(function () use ($schedule) {
            $schedule->assignments()->delete();
            $schedule->delete();
        });

        AuditLogger::log('schedule.purged', $schedule, $before, []);

        return response()->json(['message' => 'Jadwal dihapus.']);
    }

    public function destroy(PatrolSchedule $schedule): JsonResponse
    {
        if ($schedule->assignments()->exists()) {
            return response()->json([
                'message' => 'Jadwal punya penugasan. Batalkan saja.',
                'code' => 'RESOURCE_IN_USE',
            ], 422);
        }

        $schedule->delete();

        AuditLogger::log('schedule.deleted', $schedule, $schedule->toArray(), []);

        return response()->json(['message' => 'Jadwal dihapus.']);
    }

    private function hasOverlappingAssignment(string $guardId, CarbonImmutable $startsAt, CarbonImmutable $endsAt): bool
    {
        return ScheduleAssignment::query()
            ->where('guard_user_id', $guardId)
            ->where('status', '!=', AssignmentStatus::Cancelled->value)
            ->where('window_start_at', '<', $endsAt)
            ->where('window_end_at', '>', $startsAt)
            ->exists();
    }

    /**
     * @param  array<string, mixed>  $data
     * @return array{0: CarbonImmutable, 1: CarbonImmutable}
     */
    private function resolveWindow(Shift $shift, array $data): array
    {
        $timezone = config('app.timezone');

        if (isset($data['starts_at'], $data['ends_at'])) {
            $startsAt = CarbonImmutable::parse($data['starts_at'])->setTimezone($timezone);
            $endsAt = CarbonImmutable::parse($data['ends_at'])->setTimezone($timezone);

            if ($endsAt->lessThanOrEqualTo($startsAt)) {
                throw ValidationException::withMessages([
                    'ends_at' => ['Jam selesai harus setelah jam mulai.'],
                ]);
            }

            return [$startsAt, $endsAt];
        }

        $startsAt = CarbonImmutable::parse($data['duty_date'].' '.$shift->starts_at, $timezone);
        $endsAt = CarbonImmutable::parse($data['duty_date'].' '.$shift->ends_at, $timezone);

        if ($shift->crosses_midnight || $endsAt->lessThanOrEqualTo($startsAt)) {
            $endsAt = $endsAt->addDay();
        }

        return [$startsAt, $endsAt];
    }
}
