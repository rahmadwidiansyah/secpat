<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Models\PatrolFinding;
use App\Models\PatrolSession;
use App\Services\Mobile\PatrolFindingService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class PatrolFindingController extends Controller
{
    public function __construct(private readonly PatrolFindingService $findings) {}

    public function promote(Request $request, PatrolSession $patrolSession, PatrolFinding $finding): JsonResponse
    {
        $result = $this->findings->promoteToIncident($request->user(), $patrolSession, $finding);

        return response()->json(['data' => $this->findings->payload($result['finding'])]);
    }
}
