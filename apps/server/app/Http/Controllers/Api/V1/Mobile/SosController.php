<?php

namespace App\Http\Controllers\Api\V1\Mobile;

use App\Http\Controllers\Controller;
use App\Services\Mobile\IncidentService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/**
 * SOS from the guard app: broadcasts the buzzer to every online guard through
 * the urgent incident pipeline and records it as an urgent incident.
 */
class SosController extends Controller
{
    public function __construct(private readonly IncidentService $incidents) {}

    public function store(Request $request): JsonResponse
    {
        $data = $request->validate([
            'note' => ['nullable', 'string', 'max:500'],
            'duty_session_id' => ['nullable', 'uuid', 'exists:duty_sessions,id'],
            'latitude' => ['nullable', 'numeric', 'between:-90,90'],
            'longitude' => ['nullable', 'numeric', 'between:-180,180'],
            'gps_accuracy_m' => ['nullable', 'numeric', 'min:0'],
            'occurred_at_device' => ['nullable', 'date'],
        ]);

        return response()->json(
            ['data' => $this->incidents->sos($request->user(), $data)],
            201,
        );
    }
}
