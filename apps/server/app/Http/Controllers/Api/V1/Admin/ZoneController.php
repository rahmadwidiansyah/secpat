<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Models\Zone;
use App\Support\AuditLogger;
use Illuminate\Database\QueryException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class ZoneController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $data = $request->validate([
            'building_id' => ['nullable', 'uuid'],
            'q' => ['nullable', 'string', 'max:100'],
            'is_active' => ['nullable', 'boolean'],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:200'],
        ]);

        $zones = Zone::query()
            ->with('building:id,code,name')
            ->withCount('checkpoints')
            ->when($data['building_id'] ?? null, fn ($query, $id) => $query->where('building_id', $id))
            ->when($data['q'] ?? null, fn ($query, $q) => $query->where(function ($query) use ($q) {
                $query->where('name', 'ilike', "%{$q}%")->orWhere('code', 'ilike', "%{$q}%");
            }))
            ->when(array_key_exists('is_active', $data), fn ($query) => $query->where('is_active', $data['is_active']))
            ->orderBy('name')
            ->paginate($data['per_page'] ?? 100);

        return response()->json($zones);
    }

    public function store(Request $request): JsonResponse
    {
        $data = $request->validate($this->rules());

        $zone = Zone::create($data);

        AuditLogger::log('zone.created', $zone, [], $zone->toArray());

        return response()->json(['data' => $zone->load('building')], 201);
    }

    public function update(Request $request, Zone $zone): JsonResponse
    {
        $data = $request->validate($this->rules($zone));
        $before = $zone->toArray();

        $zone->update($data);

        AuditLogger::log('zone.updated', $zone, $before, $zone->toArray());

        return response()->json(['data' => $zone->fresh('building')]);
    }

    public function destroy(Zone $zone): JsonResponse
    {
        try {
            $zone->delete();
        } catch (QueryException $e) {
            if ($e->getCode() === '23503') {
                return response()->json([
                    'message' => 'Zone is referenced by checkpoints. Deactivate it instead.',
                    'code' => 'RESOURCE_IN_USE',
                ], 422);
            }

            throw $e;
        }

        AuditLogger::log('zone.deleted', $zone, $zone->toArray(), []);

        return response()->json(['message' => 'Zone deleted.']);
    }

    /**
     * @return array<string, mixed>
     */
    private function rules(?Zone $zone = null): array
    {
        return [
            'building_id' => ['required', 'uuid', 'exists:buildings,id'],
            'code' => [
                'required', 'string', 'max:30',
                Rule::unique('zones', 'code')
                    ->where('building_id', request('building_id'))
                    ->ignore($zone?->id),
            ],
            'name' => ['required', 'string', 'max:120'],
            'floor_label' => ['nullable', 'string', 'max:40'],
            'description' => ['nullable', 'string'],
            'is_active' => ['nullable', 'boolean'],
        ];
    }
}
