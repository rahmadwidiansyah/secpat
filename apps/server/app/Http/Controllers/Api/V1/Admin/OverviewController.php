<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Models\Device;
use App\Models\DutySession;
use App\Models\FaceVerification;
use App\Models\Incident;
use App\Models\PatrolSession;
use Illuminate\Http\JsonResponse;

class OverviewController extends Controller
{
    public function index(): JsonResponse
    {
        $now = now();
        $today = $now->copy()->startOfDay();

        $onDuty = DutySession::query()
            ->with(['guardUser:id,name,username', 'assignment:id,route_id'])
            ->where('status', 'active')
            ->orderByDesc('check_in_server_at')
            ->limit(20)
            ->get()
            ->map(fn (DutySession $duty) => [
                'id' => $duty->id,
                'guard_user_id' => $duty->guard_user_id,
                'guard_name' => $duty->guardUser?->name,
                'status' => $duty->status,
                'check_in_server_at' => $duty->check_in_server_at,
                'assignment_id' => $duty->assignment_id,
                'route_id' => $duty->assignment?->route_id,
            ]);

        $todaySessions = PatrolSession::query()
            ->with(['guardUser:id,name', 'route:id,name'])
            ->where('started_at_server', '>=', $today)
            ->orderByDesc('started_at_server')
            ->get();

        $urgentQuery = Incident::query()
            ->with(['priority:id,code'])
            ->whereIn('status', ['submitted', 'verified', 'in_progress'])
            ->whereHas('priority', fn ($query) => $query->where('broadcast_to_on_duty', true))
            ->withCount([
                'recipients',
                'recipients as recipients_acknowledged_count' => fn ($query) => $query->whereNotNull('acknowledged_at'),
            ]);

        $urgentIncidents = (clone $urgentQuery)->orderByDesc('received_at_server')->limit(10)->get();

        $reviewQueueCount = FaceVerification::where('review_status', 'pending')->count();
        $patrolReviewRequired = FaceVerification::where('review_status', 'pending')
            ->whereHas('patrolSession', fn ($query) => $query->where('started_at_server', '>=', $today))
            ->count();

        return response()->json([
            'data' => [
                'generated_at' => $now->toIso8601ZuluString(),
                'on_duty' => $onDuty,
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
                    ])->values(),
                ],
                'urgent' => [
                    'active_count' => (clone $urgentQuery)->count(),
                    'unacknowledged_count' => (clone $urgentQuery)
                        ->whereHas('recipients', fn ($query) => $query->whereNull('acknowledged_at'))
                        ->count(),
                    'incidents' => $urgentIncidents->map(fn (Incident $incident) => [
                        'id' => $incident->id,
                        'report_number' => $incident->report_number,
                        'title' => $incident->title,
                        'priority' => $incident->priority?->code,
                        'received_at_server' => $incident->received_at_server,
                        'recipients_total' => $incident->recipients_count,
                        'recipients_acknowledged' => $incident->recipients_acknowledged_count,
                    ])->values(),
                ],
                'review_queue_count' => $reviewQueueCount,
                'device_alerts' => [
                    'pending' => Device::where('status', 'pending')->count(),
                    'revoked' => Device::where('status', 'revoked')->count(),
                    'stale' => Device::where('status', 'active')->where('last_seen_at', '<', $now->copy()->subDay())->count(),
                ],
            ],
        ]);
    }
}
