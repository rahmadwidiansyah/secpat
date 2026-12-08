<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Models\PatrolRoute;
use App\Models\PatrolRouteCheckpoint;
use App\Support\AuditLogger;
use Illuminate\Database\QueryException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

class RouteController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $data = $request->validate([
            'q' => ['nullable', 'string', 'max:100'],
            'is_active' => ['nullable', 'boolean'],
            'sequence_mode' => ['nullable', Rule::in(['fixed', 'flexible'])],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:200'],
        ]);

        $routes = PatrolRoute::query()
            ->with(['checkpoints.checkpoint.zone.building'])
            ->withCount('checkpoints')
            ->when($data['q'] ?? null, fn ($query, $q) => $query->where(function ($query) use ($q) {
                $query->where('name', 'ilike', "%{$q}%")->orWhere('code', 'ilike', "%{$q}%");
            }))
            ->when(array_key_exists('is_active', $data), fn ($query) => $query->where('is_active', $data['is_active']))
            ->when($data['sequence_mode'] ?? null, fn ($query, $mode) => $query->where('sequence_mode', $mode))
            ->orderBy('name')
            ->paginate($data['per_page'] ?? 50);

        return response()->json($routes);
    }

    public function show(PatrolRoute $route): JsonResponse
    {
        return response()->json([
            'data' => $route->load('checkpoints.checkpoint.zone.building'),
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $data = $request->validate($this->rules());

        $route = DB::transaction(function () use ($request, $data) {
            $route = PatrolRoute::create([
                ...collect($data)->except('checkpoints')->all(),
                'created_by_user_id' => $request->user()->id,
            ]);

            $this->syncCheckpoints($route, $data['checkpoints'] ?? []);

            return $route;
        });

        AuditLogger::log('route.created', $route, [], [
            'code' => $route->code,
            'version' => $route->version,
        ]);

        return response()->json([
            'data' => $route->load('checkpoints.checkpoint.zone.building'),
        ], 201);
    }

    public function update(Request $request, PatrolRoute $route): JsonResponse
    {
        $data = $request->validate($this->rules());
        $before = $route->only(['code', 'name', 'sequence_mode', 'version', 'is_active']);

        DB::transaction(function () use ($route, $data) {
            $route->update([
                ...collect($data)->except('checkpoints')->all(),
                'version' => $route->version + 1,
            ]);

            if (array_key_exists('checkpoints', $data)) {
                $this->syncCheckpoints($route, $data['checkpoints'] ?? []);
            }
        });

        AuditLogger::log('route.updated', $route, $before, $route->only([
            'code', 'name', 'sequence_mode', 'version', 'is_active',
        ]));

        return response()->json([
            'data' => $route->fresh('checkpoints.checkpoint.zone.building'),
        ]);
    }

    public function destroy(PatrolRoute $route): JsonResponse
    {
        try {
            $route->delete();
        } catch (QueryException $e) {
            if ($e->getCode() === '23503') {
                return response()->json([
                    'message' => 'Route is used by schedules or patrol history. Deactivate it instead.',
                    'code' => 'RESOURCE_IN_USE',
                ], 422);
            }

            throw $e;
        }

        AuditLogger::log('route.deleted', $route, $route->toArray(), []);

        return response()->json(['message' => 'Route deleted.']);
    }

    /**
     * @param  array<int, array<string, mixed>>  $checkpoints
     */
    private function syncCheckpoints(PatrolRoute $route, array $checkpoints): void
    {
        $sequenceOrders = array_column($checkpoints, 'sequence_order');

        if (count($sequenceOrders) !== count(array_unique($sequenceOrders))) {
            throw ValidationException::withMessages([
                'checkpoints' => ['sequence_order must be unique within a route.'],
            ]);
        }

        $route->checkpoints()->delete();

        foreach ($checkpoints as $index => $checkpoint) {
            PatrolRouteCheckpoint::create([
                'route_id' => $route->id,
                'checkpoint_id' => $checkpoint['checkpoint_id'],
                'sequence_order' => $checkpoint['sequence_order'] ?? ($index + 1),
                'is_required' => $checkpoint['is_required'] ?? true,
                'photo_required' => $checkpoint['photo_required'] ?? null,
                'minimum_dwell_seconds' => $checkpoint['minimum_dwell_seconds'] ?? 0,
                'notes' => $checkpoint['notes'] ?? null,
            ]);
        }
    }

    /**
     * @return array<string, mixed>
     */
    private function rules(): array
    {
        return [
            'code' => ['required', 'string', 'max:40', Rule::unique('patrol_routes', 'code')->ignore(request()->route('route')?->id)],
            'name' => ['required', 'string', 'max:150'],
            'description' => ['nullable', 'string'],
            'sequence_mode' => ['required', Rule::in(['fixed', 'flexible'])],
            'estimated_duration_minutes' => ['nullable', 'integer', 'min:1', 'max:1440'],
            'selfie_min' => ['nullable', 'integer', 'min:0', 'max:50'],
            'selfie_max' => ['nullable', 'integer', 'min:0', 'max:50', 'gte:selfie_min'],
            'is_active' => ['nullable', 'boolean'],
            'checkpoints' => ['nullable', 'array'],
            'checkpoints.*.checkpoint_id' => ['required', 'uuid', 'exists:checkpoints,id', 'distinct'],
            'checkpoints.*.sequence_order' => ['required', 'integer', 'min:1'],
            'checkpoints.*.is_required' => ['nullable', 'boolean'],
            'checkpoints.*.photo_required' => ['nullable', 'boolean'],
            'checkpoints.*.minimum_dwell_seconds' => ['nullable', 'integer', 'min:0', 'max:86400'],
            'checkpoints.*.notes' => ['nullable', 'string'],
        ];
    }
}
