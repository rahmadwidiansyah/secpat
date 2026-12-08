<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Models\Shift;
use App\Support\AuditLogger;
use Illuminate\Database\QueryException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class ShiftController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $data = $request->validate([
            'is_active' => ['nullable', 'boolean'],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:200'],
        ]);

        $shifts = Shift::query()
            ->when(array_key_exists('is_active', $data), fn ($query) => $query->where('is_active', $data['is_active']))
            ->orderBy('starts_at')
            ->paginate($data['per_page'] ?? 100);

        return response()->json($shifts);
    }

    public function store(Request $request): JsonResponse
    {
        $data = $request->validate($this->rules());

        $shift = Shift::create($data);

        AuditLogger::log('shift.created', $shift, [], $shift->toArray());

        return response()->json(['data' => $shift], 201);
    }

    public function update(Request $request, Shift $shift): JsonResponse
    {
        $data = $request->validate($this->rules($shift));
        $before = $shift->toArray();

        $shift->update($data);

        AuditLogger::log('shift.updated', $shift, $before, $shift->toArray());

        return response()->json(['data' => $shift]);
    }

    public function destroy(Shift $shift): JsonResponse
    {
        try {
            $shift->delete();
        } catch (QueryException $e) {
            if ($e->getCode() === '23503') {
                return response()->json([
                    'message' => 'Shift is referenced by schedules. Deactivate it instead.',
                    'code' => 'RESOURCE_IN_USE',
                ], 422);
            }

            throw $e;
        }

        AuditLogger::log('shift.deleted', $shift, $shift->toArray(), []);

        return response()->json(['message' => 'Shift deleted.']);
    }

    /**
     * @return array<string, mixed>
     */
    private function rules(?Shift $shift = null): array
    {
        return [
            'code' => ['required', 'string', 'max:30', Rule::unique('shifts', 'code')->ignore($shift?->id)],
            'name' => ['required', 'string', 'max:100'],
            'starts_at' => ['required', 'date_format:H:i'],
            'ends_at' => ['required', 'date_format:H:i', 'different:starts_at'],
            'crosses_midnight' => ['nullable', 'boolean'],
            'is_active' => ['nullable', 'boolean'],
        ];
    }
}
