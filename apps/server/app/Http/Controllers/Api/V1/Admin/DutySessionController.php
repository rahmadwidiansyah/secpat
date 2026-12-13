<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Models\DutySession;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class DutySessionController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $data = $request->validate([
            'status' => ['nullable', 'string', 'max:30'],
        ]);

        $rows = DutySession::query()
            ->with([
                'guardUser:id,name,username',
                'device:id,device_name,platform',
                'assignment:id,schedule_id,route_id',
                'assignment.route:id,code,name',
            ])
            ->when($data['status'] ?? null, fn ($query, $status) => $query->where('status', $status))
            ->orderByDesc('check_in_server_at')
            ->limit(500)
            ->get(['id', 'assignment_id', 'guard_user_id', 'device_id', 'status', 'check_in_server_at', 'check_out_server_at', 'check_in_device_at', 'check_out_device_at']);

        return response()->json(['data' => $rows]);
    }
}
