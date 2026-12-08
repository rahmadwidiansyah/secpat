<?php

namespace App\Http\Controllers\Api\V1\Mobile;

use App\Http\Controllers\Controller;
use App\Models\Checkpoint;
use App\Models\PatrolRoute;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class MasterDataController extends Controller
{
    public function checkpoints(Request $request): JsonResponse
    {
        $checkpoints = Checkpoint::query()
            ->where('is_active', true)
            ->with(['zone.building:id,code,name', 'checklistItems'])
            ->orderBy('name')
            ->get();

        return response()->json(['data' => $checkpoints]);
    }

    public function route(PatrolRoute $route): JsonResponse
    {
        abort_unless($route->is_active, 404, 'ROUTE_NOT_FOUND');

        return response()->json([
            'data' => $route->load([
                'checkpoints.checkpoint.zone.building',
                'checkpoints.checkpoint.checklistItems',
            ]),
        ]);
    }
}
