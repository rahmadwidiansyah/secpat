<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Models\Device;
use App\Models\DutySession;
use App\Models\FaceVerification;
use App\Models\GuardPresence;
use App\Models\Incident;
use App\Models\PatrolSession;
use App\Models\ScheduleAssignment;
use App\Services\Admin\AssignmentProgressService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Carbon;

class OverviewController extends Controller
{
    public function __construct(private readonly AssignmentProgressService $progress) {}

    public function index(Request $request): JsonResponse
    {
        $data = $request->validate(['date' => ['nullable', 'date']]);
        $now = now();
        $today = ! empty($data['date'])
            ? Carbon::parse($data['date'])->startOfDay()
            : $now->copy()->startOfDay();

        $onlineSince = $now->copy()->subMinutes(GuardPresence::ONLINE_WINDOW_MINUTES);

        $onlineQuery = GuardPresence::query()
            ->with(['user:id,name,username', 'device:id,device_name'])
            ->where('status', 'online')
            ->where('last_seen_at', '>=', $onlineSince);

        $onlineCount = (clone $onlineQuery)->count();

        $onDuty = $onlineQuery
            ->orderByDesc('last_seen_at')
            ->limit(20)
            ->get()
            ->map(fn (GuardPresence $presence) => [
                'id' => $presence->id,
                'guard_user_id' => $presence->user_id,
                'guard_name' => $presence->user?->name,
                'username' => $presence->user?->username,
                'device_name' => $presence->device?->device_name,
                'online' => true,
                'last_seen_at' => $presence->last_seen_at?->toIso8601ZuluString(),
            ]);

        $todaySessions = PatrolSession::query()
            ->with(['guardUser:id,name', 'route:id,name'])
            ->withCount([
                'sessionCheckpoints as total_checkpoints',
                'sessionCheckpoints as visited_checkpoints' => fn ($query) => $query->whereIn('status', ['visited', 'skipped', 'exception']),
            ])
            ->withMax('events', 'occurred_at_device')
            ->withMax('events', 'received_at_server')
            ->where(function ($query) use ($today) {
                $query->where('started_at_server', '>=', $today)
                    ->orWhere('status', 'in_progress');
            })
            ->orderByRaw("case when status = 'in_progress' then 0 else 1 end")
            ->orderByDesc('started_at_server')
            ->get();

        $urgentQuery = Incident::query()
            ->with(['priority:id,code', 'reporter:id,name'])
            ->whereIn('status', ['submitted', 'verified', 'in_progress'])
            ->whereHas('priority', fn ($query) => $query->where('broadcast_to_on_duty', true))
            ->withCount([
                'recipients',
                'recipients as recipients_acknowledged_count' => fn ($query) => $query->whereNotNull('acknowledged_at'),
            ]);

        $unacknowledgedUrgentQuery = (clone $urgentQuery)
            ->where(function ($query) {
                $query->whereDoesntHave('recipients')
                    ->orWhereHas('recipients', fn ($recipient) => $recipient->whereNull('acknowledged_at'));
            });

        $allActiveUrgent = (clone $urgentQuery)->get();
        $activeGroupCounts = [];
        foreach ($allActiveUrgent as $activeIncident) {
            $isSos = str_contains(mb_strtolower((string) $activeIncident->title), 'sos');
            $groupKey = $isSos
                ? 'sos:'.($activeIncident->reporter_user_id ?? $activeIncident->reporter?->name ?? 'unknown')
                : 'incident:'.$activeIncident->id;
            $activeGroupCounts[$groupKey] = ($activeGroupCounts[$groupKey] ?? 0) + 1;
        }

        $urgentIncidents = (clone $unacknowledgedUrgentQuery)
            ->orderByDesc('received_at_server')
            ->limit(10)
            ->get();

        $reviewQueueCount = FaceVerification::where('review_status', 'pending')->count();
        $patrolReviewRequired = FaceVerification::where('review_status', 'pending')
            ->whereHas('patrolSession', fn ($query) => $query->where('started_at_server', '>=', $today))
            ->count();

        $todayAssignments = ScheduleAssignment::query()
            ->whereHas('schedule', fn ($query) => $query->whereDate('duty_date', $today->toDateString()))
            ->with(['schedule.shift', 'guardUser', 'routes.route', 'dutySession', 'patrolSessions'])
            ->get()
            ->map(fn (ScheduleAssignment $assignment) => $this->progress->decorateAssignment($assignment))
            ->values()
            ->all();

        return response()->json([
            'data' => [
                'generated_at' => $now->toIso8601ZuluString(),
                'on_duty' => $onDuty,
                'online_count' => $onlineCount,
                'duty_active_count' => DutySession::query()->where('status', 'active')->count(),
                'assignment_summary' => $this->progress->summary($todayAssignments),
                'patrol_today' => [
                    'total' => $todaySessions->count(),
                    'in_progress' => $todaySessions->where('status', 'in_progress')->count(),
                    'completed' => $todaySessions->where('status', 'completed')->count(),
                    'incomplete' => $todaySessions->where('status', 'incomplete')->count(),
                    'review_required' => $patrolReviewRequired,
                    'sessions' => $todaySessions->take(10)->map(fn (PatrolSession $session) => [
                        'id' => $session->id,
                        'guard_name' => $session->guardUser?->name,
                        'route_name' => $session->route?->name,
                        'status' => $session->status,
                        'started_at_server' => $session->started_at_server,
                        'completed_at_server' => $session->completed_at_server,
                        'total_checkpoints' => (int) ($session->total_checkpoints ?? 0),
                        'visited_checkpoints' => (int) ($session->visited_checkpoints ?? 0),
                        'last_activity_at' => $session->events_max_occurred_at_device ?? $session->events_max_received_at_server ?? $session->started_at_server,
                    ])->values(),
                ],
                'urgent' => [
                    'active_count' => (clone $urgentQuery)->count(),
                    'unacknowledged_count' => (clone $unacknowledgedUrgentQuery)->count(),
                    'incidents' => $urgentIncidents->map(function (Incident $incident) use ($activeGroupCounts) {
                        $isSos = str_contains(mb_strtolower((string) $incident->title), 'sos');
                        $groupKey = $isSos
                            ? 'sos:'.($incident->reporter_user_id ?? $incident->reporter?->name ?? 'unknown')
                            : 'incident:'.$incident->id;

                        return [
                            'id' => $incident->id,
                            'report_number' => $incident->report_number,
                            'title' => $incident->title,
                            'priority' => $incident->priority?->code,
                            'received_at_server' => $incident->received_at_server,
                            'reporter_name' => $incident->reporter?->name,
                            'reporter_user_id' => $incident->reporter_user_id,
                            'recipients_total' => $incident->recipients_count,
                            'recipients_acknowledged' => $incident->recipients_acknowledged_count,
                            'group_active_count' => $activeGroupCounts[$groupKey] ?? 1,
                        ];
                    })->values(),
                ],
                'review_queue_count' => $reviewQueueCount,
                'device_alerts' => [
                    'pending' => Device::where('status', 'pending')->count(),
                    'revoked' => Device::where('status', 'revoked')->count(),
                    'stale' => Device::where('status', 'active')->where('last_seen_at', '<', $now->copy()->subDay())->count(),
                ],
                'patrol_alert_minutes' => \App\Models\AppSetting::patrolAlertMinutes(),
            ],
        ]);
    }
}
