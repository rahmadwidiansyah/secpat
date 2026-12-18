<?php

namespace App\Http\Controllers\Api\V1\Mobile;

use App\Enums\UserRole;
use App\Http\Controllers\Controller;
use App\Models\PatrolSession;
use App\Models\ScheduleAssignment;
use App\Services\Admin\AssignmentProgressService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class ScheduleController extends Controller
{
    public function __construct(private readonly AssignmentProgressService $progress) {}

    public function index(Request $request): JsonResponse
    {
        abort_unless($request->user()->role === UserRole::Guard, 403, 'GUARD_ONLY');

        $data = $request->validate([
            'from' => ['nullable', 'date'],
            'to' => ['nullable', 'date'],
        ]);

        $assignments = ScheduleAssignment::query()
            ->with([
                'schedule.shift',
                'routes.route:id,code,name,sequence_mode,version',
            ])
            ->where('guard_user_id', $request->user()->id)
            ->where('status', '!=', 'cancelled')
            ->when($data['from'] ?? null, fn ($query, $from) => $query->where('window_end_at', '>=', $from))
            ->when($data['to'] ?? null, fn ($query, $to) => $query->where('window_start_at', '<=', $to))
            ->orderBy('window_start_at')
            ->get();

        $completed = PatrolSession::query()
            ->where('guard_user_id', $request->user()->id)
            ->where('status', 'completed')
            ->whereIn('assignment_id', $assignments->pluck('id'))
            ->selectRaw('assignment_id, route_id, COUNT(*) as total')
            ->groupBy('assignment_id', 'route_id')
            ->get()
            ->keyBy(fn ($row) => $row->assignment_id.'|'.$row->route_id);

        $result = $assignments->map(function (ScheduleAssignment $assignment) use ($completed) {
            $data = $assignment->toArray();
            unset($data['routes']);
            $data['routes'] = $assignment->routes->map(function ($route) use ($assignment, $completed) {
                $key = $assignment->id.'|'.$route->route_id;

                return [
                    'id' => $route->id,
                    'assignment_id' => $route->assignment_id,
                    'route_id' => $route->route_id,
                    'route_code' => $route->route?->code,
                    'route_name' => $route->route?->name,
                    'expected_patrol_count' => (int) $route->expected_patrol_count,
                    'sort_order' => (int) $route->sort_order,
                    'sequence_mode' => $route->route?->sequence_mode?->value,
                    'route_version' => $route->route?->version,
                    'completed_runs' => (int) ($completed[$key]->total ?? 0),
                ];
            })->values()->all();

            return $data;
        })->values();

        return response()->json(['data' => $result]);
    }
}
