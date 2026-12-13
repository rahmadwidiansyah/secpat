<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Enums\AssignmentStatus;
use App\Enums\ScheduleStatus;
use App\Http\Controllers\Controller;
use App\Models\PatrolSchedule;
use App\Models\Shift;
use App\Support\AuditLogger;
use Carbon\CarbonImmutable;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

class ScheduleController extends Controller
{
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
                'assignments.guardUser:id,name,username',
                'assignments.route:id,code,name',
            ])
            ->withCount('assignments')
            ->when($data['from'] ?? null, fn ($query, $from) => $query->where('duty_date', '>=', $from))
            ->when($data['to'] ?? null, fn ($query, $to) => $query->where('duty_date', '<=', $to))
            ->when($data['status'] ?? null, fn ($query, $status) => $query->where('status', $status))
            ->when($data['shift_id'] ?? null, fn ($query, $id) => $query->where('shift_id', $id))
            ->orderByDesc('duty_date')
            ->orderBy('starts_at')
            ->paginate($data['per_page'] ?? 50);

        return response()->json($schedules);
    }

    public function show(PatrolSchedule $schedule): JsonResponse
    {
        return response()->json([
            'data' => $schedule->load(['shift', 'assignments.guardUser', 'assignments.route']),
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
        ]);

        $shift = Shift::findOrFail($data['shift_id']);

        [$startsAt, $endsAt] = $this->resolveWindow($shift, $data);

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

        AuditLogger::log('schedule.created', $schedule, [], [
            'duty_date' => $schedule->duty_date?->toDateString(),
            'starts_at' => $schedule->starts_at?->toIso8601ZuluString(),
            'ends_at' => $schedule->ends_at?->toIso8601ZuluString(),
        ]);

        return response()->json(['data' => $schedule->load('shift')], 201);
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

        $schedule->update($data);

        AuditLogger::log('schedule.updated', $schedule, $before, $schedule->only([
            'starts_at', 'ends_at', 'status', 'notes',
        ]));

        return response()->json(['data' => $schedule->fresh(['shift', 'assignments.guardUser'])]);
    }

    public function publish(PatrolSchedule $schedule): JsonResponse
    {
        if ($schedule->status === ScheduleStatus::Cancelled) {
            return response()->json([
                'message' => 'Cancelled schedules cannot be published.',
                'code' => 'SCHEDULE_CANCELLED',
            ], 422);
        }

        if ($schedule->assignments()->count() === 0) {
            return response()->json([
                'message' => 'Add at least one assignment before publishing.',
                'code' => 'SCHEDULE_EMPTY',
            ], 422);
        }

        $schedule->forceFill(['status' => ScheduleStatus::Published])->save();

        AuditLogger::log('schedule.published', $schedule, [], ['status' => 'published']);

        return response()->json(['data' => $schedule->fresh(['shift', 'assignments.guardUser'])]);
    }

    public function purge(PatrolSchedule $schedule): JsonResponse
    {
        if ($schedule->status !== ScheduleStatus::Cancelled) {
            return response()->json([
                'message' => 'Only a cancelled schedule can be deleted permanently.',
                'code' => 'SCHEDULE_NOT_CANCELLED',
            ], 422);
        }

        if ($schedule->assignments()->where('status', '!=', AssignmentStatus::Cancelled->value)->exists()) {
            return response()->json([
                'message' => 'Schedule still has active assignments. Cancel or delete them first.',
                'code' => 'RESOURCE_IN_USE',
            ], 422);
        }

        $before = $schedule->toArray();
        DB::transaction(function () use ($schedule) {
            $schedule->assignments()->delete();
            $schedule->delete();
        });

        AuditLogger::log('schedule.purged', $schedule, $before, []);

        return response()->json(['message' => 'Schedule deleted.']);
    }

    public function destroy(PatrolSchedule $schedule): JsonResponse
    {
        if ($schedule->assignments()->exists()) {
            return response()->json([
                'message' => 'Schedule has assignments. Cancel it instead of deleting.',
                'code' => 'RESOURCE_IN_USE',
            ], 422);
        }

        $schedule->delete();

        AuditLogger::log('schedule.deleted', $schedule, $schedule->toArray(), []);

        return response()->json(['message' => 'Schedule deleted.']);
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
                    'ends_at' => ['The end time must be after the start time.'],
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
