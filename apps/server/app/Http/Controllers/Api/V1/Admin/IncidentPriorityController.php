<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Models\IncidentPriority;
use Illuminate\Http\JsonResponse;

class IncidentPriorityController extends Controller
{
    public function index(): JsonResponse
    {
        $rows = IncidentPriority::query()
            ->where('is_active', true)
            ->orderBy('severity_order')
            ->get(['id', 'code', 'name', 'severity_order', 'broadcast_to_on_duty', 'requires_acknowledgement']);

        return response()->json(['data' => $rows]);
    }
}
