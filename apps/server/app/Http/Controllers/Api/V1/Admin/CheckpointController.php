<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Models\Checkpoint;
use App\Models\CheckpointChecklistItem;
use App\Support\AuditLogger;
use Illuminate\Database\QueryException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

class CheckpointController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $data = $request->validate([
            'zone_id' => ['nullable', 'uuid'],
            'building_id' => ['nullable', 'uuid'],
            'q' => ['nullable', 'string', 'max:100'],
            'is_active' => ['nullable', 'boolean'],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:200'],
        ]);

        $checkpoints = Checkpoint::query()
            ->with(['zone.building', 'activeQrCode'])
            ->when($data['zone_id'] ?? null, fn ($query, $id) => $query->where('zone_id', $id))
            ->when($data['building_id'] ?? null, fn ($query, $id) => $query->whereHas('zone', fn ($query) => $query->where('building_id', $id)))
            ->when($data['q'] ?? null, fn ($query, $q) => $query->where(function ($query) use ($q) {
                $query->where('name', 'ilike', "%{$q}%")->orWhere('code', 'ilike', "%{$q}%");
            }))
            ->when(array_key_exists('is_active', $data), fn ($query) => $query->where('is_active', $data['is_active']))
            ->orderBy('name')
            ->paginate($data['per_page'] ?? 100);

        return response()->json($checkpoints);
    }

    public function show(Checkpoint $checkpoint): JsonResponse
    {
        return response()->json([
            'data' => $checkpoint->load(['zone.building', 'room.floor', 'checklistItems', 'activeQrCode']),
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $data = $request->validate($this->rules());

        $checkpoint = DB::transaction(function () use ($data) {
            $checkpoint = Checkpoint::create(collect($data)->except('checklist_items')->all());

            $this->syncChecklist($checkpoint, $data['checklist_items'] ?? []);

            return $checkpoint;
        });

        AuditLogger::log('checkpoint.created', $checkpoint, [], $checkpoint->toArray());

        return response()->json([
            'data' => $checkpoint->load(['zone.building', 'checklistItems']),
        ], 201);
    }

    public function update(Request $request, Checkpoint $checkpoint): JsonResponse
    {
        $data = $request->validate($this->rules($checkpoint));
        $before = $checkpoint->toArray();

        DB::transaction(function () use ($checkpoint, $data) {
            $checkpoint->update(collect($data)->except('checklist_items')->all());

            if (array_key_exists('checklist_items', $data)) {
                $this->syncChecklist($checkpoint, $data['checklist_items'] ?? []);
            }
        });

        AuditLogger::log('checkpoint.updated', $checkpoint, $before, $checkpoint->toArray());

        return response()->json([
            'data' => $checkpoint->fresh(['zone.building', 'room.floor', 'checklistItems', 'activeQrCode']),
        ]);
    }

    public function destroy(Checkpoint $checkpoint): JsonResponse
    {
        try {
            $checkpoint->delete();
        } catch (QueryException $e) {
            if ($e->getCode() === '23503') {
                return response()->json([
                    'message' => 'Checkpoint is referenced by routes or patrol history. Deactivate it instead.',
                    'code' => 'RESOURCE_IN_USE',
                ], 422);
            }

            throw $e;
        }

        AuditLogger::log('checkpoint.deleted', $checkpoint, $checkpoint->toArray(), []);

        return response()->json(['message' => 'Checkpoint deleted.']);
    }

    /**
     * @param  array<int, array<string, mixed>>  $items
     */
    private function syncChecklist(Checkpoint $checkpoint, array $items): void
    {
        $checkpoint->checklistItems()->delete();

        foreach ($items as $index => $item) {
            CheckpointChecklistItem::create([
                'checkpoint_id' => $checkpoint->id,
                'item_key' => $item['item_key'],
                'label' => $item['label'],
                'description' => $item['description'] ?? null,
                'is_required' => $item['is_required'] ?? true,
                'sort_order' => $item['sort_order'] ?? $index,
                'is_active' => $item['is_active'] ?? true,
            ]);
        }
    }

    /**
     * @return array<string, mixed>
     */
    private function rules(?Checkpoint $checkpoint = null): array
    {
        return [
            'zone_id' => ['required', 'uuid', 'exists:zones,id'],
            'room_id' => ['nullable', 'uuid', 'exists:building_rooms,id'],
            'code' => ['required', 'string', 'max:40', Rule::unique('checkpoints', 'code')->ignore($checkpoint?->id)],
            'name' => ['required', 'string', 'max:150'],
            'location_description' => ['nullable', 'string'],
            'latitude' => ['nullable', 'numeric', 'between:-90,90', 'required_with:longitude'],
            'longitude' => ['nullable', 'numeric', 'between:-180,180', 'required_with:latitude'],
            'gps_radius_m' => ['nullable', 'numeric', 'min:1', 'max:100000'],
            'gps_required' => ['nullable', 'boolean'],
            'requires_photo' => ['nullable', 'boolean'],
            'selfie_eligible' => ['nullable', 'boolean'],
            'checklist_schema' => ['nullable', 'array'],
            'is_active' => ['nullable', 'boolean'],
            'checklist_items' => ['nullable', 'array'],
            'checklist_items.*.item_key' => ['required', 'string', 'max:60', 'distinct'],
            'checklist_items.*.label' => ['required', 'string', 'max:180'],
            'checklist_items.*.description' => ['nullable', 'string'],
            'checklist_items.*.is_required' => ['nullable', 'boolean'],
            'checklist_items.*.sort_order' => ['nullable', 'integer', 'min:0'],
            'checklist_items.*.is_active' => ['nullable', 'boolean'],
        ];
    }
}
