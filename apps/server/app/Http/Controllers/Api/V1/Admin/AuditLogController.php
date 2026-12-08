<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Models\AuditLog;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class AuditLogController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $data = $request->validate([
            'action' => ['nullable', 'string', 'max:100'],
            'actor_user_id' => ['nullable', 'uuid'],
            'subject_type' => ['nullable', 'string', 'max:80'],
            'subject_id' => ['nullable', 'uuid'],
            'from' => ['nullable', 'date'],
            'to' => ['nullable', 'date'],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:100'],
        ]);

        $logs = AuditLog::query()
            ->with('actor:id,name,username,role')
            ->when($data['action'] ?? null, fn ($query, $action) => $query->where('action', $action))
            ->when($data['actor_user_id'] ?? null, fn ($query, $actor) => $query->where('actor_user_id', $actor))
            ->when($data['subject_type'] ?? null, fn ($query, $type) => $query->where('subject_type', $type))
            ->when($data['subject_id'] ?? null, fn ($query, $id) => $query->where('subject_id', $id))
            ->when($data['from'] ?? null, fn ($query, $from) => $query->where('created_at', '>=', $from))
            ->when($data['to'] ?? null, fn ($query, $to) => $query->where('created_at', '<=', $to))
            ->latest('created_at')
            ->paginate($data['per_page'] ?? 50);

        return response()->json($logs);
    }
}
