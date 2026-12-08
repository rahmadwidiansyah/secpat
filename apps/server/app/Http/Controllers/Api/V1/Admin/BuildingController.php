<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Models\Building;
use App\Support\AuditLogger;
use Illuminate\Database\QueryException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class BuildingController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $data = $request->validate([
            'q' => ['nullable', 'string', 'max:100'],
            'is_active' => ['nullable', 'boolean'],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:200'],
        ]);

        $buildings = Building::query()
            ->withCount('zones')
            ->when($data['q'] ?? null, fn ($query, $q) => $query->where(function ($query) use ($q) {
                $query->where('name', 'ilike', "%{$q}%")->orWhere('code', 'ilike', "%{$q}%");
            }))
            ->when(array_key_exists('is_active', $data), fn ($query) => $query->where('is_active', $data['is_active']))
            ->orderBy('code')
            ->paginate($data['per_page'] ?? 50);

        return response()->json($buildings);
    }

    public function store(Request $request): JsonResponse
    {
        $data = $request->validate($this->rules());

        $building = Building::create($data);

        AuditLogger::log('building.created', $building, [], $building->toArray());

        return response()->json(['data' => $building], 201);
    }

    public function update(Request $request, Building $building): JsonResponse
    {
        $data = $request->validate($this->rules($building->id));
        $before = $building->toArray();

        $building->update($data);

        AuditLogger::log('building.updated', $building, $before, $building->toArray());

        return response()->json(['data' => $building]);
    }

    public function destroy(Building $building): JsonResponse
    {
        try {
            $building->delete();
        } catch (QueryException $e) {
            if ($e->getCode() === '23503') {
                return response()->json([
                    'message' => 'Building is referenced by other records. Deactivate it instead.',
                    'code' => 'RESOURCE_IN_USE',
                ], 422);
            }

            throw $e;
        }

        AuditLogger::log('building.deleted', $building, $building->toArray(), []);

        return response()->json(['message' => 'Building deleted.']);
    }

    /**
     * @return array<string, mixed>
     */
    private function rules(?string $ignoreId = null): array
    {
        return [
            'code' => ['required', 'string', 'max:30', Rule::unique('buildings', 'code')->ignore($ignoreId)],
            'name' => ['required', 'string', 'max:120'],
            'description' => ['nullable', 'string'],
            'is_active' => ['nullable', 'boolean'],
        ];
    }
}
