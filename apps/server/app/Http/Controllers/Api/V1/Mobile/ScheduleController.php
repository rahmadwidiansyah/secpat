<?php

namespace App\Http\Controllers\Api\V1\Mobile;

use App\Enums\UserRole;
use App\Http\Controllers\Controller;
use App\Models\ScheduleAssignment;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class ScheduleController extends Controller
{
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
                'route.checkpoints.checkpoint',
            ])
            ->where('guard_user_id', $request->user()->id)
            ->where('status', '!=', 'cancelled')
            ->when($data['from'] ?? null, fn ($query, $from) => $query->where('window_end_at', '>=', $from))
            ->when($data['to'] ?? null, fn ($query, $to) => $query->where('window_start_at', '<=', $to))
            ->orderBy('window_start_at')
            ->get();

        return response()->json(['data' => $assignments]);
    }
}
