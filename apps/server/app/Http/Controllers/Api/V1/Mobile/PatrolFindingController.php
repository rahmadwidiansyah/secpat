<?php

namespace App\Http\Controllers\Api\V1\Mobile;

use App\Http\Controllers\Api\V1\Mobile\Concerns\ResolvesBoundDevice;
use App\Http\Controllers\Controller;
use App\Models\PatrolSession;
use App\Services\Mobile\PatrolFindingService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class PatrolFindingController extends Controller
{
    use ResolvesBoundDevice;

    public function __construct(private readonly PatrolFindingService $findings) {}

    public function store(Request $request, PatrolSession $patrolSession): JsonResponse
    {
        $device = $this->boundDevice($request);

        $data = $request->validate([
            'finding_id' => ['required', 'uuid'],
            'note' => ['required', 'string', 'max:5000'],
            'urgency' => ['required', 'string', 'in:'.implode(',', PatrolFindingService::URGENCIES)],
            'handling_status' => ['nullable', 'string', 'in:'.implode(',', PatrolFindingService::HANDLING_STATUSES)],
            'resolution_note' => ['nullable', 'string', 'max:2000'],
            'checkpoint_id' => ['nullable', 'uuid'],
            'occurred_at_device' => ['nullable', 'date'],
            'latitude' => ['nullable', 'numeric', 'between:-90,90'],
            'longitude' => ['nullable', 'numeric', 'between:-180,180'],
            'gps_accuracy_m' => ['nullable', 'numeric', 'min:0'],
            'photo_media_ids' => ['nullable', 'array'],
            'photo_media_ids.*' => ['uuid'],
            'resolution_photo_media_ids' => ['nullable', 'array'],
            'resolution_photo_media_ids.*' => ['uuid'],
        ]);

        $result = $this->findings->createForPatrol($request->user(), $device, $patrolSession, $data);
        $payload = $this->findings->payload($result['finding']);
        $payload['status'] = $result['created'] ? 'accepted' : 'duplicate';

        return response()->json(['data' => $payload], $result['created'] ? 201 : 200);
    }
}
