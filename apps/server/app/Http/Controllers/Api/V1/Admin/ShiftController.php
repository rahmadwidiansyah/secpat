<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Models\PatrolRoute;
use App\Models\Shift;
use App\Support\AuditLogger;
use Illuminate\Database\QueryException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

class ShiftController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $data = $request->validate([
            'is_active' => ['nullable', 'boolean'],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:200'],
        ]);

        $shifts = Shift::query()
            ->with('routes.route:id,code,name')
            ->when(array_key_exists('is_active', $data), fn ($query) => $query->where('is_active', $data['is_active']))
            ->orderBy('starts_at')
            ->paginate($data['per_page'] ?? 100);

        return response()->json($shifts);
    }

    public function show(Shift $shift): JsonResponse
    {
        return response()->json(['data' => $shift->load('routes.route:id,code,name')]);
    }

    public function store(Request $request): JsonResponse
    {
        $data = $request->validate($this->rules());

        $routes = $this->validateRoutes($data['routes'] ?? []);

        $shift = DB::transaction(function () use ($data, $routes) {
            $shift = Shift::create($data);
            $this->syncRoutes($shift, $routes);

            return $shift;
        });

        $shift->load('routes.route:id,code,name');
        AuditLogger::log('shift.created', $shift, [], $shift->toArray());

        return response()->json(['data' => $shift], 201);
    }

    public function update(Request $request, Shift $shift): JsonResponse
    {
        $data = $request->validate($this->rules($shift));
        $before = $shift->load('routes')->toArray();

        $routes = array_key_exists('routes', $data)
            ? $this->validateRoutes($data['routes'] ?? [])
            : null;

        DB::transaction(function () use ($shift, $data, $routes) {
            $shift->update($data);

            if ($routes !== null) {
                $this->syncRoutes($shift, $routes);
            }
        });

        $shift->load('routes.route:id,code,name');
        AuditLogger::log('shift.updated', $shift, $before, $shift->toArray());

        return response()->json(['data' => $shift]);
    }

    public function destroy(Shift $shift): JsonResponse
    {
        try {
            if ($shift->schedules()->exists()) {
                return response()->json([
                    'message' => 'Shift sudah dipakai jadwal. Nonaktifkan saja.',
                    'code' => 'RESOURCE_IN_USE',
                ], 422);
            }

            DB::transaction(function () use ($shift) {
                $shift->routes()->delete();
                $shift->delete();
            });
        } catch (QueryException $e) {
            if ($e->getCode() === '23503') {
                return response()->json([
                    'message' => 'Shift sudah dipakai jadwal. Nonaktifkan saja.',
                    'code' => 'RESOURCE_IN_USE',
                ], 422);
            }

            throw $e;
        }

        AuditLogger::log('shift.deleted', $shift, $shift->toArray(), []);

        return response()->json(['message' => 'Shift dihapus.']);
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
            'routes' => ['sometimes', 'array'],
            'routes.*.route_id' => ['required', 'uuid', 'exists:patrol_routes,id'],
            'routes.*.expected_patrol_count' => ['required', 'integer', 'min:1', 'max:50'],
            'routes.*.sort_order' => ['nullable', 'integer', 'min:0'],
        ];
    }

    /**
     * @param  array<int, array<string, mixed>>  $routes
     * @return array<int, array{route_id: string, expected_patrol_count: int, sort_order: int}>
     */
    private function validateRoutes(array $routes): array
    {
        $normalized = [];
        $seen = [];

        foreach (array_values($routes) as $index => $route) {
            $routeId = (string) $route['route_id'];

            if (isset($seen[$routeId])) {
                throw ValidationException::withMessages([
                    "routes.$index.route_id" => ['Rute tidak boleh dipilih lebih dari sekali.'],
                ]);
            }
            $seen[$routeId] = true;

            $model = PatrolRoute::find($routeId);
            if ($model === null || ! $model->is_active) {
                throw ValidationException::withMessages([
                    "routes.$index.route_id" => ['Rute tidak aktif.'],
                ]);
            }

            $normalized[] = [
                'route_id' => $routeId,
                'expected_patrol_count' => (int) $route['expected_patrol_count'],
                'sort_order' => (int) ($route['sort_order'] ?? $index),
            ];
        }

        return $normalized;
    }

    /**
     * @param  array<int, array{route_id: string, expected_patrol_count: int, sort_order: int}>  $routes
     */
    private function syncRoutes(Shift $shift, array $routes): void
    {
        $shift->routes()->delete();

        foreach ($routes as $route) {
            $shift->routes()->create($route);
        }
    }
}
