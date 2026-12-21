<?php

namespace App\Services\Mobile;

use App\Enums\AssignmentStatus;
use App\Enums\ScheduleStatus;
use App\Exceptions\ApiException;
use App\Models\Device;
use App\Models\DutySession;
use App\Models\GuardPresence;
use App\Models\PatrolSession;
use App\Models\ScheduleAssignment;
use App\Models\User;
use App\Services\Admin\AssignmentProgressService;
use App\Support\AuditLogger;
use Illuminate\Database\QueryException;
use Illuminate\Support\Facades\DB;

class DutySessionService
{
    public function __construct(
        private readonly SyncChangeRecorder $changes,
        private readonly AssignmentProgressService $progress,
    ) {}

    /**
     * @param  array<string, mixed>  $data
     */
    public function start(User $guard, Device $device, array $data): DutySession
    {
        $assignment = ScheduleAssignment::query()
            ->with('schedule')
            ->find($data['assignment_id']);

        if ($assignment === null) {
            throw new ApiException('ASSIGNMENT_NOT_FOUND', 404);
        }

        if ($assignment->guard_user_id !== $guard->id) {
            throw new ApiException('ASSIGNMENT_NOT_OWNED', 403);
        }

        if ($assignment->status === AssignmentStatus::Cancelled) {
            throw new ApiException('ASSIGNMENT_CANCELLED', 422);
        }

        // One assignment is one duty. A replay of the same check-in (outbox
        // retry) gets the session it already created instead of a 409 that the
        // client can never resolve.
        $existingDuty = DutySession::query()
            ->where('assignment_id', $assignment->id)
            ->first();

        if ($existingDuty !== null) {
            if ($existingDuty->guard_user_id !== $guard->id) {
                throw new ApiException('ASSIGNMENT_NOT_OWNED', 403);
            }

            if ($existingDuty->status === 'active') {
                return $existingDuty->load(['assignment.schedule.shift', 'assignment.routes.route', 'device']);
            }

            throw new ApiException('ASSIGNMENT_ALREADY_COMPLETED', 422);
        }

        $schedule = $assignment->schedule;

        if ($schedule->status !== ScheduleStatus::Published) {
            throw new ApiException('SCHEDULE_NOT_PUBLISHED', 422);
        }

        $now = now();
        $opensAt = $assignment->window_start_at->copy()->subMinutes($schedule->early_start_minutes);
        $closesAt = $assignment->window_end_at->copy()->addMinutes($schedule->late_grace_minutes);

        if ($now->lt($opensAt) || $now->gt($closesAt)) {
            throw new ApiException('OUTSIDE_DUTY_WINDOW', 422);
        }

        // On-duty presence is its own state: a guard must be online before
        // checking in. Without it they may only read their schedule.
        $presence = GuardPresence::query()->where('user_id', $guard->id)->first();
        if ($presence === null || ! $presence->isOnline()) {
            throw new ApiException('GUARD_NOT_ON_DUTY', 403);
        }

        if (DutySession::query()->where('guard_user_id', $guard->id)->where('status', 'active')->exists()) {
            throw new ApiException('DUTY_SESSION_ALREADY_ACTIVE', 409);
        }

        try {
            $duty = DB::transaction(function () use ($guard, $device, $assignment, $data) {
                $duty = DutySession::create([
                    'assignment_id' => $assignment->id,
                    'guard_user_id' => $guard->id,
                    'device_id' => $device->id,
                    'check_in_device_at' => $data['check_in_device_at'] ?? now(),
                    'check_in_server_at' => now(),
                    'status' => 'active',
                    'start_location' => $data['start_location'] ?? null,
                ]);

                $this->changes->record('duty_session', $duty->id, $this->payload($duty));

                return $duty;
            });
        } catch (QueryException $e) {
            if ($e->getCode() === '23505') {
                $raced = DutySession::query()
                    ->where('assignment_id', $assignment->id)
                    ->first();

                if ($raced !== null) {
                    if ($raced->status === 'active') {
                        return $raced->load(['assignment.schedule.shift', 'assignment.routes.route', 'device']);
                    }

                    throw new ApiException('ASSIGNMENT_ALREADY_COMPLETED', 422);
                }

                throw new ApiException('DUTY_SESSION_ALREADY_ACTIVE', 409);
            }

            throw $e;
        }

        AuditLogger::log('duty.started', $duty, [], [
            'assignment_id' => $assignment->id,
            'device_id' => $device->id,
        ], $guard);

        return $duty->load(['assignment.schedule.shift', 'assignment.routes.route', 'device']);
    }

    /**
     * @param  array<string, mixed>  $data
     */
    public function end(User $guard, DutySession $duty, array $data): DutySession
    {
        if ($duty->guard_user_id !== $guard->id) {
            throw new ApiException('DUTY_SESSION_NOT_OWNED', 403);
        }

        if ($duty->status !== 'active') {
            throw new ApiException('DUTY_SESSION_NOT_ACTIVE', 422);
        }

        if (PatrolSession::query()
            ->where('duty_session_id', $duty->id)
            ->where('status', 'in_progress')
            ->exists()) {
            throw new ApiException('PATROL_SESSION_IN_PROGRESS', 409);
        }

        $duty->forceFill([
            'status' => 'completed',
            'check_out_device_at' => $data['check_out_device_at'] ?? now(),
            'check_out_server_at' => now(),
        ])->save();

        $this->changes->record('duty_session', $duty->id, $this->payload($duty));

        // One assignment is one duty: once checked out it must not be offered
        // again on the guard's device (the start endpoint refuses a second one).
        $assignment = $duty->assignment;
        if ($assignment !== null && $assignment->status !== AssignmentStatus::Cancelled) {
            $assignment->forceFill(['status' => AssignmentStatus::Completed])->save();
            $this->changes->record(
                'assignment',
                $assignment->id,
                $this->progress->syncPayload($assignment->fresh(['routes.route'])),
            );
            AuditLogger::log('assignment.completed', $assignment, [], [
                'status' => 'completed',
                'duty_session_id' => $duty->id,
            ], $guard);
        }

        AuditLogger::log('duty.ended', $duty, ['status' => 'active'], [
            'status' => 'completed',
        ], $guard);

        return $duty->load(['assignment.schedule.shift', 'assignment.routes.route', 'device']);
    }

    /**
     * @return array<string, mixed>
     */
    private function payload(DutySession $duty): array
    {
        return [
            'id' => $duty->id,
            'assignment_id' => $duty->assignment_id,
            'guard_user_id' => $duty->guard_user_id,
            'device_id' => $duty->device_id,
            'status' => $duty->status,
            'check_in_server_at' => $duty->check_in_server_at?->toIso8601ZuluString(),
            'check_out_server_at' => $duty->check_out_server_at?->toIso8601ZuluString(),
        ];
    }
}
