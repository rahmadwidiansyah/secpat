<?php

namespace App\Services\Admin;

use App\Enums\AssignmentStatus;
use App\Models\AssignmentRoute;
use App\Models\PatrolSchedule;
use App\Models\PatrolSession;
use App\Models\ScheduleAssignment;
use Carbon\CarbonInterface;

/**
 * Derives assignment execution status and per-route progress from actual duty
 * and patrol sessions. Nothing here is persisted: the supervisor cannot set
 * execution state manually.
 */
class AssignmentProgressService
{
    public const LABELS = [
        'cancelled' => 'Dibatalkan',
        'not_started' => 'Belum mulai',
        'missed' => 'Terlewat',
        'on_duty' => 'Sedang bertugas',
        'patrolling' => 'Sedang patroli',
        'completed' => 'Selesai',
        'incomplete' => 'Tidak lengkap',
        'not_patrolled' => 'Tidak dikerjakan',
    ];

    /**
     * @return array<string, mixed>
     */
    public function decorateSchedule(PatrolSchedule $schedule, ?CarbonInterface $now = null): array
    {
        $now ??= now();
        $schedule->loadMissing([
            'assignments.guardUser',
            'assignments.routes.route',
            'assignments.dutySession',
            'assignments.patrolSessions',
        ]);

        $data = $schedule->toArray();
        unset($data['assignments']);

        $assignments = $schedule->assignments->map(
            fn (ScheduleAssignment $assignment) => $this->decorateAssignment($assignment, $schedule, $now),
        )->values()->all();

        $data['assignments'] = $assignments;
        $data['assignment_summary'] = $this->summary($assignments);

        return $data;
    }

    /**
     * @return array<string, int|array<string, int>>
     */
    public function summary(array $assignments): array
    {
        $counts = [
            'total' => count($assignments),
            'completed' => 0,
            'in_progress' => 0,
            'not_started' => 0,
            'incomplete' => 0,
            'cancelled' => 0,
            'by_execution_status' => [
                'not_started' => 0,
                'on_duty' => 0,
                'patrolling' => 0,
                'completed' => 0,
                'incomplete' => 0,
                'not_patrolled' => 0,
                'missed' => 0,
                'cancelled' => 0,
            ],
        ];

        foreach ($assignments as $assignment) {
            $status = $assignment['execution_status'] ?? 'not_started';
            if (array_key_exists($status, $counts['by_execution_status'])) {
                $counts['by_execution_status'][$status]++;
            } else {
                $counts['by_execution_status']['not_started']++;
            }

            match ($status) {
                'completed' => $counts['completed']++,
                'on_duty', 'patrolling' => $counts['in_progress']++,
                'not_started', 'missed' => $counts['not_started']++,
                'incomplete', 'not_patrolled' => $counts['incomplete']++,
                'cancelled' => $counts['cancelled']++,
                default => $counts['not_started']++,
            };
        }

        return $counts;
    }

    /**
     * @return array<string, mixed>
     */
    public function decorateAssignment(
        ScheduleAssignment $assignment,
        ?PatrolSchedule $schedule = null,
        ?CarbonInterface $now = null,
    ): array {
        $now ??= now();
        $schedule ??= $assignment->schedule;

        $assignment->loadMissing([
            'guardUser',
            'routes.route',
            'dutySession',
            'patrolSessions',
        ]);

        $duty = $assignment->dutySession;
        $sessions = $assignment->patrolSessions;

        $routes = $assignment->routes->map(function (AssignmentRoute $route) use ($sessions) {
            $routeSessions = $sessions
                ->where('route_id', $route->route_id)
                ->sortBy('run_number')
                ->values();

            $completedRuns = $routeSessions->where('status', 'completed')->count();
            $inProgress = $routeSessions->where('status', 'in_progress')->isNotEmpty();

            return [
                'id' => $route->id,
                'route_id' => $route->route_id,
                'route_code' => $route->route?->code,
                'route_name' => $route->route?->name,
                'target' => (int) $route->expected_patrol_count,
                'expected_patrol_count' => (int) $route->expected_patrol_count,
                'sort_order' => (int) $route->sort_order,
                'completed_runs' => $completedRuns,
                'in_progress' => $inProgress,
                'patrol_sessions' => $routeSessions->map(fn (PatrolSession $session) => [
                    'id' => $session->id,
                    'run_number' => (int) $session->run_number,
                    'status' => $session->status,
                    'started_at_server' => $session->started_at_server?->toIso8601ZuluString(),
                    'completed_at_server' => $session->completed_at_server?->toIso8601ZuluString(),
                    'force_complete_reason' => $session->completion_summary['force_completed']['reason'] ?? null,
                ])->values()->all(),
            ];
        })->values()->all();

        $totalTarget = array_sum(array_column($routes, 'target'));
        $totalCompleted = array_sum(array_column($routes, 'completed_runs'));
        $targetMet = $routes !== [] && collect($routes)->every(
            fn (array $route) => $route['completed_runs'] >= $route['target'],
        );

        $executionStatus = $this->executionStatus($assignment, $schedule, $duty, $sessions, $targetMet, $now);
        $outsideWindow = $this->outsideWindow($assignment, $schedule, $duty, $sessions);

        $data = $assignment->toArray();
        unset($data['routes'], $data['duty_session'], $data['patrol_sessions'], $data['guard_user']);
        $data['status'] = $assignment->status instanceof AssignmentStatus
            ? $assignment->status->value
            : (string) $assignment->status;
        $data['guard_user'] = $assignment->guardUser;
        $data['execution_status'] = $executionStatus;
        $data['execution_label'] = self::LABELS[$executionStatus];
        $data['outside_window'] = $outsideWindow;
        $data['target_met'] = $targetMet;
        $data['total_target'] = $totalTarget;
        $data['total_completed'] = $totalCompleted;
        $data['started_at'] = $duty?->check_in_server_at?->toIso8601ZuluString();
        $data['completed_at'] = $duty?->check_out_server_at?->toIso8601ZuluString();
        $data['duty_session'] = $duty === null ? null : [
            'id' => $duty->id,
            'status' => $duty->status,
            'check_in_server_at' => $duty->check_in_server_at?->toIso8601ZuluString(),
            'check_out_server_at' => $duty->check_out_server_at?->toIso8601ZuluString(),
        ];
        $data['routes'] = $routes;

        return $data;
    }

    private function outsideWindow(
        ScheduleAssignment $assignment,
        ?PatrolSchedule $schedule,
        mixed $duty,
        mixed $sessions,
    ): bool {
        $start = $assignment->window_start_at ?? $schedule?->starts_at;
        $end = $assignment->window_end_at ?? $schedule?->ends_at;
        if ($start === null || $end === null) {
            return false;
        }

        $early = (int) ($schedule?->early_start_minutes ?? 0);
        $grace = (int) ($schedule?->late_grace_minutes ?? 0);
        $windowStart = $start->copy()->subMinutes($early);
        $windowEnd = $end->copy()->addMinutes($grace);

        $activityStart = $duty?->check_in_server_at ?? $sessions->min('started_at_server');
        $activityEnd = $duty?->check_out_server_at ?? $sessions->max('completed_at_server') ?? $sessions->max('started_at_server');

        if ($activityStart === null && $activityEnd === null) {
            return false;
        }

        if ($activityStart !== null && $activityStart->lt($windowStart)) {
            return true;
        }

        if ($activityStart !== null && $activityStart->gt($windowEnd)) {
            return true;
        }

        if ($activityEnd !== null && $activityEnd->gt($windowEnd)) {
            return true;
        }

        return false;
    }

    private function executionStatus(
        ScheduleAssignment $assignment,
        ?PatrolSchedule $schedule,
        mixed $duty,
        mixed $sessions,
        bool $targetMet,
        CarbonInterface $now,
    ): string {
        if ($assignment->status === AssignmentStatus::Cancelled) {
            return 'cancelled';
        }

        if ($duty === null) {
            $grace = (int) ($schedule?->late_grace_minutes ?? 0);
            $deadline = $assignment->window_end_at?->copy()->addMinutes($grace);

            return $deadline !== null && $now->greaterThan($deadline) ? 'missed' : 'not_started';
        }

        if ($duty->status === 'active') {
            $grace = (int) ($schedule?->late_grace_minutes ?? 0);
            $deadline = $assignment->window_end_at?->copy()->addMinutes($grace);

            // The shift is over but the duty is still open: surface rounds that
            // were never done instead of a permanent "on duty" state.
            if ($deadline !== null && $now->greaterThan($deadline) && ! $targetMet) {
                if ($sessions->where('status', 'in_progress')->isNotEmpty()) {
                    return 'patrolling';
                }

                $hasProgress = $sessions
                    ->whereIn('status', ['completed'])
                    ->isNotEmpty();

                return $hasProgress ? 'incomplete' : 'not_patrolled';
            }

            return $sessions->where('status', 'in_progress')->isNotEmpty() ? 'patrolling' : 'on_duty';
        }

        return $targetMet ? 'completed' : 'incomplete';
    }

    /**
     * Route rows in the shape the mobile app expects (static config plus,
     * when sessions are given, the completed run count).
     *
     * @param  array<string, int>  $completedByRoute
     * @return array<int, array<string, mixed>>
     */
    public function mobileRoutes(ScheduleAssignment $assignment, array $completedByRoute = []): array
    {
        $assignment->loadMissing('routes.route');

        return $assignment->routes->map(fn (AssignmentRoute $route) => [
            'id' => $route->id,
            'assignment_id' => $route->assignment_id,
            'route_id' => $route->route_id,
            'route_code' => $route->route?->code,
            'route_name' => $route->route?->name,
            'expected_patrol_count' => (int) $route->expected_patrol_count,
            'sort_order' => (int) $route->sort_order,
            'sequence_mode' => $route->route?->sequence_mode?->value,
            'route_version' => $route->route?->version,
            'completed_runs' => (int) ($completedByRoute[$route->route_id] ?? 0),
        ])->values()->all();
    }

    /**
     * @return array<string, mixed>
     */
    public function syncPayload(ScheduleAssignment $assignment): array
    {
        $assignment->loadMissing(['routes.route', 'guardUser']);

        return [
            'id' => $assignment->id,
            'schedule_id' => $assignment->schedule_id,
            'guard_user_id' => $assignment->guard_user_id,
            'window_start_at' => $assignment->window_start_at?->toIso8601ZuluString(),
            'window_end_at' => $assignment->window_end_at?->toIso8601ZuluString(),
            'status' => $assignment->status instanceof AssignmentStatus
                ? $assignment->status->value
                : (string) $assignment->status,
            'routes' => $this->mobileRoutes($assignment),
            'updated_at' => $assignment->updated_at?->toIso8601ZuluString(),
        ];
    }
}
