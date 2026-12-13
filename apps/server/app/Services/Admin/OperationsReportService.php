<?php

namespace App\Services\Admin;

use App\Models\Building;
use App\Models\Incident;
use App\Models\PatrolRoute;
use App\Models\PatrolSchedule;
use App\Models\PatrolSession;
use App\Models\ScheduleAssignment;
use App\Models\User;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Support\Carbon;
use Illuminate\Support\Collection;

class OperationsReportService
{
    public const CSV_HEADER = [
        'section', 'period', 'guard', 'route', 'schedules', 'assignments',
        'patrol_sessions', 'completed_sessions', 'completion_rate',
        'checkpoints_expected', 'checkpoints_visited', 'checkpoint_visit_rate',
        'sequence_violations', 'incidents', 'resolved_incidents', 'avg_resolution_minutes',
    ];

    /**
     * @param  array<string, mixed>  $filters
     * @return array<string, mixed>
     */
    public function build(array $filters): array
    {
        $from = Carbon::parse($filters['from'])->startOfDay();
        $to = Carbon::parse($filters['to'])->endOfDay();
        $groupBy = $filters['group_by'] ?? 'day';

        $sessions = $this->sessions($filters, $from, $to)->get();
        $incidents = $this->incidents($filters, $from, $to)->get();
        $schedules = $this->schedules($filters, $from, $to)->get(['id', 'duty_date']);
        $assignments = $this->assignments($filters, $from, $to)->get(['id', 'schedule_id', 'route_id', 'guard_user_id']);

        return [
            'range' => ['from' => $from->toDateString(), 'to' => $to->toDateString(), 'group_by' => $groupBy],
            'summary' => $this->metrics($sessions, $incidents, $schedules->count(), $assignments->count()),
            'by_period' => $this->byPeriod($sessions, $incidents, $schedules, $assignments, $groupBy),
            'by_guard' => $this->byGuard($sessions, $incidents, $assignments),
            'by_route' => $this->byRoute($sessions, $incidents, $assignments),
            'incidents_by_category' => $this->incidentBreakdown($incidents, fn (Incident $i) => $i->category?->name ?? 'Tanpa kategori', 'category'),
            'incidents_by_priority' => $this->incidentBreakdown($incidents, fn (Incident $i) => $i->priority?->code ?? 'Tanpa prioritas', 'priority'),
        ];
    }

    /**
     * @param  array<string, mixed>  $report
     */
    public function toCsv(array $report): string
    {
        $lines = [self::CSV_HEADER];
        $lines[] = $this->csvRow('summary', '', '', '', $report['summary']);

        foreach ($report['by_period'] as $row) {
            $lines[] = $this->csvRow('period', (string) $row['period'], '', '', $row);
        }
        foreach ($report['by_guard'] as $row) {
            $lines[] = $this->csvRow('guard', '', (string) ($row['name'] ?? $row['guard_user_id']), '', $row);
        }
        foreach ($report['by_route'] as $row) {
            $lines[] = $this->csvRow('route', '', '', (string) ($row['code'] ?? $row['route_id']), $row);
        }

        return implode("\n", array_map(
            fn (array $row) => implode(',', array_map(fn ($value) => $this->escape($value), $row)),
            $lines,
        ))."\n";
    }

    /**
     * @param  array<string, mixed>  $filters
     */
    private function sessions(array $filters, Carbon $from, Carbon $to): Builder
    {
        return PatrolSession::query()
            ->whereBetween('started_at_server', [$from, $to])
            ->when($filters['route_id'] ?? null, fn (Builder $query, string $id) => $query->where('route_id', $id))
            ->when($filters['guard_user_id'] ?? null, fn (Builder $query, string $id) => $query->where('guard_user_id', $id))
            ->when($filters['building_id'] ?? null, function (Builder $query, string $id): void {
                $name = Building::whereKey($id)->value('name');
                $query->whereHas('sessionCheckpoints', fn (Builder $checkpoints) => $checkpoints->where('building_name_snapshot', $name));
            })
            ->with(['sessionCheckpoints:id,patrol_session_id,status'])
            ->withCount(['events as sequence_violations_count' => fn (Builder $query) => $query->where('validation_reason', 'FIXED_ROUTE_ORDER_VIOLATION')]);
    }

    /**
     * @param  array<string, mixed>  $filters
     */
    private function incidents(array $filters, Carbon $from, Carbon $to): Builder
    {
        return Incident::query()
            ->whereBetween('received_at_server', [$from, $to])
            ->with(['patrolSession:id,route_id', 'category:id,name', 'priority:id,code'])
            ->when($filters['building_id'] ?? null, fn (Builder $query, string $id) => $query->where('building_id', $id))
            ->when($filters['route_id'] ?? null, fn (Builder $query, string $id) => $query->whereHas('patrolSession', fn (Builder $session) => $session->where('route_id', $id)))
            ->when($filters['guard_user_id'] ?? null, fn (Builder $query, string $id) => $query->where('reporter_user_id', $id));
    }

    /**
     * @param  array<string, mixed>  $filters
     */
    private function schedules(array $filters, Carbon $from, Carbon $to): Builder
    {
        // Schedules have no building, so a building filter does not apply here.
        return PatrolSchedule::query()
            ->whereBetween('duty_date', [$from->toDateString(), $to->toDateString()])
            ->when($filters['route_id'] ?? null, fn (Builder $query, string $id) => $query->whereHas('assignments', fn (Builder $assignment) => $assignment->where('route_id', $id)))
            ->when($filters['guard_user_id'] ?? null, fn (Builder $query, string $id) => $query->whereHas('assignments', fn (Builder $assignment) => $assignment->where('guard_user_id', $id)));
    }

    /**
     * @param  array<string, mixed>  $filters
     */
    private function assignments(array $filters, Carbon $from, Carbon $to): Builder
    {
        return ScheduleAssignment::query()
            ->whereHas('schedule', fn (Builder $query) => $query->whereBetween('duty_date', [$from->toDateString(), $to->toDateString()]))
            ->when($filters['route_id'] ?? null, fn (Builder $query, string $id) => $query->where('route_id', $id))
            ->when($filters['guard_user_id'] ?? null, fn (Builder $query, string $id) => $query->where('guard_user_id', $id))
            ->with('schedule:id,duty_date');
    }

    /**
     * @param  Collection<int, PatrolSession>  $sessions
     * @param  Collection<int, Incident>  $incidents
     * @return array<string, int|float>
     */
    private function metrics(Collection $sessions, Collection $incidents, int $schedules, int $assignments): array
    {
        $checkpoints = $sessions->flatMap(fn (PatrolSession $session) => $session->sessionCheckpoints);
        $patrolSessions = $sessions->count();
        $completed = $sessions->where('status', 'completed')->count();
        $expected = $checkpoints->count();
        $visited = $checkpoints->where('status', 'visited')->count();
        $resolvedDurations = $incidents
            ->filter(fn (Incident $incident) => $incident->resolved_at !== null)
            ->map(fn (Incident $incident) => $incident->received_at_server->diffInMinutes($incident->resolved_at));

        return [
            'schedules' => $schedules,
            'assignments' => $assignments,
            'patrol_sessions' => $patrolSessions,
            'completed_sessions' => $completed,
            'completion_rate' => $this->rate($completed, $patrolSessions),
            'checkpoints_expected' => $expected,
            'checkpoints_visited' => $visited,
            'checkpoints_skipped' => $checkpoints->where('status', 'skipped')->count(),
            'checkpoints_exception' => $checkpoints->where('status', 'exception')->count(),
            'checkpoint_visit_rate' => $this->rate($visited, $expected),
            'sequence_violations' => (int) $sessions->sum('sequence_violations_count'),
            'incidents' => $incidents->count(),
            'resolved_incidents' => $incidents->whereIn('status', ['resolved', 'closed'])->count(),
            'avg_resolution_minutes' => $resolvedDurations->isEmpty() ? 0 : round((float) $resolvedDurations->avg(), 1),
        ];
    }

    private function rate(int $numerator, int $denominator): float
    {
        return $denominator === 0 ? 0 : round($numerator / $denominator * 100, 1);
    }

    private function period(Carbon $date, string $groupBy): string
    {
        return match ($groupBy) {
            'week' => $date->copy()->startOfWeek()->toDateString(),
            'month' => $date->format('Y-m'),
            default => $date->toDateString(),
        };
    }

    /**
     * @param  Collection<int, PatrolSession>  $sessions
     * @param  Collection<int, Incident>  $incidents
     * @param  Collection<int, PatrolSchedule>  $schedules
     * @param  Collection<int, ScheduleAssignment>  $assignments
     * @return array<int, array<string, mixed>>
     */
    private function byPeriod(Collection $sessions, Collection $incidents, Collection $schedules, Collection $assignments, string $groupBy): array
    {
        $keys = collect()
            ->merge($sessions->pluck('started_at_server')->filter()->map(fn ($date) => $this->period(Carbon::parse($date), $groupBy)))
            ->merge($incidents->pluck('received_at_server')->filter()->map(fn ($date) => $this->period(Carbon::parse($date), $groupBy)))
            ->merge($schedules->pluck('duty_date')->filter()->map(fn ($date) => $this->period(Carbon::parse($date), $groupBy)))
            ->merge($assignments->pluck('schedule.duty_date')->filter()->map(fn ($date) => $this->period(Carbon::parse($date), $groupBy)))
            ->unique()->sort()->values();

        return $keys->map(function (string $key) use ($sessions, $incidents, $schedules, $assignments, $groupBy): array {
            $row = $this->metrics(
                $sessions->filter(fn (PatrolSession $session) => $session->started_at_server !== null && $this->period($session->started_at_server, $groupBy) === $key)->values(),
                $incidents->filter(fn (Incident $incident) => $this->period($incident->received_at_server, $groupBy) === $key)->values(),
                $schedules->filter(fn (PatrolSchedule $schedule) => $schedule->duty_date !== null && $this->period(Carbon::parse($schedule->duty_date), $groupBy) === $key)->count(),
                $assignments->filter(fn (ScheduleAssignment $assignment) => $assignment->schedule?->duty_date !== null && $this->period(Carbon::parse($assignment->schedule->duty_date), $groupBy) === $key)->count(),
            );

            return ['period' => $key] + $row;
        })->all();
    }

    /**
     * @param  Collection<int, PatrolSession>  $sessions
     * @param  Collection<int, Incident>  $incidents
     * @param  Collection<int, ScheduleAssignment>  $assignments
     * @return array<int, array<string, mixed>>
     */
    private function byGuard(Collection $sessions, Collection $incidents, Collection $assignments): array
    {
        $ids = $sessions->pluck('guard_user_id')
            ->merge($incidents->pluck('reporter_user_id'))
            ->merge($assignments->pluck('guard_user_id'))
            ->filter()->unique()->values();
        $names = User::whereIn('id', $ids)->pluck('name', 'id');

        return $ids->map(function (string $id) use ($sessions, $incidents, $assignments, $names): array {
            $row = $this->metrics(
                $sessions->where('guard_user_id', $id)->values(),
                $incidents->where('reporter_user_id', $id)->values(),
                0,
                $assignments->where('guard_user_id', $id)->count(),
            );

            return ['guard_user_id' => $id, 'name' => $names[$id] ?? null] + $row;
        })->all();
    }

    /**
     * @param  Collection<int, PatrolSession>  $sessions
     * @param  Collection<int, Incident>  $incidents
     * @param  Collection<int, ScheduleAssignment>  $assignments
     * @return array<int, array<string, mixed>>
     */
    private function byRoute(Collection $sessions, Collection $incidents, Collection $assignments): array
    {
        $ids = $sessions->pluck('route_id')
            ->merge($assignments->pluck('route_id'))
            ->merge($incidents->map(fn (Incident $incident) => $incident->patrolSession?->route_id))
            ->filter()->unique()->values();
        $routes = PatrolRoute::whereIn('id', $ids)->get(['id', 'code', 'name'])->keyBy('id');

        return $ids->map(function (string $id) use ($sessions, $incidents, $assignments, $routes): array {
            $routeAssignments = $assignments->where('route_id', $id);
            $row = $this->metrics(
                $sessions->where('route_id', $id)->values(),
                $incidents->filter(fn (Incident $incident) => $incident->patrolSession?->route_id === $id)->values(),
                $routeAssignments->pluck('schedule_id')->unique()->count(),
                $routeAssignments->count(),
            );

            return [
                'route_id' => $id,
                'code' => $routes[$id]->code ?? null,
                'name' => $routes[$id]->name ?? null,
            ] + $row;
        })->all();
    }

    /**
     * @param  Collection<int, Incident>  $incidents
     * @return array<int, array<string, mixed>>
     */
    private function incidentBreakdown(Collection $incidents, callable $key, string $label): array
    {
        return $incidents->groupBy($key)
            ->map(fn (Collection $group, string $value) => [$label => $value, 'count' => $group->count()])
            ->values()->all();
    }

    /**
     * @param  array<string, mixed>  $metrics
     * @return array<int, mixed>
     */
    private function csvRow(string $section, string $period, string $guard, string $route, array $metrics): array
    {
        return [
            $section, $period, $guard, $route,
            $metrics['schedules'], $metrics['assignments'], $metrics['patrol_sessions'],
            $metrics['completed_sessions'], $metrics['completion_rate'],
            $metrics['checkpoints_expected'], $metrics['checkpoints_visited'],
            $metrics['checkpoint_visit_rate'], $metrics['sequence_violations'],
            $metrics['incidents'], $metrics['resolved_incidents'], $metrics['avg_resolution_minutes'],
        ];
    }

    private function escape(mixed $value): string
    {
        $string = (string) $value;

        return preg_match('/[",\n\r]/', $string) !== 0
            ? '"'.str_replace('"', '""', $string).'"'
            : $string;
    }
}
