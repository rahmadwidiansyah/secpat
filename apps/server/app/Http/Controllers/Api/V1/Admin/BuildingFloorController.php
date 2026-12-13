<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Models\Building;
use App\Models\BuildingFloor;
use App\Support\AuditLogger;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class BuildingFloorController extends Controller
{
    private const VERIFICATION_STATUSES = ['draft', 'needs_verification', 'verified'];

    public function index(Building $building): JsonResponse
    {
        $floors = $building->floors()
            ->withCount('rooms')
            ->orderBy('floor_number')
            ->get();

        return response()->json(['data' => $floors]);
    }

    public function show(BuildingFloor $floor): JsonResponse
    {
        return response()->json([
            'data' => $floor->load('building')->loadCount('rooms'),
        ]);
    }

    public function store(Request $request, Building $building): JsonResponse
    {
        $data = $request->validate($this->rules($building->id));

        $floor = $building->floors()->create($data);

        AuditLogger::log('building_floor.created', $floor, [], $floor->toArray());

        return response()->json(['data' => $floor], 201);
    }

    public function update(Request $request, BuildingFloor $floor): JsonResponse
    {
        $data = $request->validate($this->rules($floor->building_id, $floor->id, partial: true));
        $before = $floor->toArray();

        $floor->update($data);

        AuditLogger::log('building_floor.updated', $floor, $before, $floor->toArray());

        return response()->json(['data' => $floor->fresh()]);
    }

    public function destroy(BuildingFloor $floor): JsonResponse
    {
        if ($floor->rooms()->exists()) {
            return response()->json([
                'message' => 'Lantai masih memiliki ruangan. Hapus ruangannya terlebih dahulu.',
                'code' => 'RESOURCE_IN_USE',
            ], 422);
        }

        $before = $floor->toArray();
        $floor->delete();

        AuditLogger::log('building_floor.deleted', null, $before, []);

        return response()->json(['message' => 'Lantai dihapus.']);
    }

    /**
     * @return array<string, mixed>
     */
    private function rules(string $buildingId, ?string $ignoreId = null, bool $partial = false): array
    {
        $presence = $partial ? 'sometimes' : 'required';

        return [
            'floor_code' => [
                $presence,
                'string',
                'max:30',
                Rule::unique('building_floors', 'floor_code')
                    ->where('building_id', $buildingId)
                    ->ignore($ignoreId),
            ],
            'floor_number' => [
                $presence,
                'integer',
                'between:-20,200',
                Rule::unique('building_floors', 'floor_number')
                    ->where('building_id', $buildingId)
                    ->ignore($ignoreId),
            ],
            'name' => [$presence, 'string', 'max:120'],
            'elevation_m' => ['nullable', 'numeric', 'between:-500,1000'],
            'floor_height_m' => ['nullable', 'numeric', 'between:0.5,50'],
            'description' => ['nullable', 'string', 'max:2000'],
            'verification_status' => [
                'nullable',
                Rule::in(self::VERIFICATION_STATUSES),
            ],
            'is_active' => ['nullable', 'boolean'],
        ];
    }
}
