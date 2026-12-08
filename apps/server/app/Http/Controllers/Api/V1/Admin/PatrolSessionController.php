<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Models\PatrolSession;
use Illuminate\Http\JsonResponse;

class PatrolSessionController extends Controller
{
    public function index(): JsonResponse
    {
        $rows = PatrolSession::query()
            ->orderByDesc('started_at_server')
            ->limit(500)
            ->get(['id', 'duty_session_id', 'guard_user_id', 'assignment_id', 'route_id', 'route_version_snapshot', 'run_number', 'sequence_mode_snapshot', 'status', 'started_at_server', 'completed_at_server', 'started_at_device', 'completed_at_device']);

        return response()->json(['data' => $rows]);
    }
}
