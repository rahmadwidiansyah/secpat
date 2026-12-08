<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Models\DutySession;
use Illuminate\Http\JsonResponse;

class DutySessionController extends Controller
{
    public function index(): JsonResponse
    {
        $rows = DutySession::query()
            ->orderByDesc('check_in_server_at')
            ->limit(500)
            ->get(['id', 'assignment_id', 'guard_user_id', 'device_id', 'status', 'check_in_server_at', 'check_out_server_at', 'check_in_device_at', 'check_out_device_at']);

        return response()->json(['data' => $rows]);
    }
}
