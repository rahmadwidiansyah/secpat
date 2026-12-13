<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Models\BuildingFloor;
use App\Models\BuildingRoom;
use App\Support\AuditLogger;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class BuildingRoomController extends Controller
{
    private const VERIFICATION_STATUSES = ['draft', 'needs_verification', 'verified'];

    public function index(BuildingFloor $floor): JsonResponse
    {
        $rooms = $floor->rooms()
            ->withCount(['checkpoints', 'incidents'])
            ->orderBy('room_code')
            ->get();

        return response()->json(['data' => $rooms]);
    }

    public function all(Request $request): JsonResponse
    {
        $data = $request->validate([
            'building_id' => ['nullable', 'uuid'],
            'floor_id' => ['nullable', 'uuid'],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:500'],
        ]);

        $rooms = BuildingRoom::query()
            ->with('floor.building')
            ->when($data['floor_id'] ?? null, fn ($query, $id) => $query->where('floor_id', $id))
            ->when($data['building_id'] ?? null, fn ($query, $id) => $query->whereHas(
                'floor',
                fn ($query) => $query->where('building_id', $id),
            ))
            ->orderBy('room_code')
            ->limit($data['per_page'] ?? 200)
            ->get();

        return response()->json(['data' => $rooms]);
    }

    public function store(Request $request, BuildingFloor $floor): JsonResponse
    {
        $data = $request->validate($this->rules($floor->id));

        $room = $floor->rooms()->create($data);

        AuditLogger::log('building_room.created', $room, [], $room->toArray());

        return response()->json(['data' => $room], 201);
    }

    public function update(Request $request, BuildingRoom $room): JsonResponse
    {
        $data = $request->validate($this->rules($room->floor_id, $room->id, partial: true));
        $before = $room->toArray();

        $room->update($data);

        AuditLogger::log('building_room.updated', $room, $before, $room->toArray());

        return response()->json(['data' => $room->fresh()]);
    }

    public function destroy(BuildingRoom $room): JsonResponse
    {
        if ($room->checkpoints()->exists() || $room->incidents()->exists()) {
            return response()->json([
                'message' => 'Ruangan masih dipakai checkpoint atau insiden.',
                'code' => 'RESOURCE_IN_USE',
            ], 422);
        }

        $before = $room->toArray();
        $room->delete();

        AuditLogger::log('building_room.deleted', null, $before, []);

        return response()->json(['message' => 'Ruangan dihapus.']);
    }

    /**
     * @return array<string, mixed>
     */
    private function rules(string $floorId, ?string $ignoreId = null, bool $partial = false): array
    {
        $presence = $partial ? 'sometimes' : 'required';

        return [
            'room_code' => [
                $presence,
                'string',
                'max:40',
                Rule::unique('building_rooms', 'room_code')
                    ->where('floor_id', $floorId)
                    ->ignore($ignoreId),
            ],
            'name' => [$presence, 'string', 'max:150'],
            'parent_room_id' => ['nullable', 'uuid', 'exists:building_rooms,id'],
            'aliases' => ['nullable', 'array', 'max:20'],
            'aliases.*' => ['string', 'max:100'],
            'room_type' => ['nullable', 'string', 'max:40'],
            'function_description' => ['nullable', 'string', 'max:2000'],
            'length_m' => ['nullable', 'numeric', 'between:0.01,10000'],
            'width_m' => ['nullable', 'numeric', 'between:0.01,10000'],
            'height_m' => ['nullable', 'numeric', 'between:0.01,1000'],
            'area_m2' => ['nullable', 'numeric', 'between:0.01,1000000'],
            'boundary' => ['nullable', 'array', 'min:3', 'max:200'],
            'boundary.*.x' => ['required_with:boundary', 'numeric', 'between:-100000,100000'],
            'boundary.*.y' => ['required_with:boundary', 'numeric', 'between:-100000,100000'],
            'center_x' => ['nullable', 'numeric', 'between:-100000,100000'],
            'center_y' => ['nullable', 'numeric', 'between:-100000,100000'],
            'is_restricted' => ['nullable', 'boolean'],
            'verification_status' => [
                'nullable',
                Rule::in(self::VERIFICATION_STATUSES),
            ],
            'is_active' => ['nullable', 'boolean'],
        ];
    }
}
