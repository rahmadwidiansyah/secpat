<?php

namespace App\Http\Controllers\Api\V1\Mobile;

use App\Http\Controllers\Controller;
use App\Models\Incident;
use App\Services\Mobile\IncidentService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class IncidentController extends Controller
{
    public function __construct(private readonly IncidentService $incidents) {}

    public function store(Request $request): JsonResponse
    {
        $data = $request->validate([
            'title' => ['required', 'string', 'max:180'],
            'description' => ['required', 'string', 'max:5000'],
            'category' => ['nullable', 'string', 'max:50'],
            'category_id' => ['nullable', 'uuid'],
            'priority' => ['nullable', 'string', 'max:30'],
            'priority_id' => ['nullable', 'uuid'],
            'duty_session_id' => ['nullable', 'uuid'],
            'patrol_session_id' => ['nullable', 'uuid'],
            'building_id' => ['nullable', 'uuid'],
            'zone_id' => ['nullable', 'uuid'],
            'checkpoint_id' => ['nullable', 'uuid'],
            'room_id' => ['nullable', 'uuid'],
            'occurred_at_device' => ['nullable', 'date'],
            'reported_at_device' => ['nullable', 'date'],
            'latitude' => ['nullable', 'numeric', 'between:-90,90'],
            'longitude' => ['nullable', 'numeric', 'between:-180,180'],
            'gps_accuracy_m' => ['nullable', 'numeric', 'min:0'],
            'media_ids' => ['nullable', 'array'],
            'media_ids.*' => ['uuid'],
        ]);

        $incident = $this->incidents->create($request->user(), $data);

        return response()->json(['data' => $incident], 201);
    }

    public function index(Request $request): JsonResponse
    {
        $data = $request->validate([
            'from' => ['nullable', 'date'],
            'to' => ['nullable', 'date', 'after_or_equal:from'],
            'status' => ['nullable', 'string', 'max:30'],
            'priority_id' => ['nullable', 'uuid'],
            'q' => ['nullable', 'string', 'max:100'],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:200'],
        ]);

        return response()->json([
            'data' => $this->incidents->list($request->user(), $data),
        ]);
    }

    public function urgent(Request $request): JsonResponse
    {
        return response()->json(['data' => $this->incidents->urgent($request->user())]);
    }

    public function show(Request $request, Incident $incident): JsonResponse
    {
        return response()->json(['data' => $this->incidents->show($request->user(), $incident)]);
    }

    public function acknowledge(Request $request, Incident $incident): JsonResponse
    {
        $data = $request->validate(['note' => ['nullable', 'string', 'max:1000']]);

        $recipient = $this->incidents->acknowledge($request->user(), $incident, $data['note'] ?? null);

        return response()->json(['data' => $recipient]);
    }
}
