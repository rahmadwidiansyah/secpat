<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Models\Incident;
use App\Models\IncidentAssignment;
use App\Services\Mobile\IncidentService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class IncidentAdminController extends Controller
{
    public function __construct(private readonly IncidentService $incidents) {}

    public function index(Request $request): JsonResponse
    {
        $query = Incident::query()->with(['category', 'priority', 'reporter:id,name'])->orderByDesc('received_at_server');

        if ($request->filled('status')) {
            $query->where('status', $request->query('status'));
        }

        return response()->json(['data' => $query->limit(500)->get()]);
    }

    public function changePriority(Request $request, Incident $incident): JsonResponse
    {
        $data = $request->validate([
            'priority' => ['nullable', 'string', 'max:30'],
            'priority_id' => ['nullable', 'uuid'],
            'reason' => ['required', 'string', 'max:1000'],
        ]);

        return response()->json(['data' => $this->incidents->changePriority($request->user(), $incident, $data)]);
    }

    public function changeStatus(Request $request, Incident $incident): JsonResponse
    {
        $data = $request->validate([
            'status' => ['required', 'string', 'in:'.implode(',', IncidentService::STATUSES)],
            'note' => ['nullable', 'string', 'max:1000'],
        ]);

        return response()->json(['data' => $this->incidents->changeStatus($request->user(), $incident, $data)]);
    }

    public function assign(Request $request, Incident $incident): JsonResponse
    {
        $data = $request->validate(['assigned_to_user_id' => ['required', 'uuid', 'exists:users,id']]);

        return response()->json(['data' => $this->incidents->assign($request->user(), $incident, $data)], 201);
    }

    public function assignments(Incident $incident): JsonResponse
    {
        return response()->json(['data' => $this->incidents->listAssignments($incident)]);
    }

    public function updateAssignment(Request $request, Incident $incident, IncidentAssignment $assignment): JsonResponse
    {
        $data = $request->validate([
            'status' => ['required', 'string', 'in:accepted,in_progress,completed,cancelled'],
            'note' => ['nullable', 'string', 'max:1000'],
        ]);

        return response()->json([
            'data' => $this->incidents->updateAssignment($request->user(), $incident, $assignment, $data),
        ]);
    }

    public function addAction(Request $request, Incident $incident): JsonResponse
    {
        $data = $request->validate([
            'action_type' => ['required', 'string', 'max:40'],
            'note' => ['nullable', 'string', 'max:2000'],
            'metadata' => ['nullable', 'array'],
            'media_ids' => ['nullable', 'array'],
            'media_ids.*' => ['uuid'],
        ]);

        return response()->json(['data' => $this->incidents->addAction($request->user(), $incident, $data)], 201);
    }
}
