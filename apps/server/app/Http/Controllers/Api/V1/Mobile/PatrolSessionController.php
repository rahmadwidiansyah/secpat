<?php

namespace App\Http\Controllers\Api\V1\Mobile;

use App\Http\Controllers\Api\V1\Mobile\Concerns\ResolvesBoundDevice;
use App\Http\Controllers\Controller;
use App\Models\PatrolSession;
use App\Services\Mobile\EventIngestionService;
use App\Services\Mobile\PatrolSessionService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class PatrolSessionController extends Controller
{
    use ResolvesBoundDevice;

    public function __construct(
        private readonly PatrolSessionService $patrolSessions,
        private readonly EventIngestionService $events,
    ) {}

    public function store(Request $request): JsonResponse
    {
        $device = $this->boundDevice($request);

        $data = $request->validate([
            'duty_session_id' => ['required', 'uuid', 'exists:duty_sessions,id'],
            'route_id' => ['nullable', 'uuid', 'exists:patrol_routes,id'],
            'selfie_challenges' => ['nullable', 'array', 'max:50'],
            'selfie_challenges.*' => ['uuid'],
            'started_at_device' => ['nullable', 'date'],
        ]);

        $session = $this->patrolSessions->start($request->user(), $device, $data);

        return response()->json(['data' => $session], 201);
    }

    public function show(Request $request, PatrolSession $patrolSession): JsonResponse
    {
        $session = $this->patrolSessions->show($request->user(), $patrolSession);

        return response()->json(['data' => $session]);
    }

    public function events(Request $request, PatrolSession $patrolSession): JsonResponse
    {
        $device = $this->boundDevice($request);

        $data = $request->validate([
            'event_id' => ['required', 'uuid'],
            'event_type' => ['required', 'string', 'max:60'],
            'schema_version' => ['nullable', 'integer', 'min:1'],
            'local_sequence' => ['required', 'integer', 'min:1'],
            'occurred_at' => ['nullable', 'date'],
            'recorded_at_device' => ['nullable', 'date'],
            'device_timezone' => ['nullable', 'string', 'max:64'],
            'context' => ['nullable', 'array'],
            'context.patrol_session_id' => ['nullable', 'uuid'],
            'context.checkpoint_id' => ['nullable', 'uuid'],
            'data' => ['required', 'array'],
            'data.checkpoint_id' => ['nullable', 'uuid'],
            'data.reason' => ['nullable', 'string', 'max:500'],
            'data.gps' => ['nullable', 'array'],
            'data.gps.latitude' => ['nullable', 'numeric', 'between:-90,90'],
            'data.gps.longitude' => ['nullable', 'numeric', 'between:-180,180'],
            'data.gps.accuracy_meters' => ['nullable', 'numeric', 'min:0'],
            'data.results' => ['nullable', 'array'],
            'data.results.*.item_key' => ['required_with:data.results', 'string', 'max:60'],
            'data.results.*.result' => ['required_with:data.results', 'in:pass,fail,not_applicable'],
            'data.results.*.note' => ['nullable', 'string', 'max:1000'],
            'data.results.*.finding_id' => ['nullable', 'uuid'],
            'data.results.*.urgency' => ['nullable', 'string', 'in:low,medium,high,urgent'],
            'data.results.*.handling_status' => ['nullable', 'string', 'in:open,resolved'],
            'data.results.*.resolution_note' => ['nullable', 'string', 'max:2000'],
            'data.results.*.photo_media_ids' => ['nullable', 'array'],
            'data.results.*.photo_media_ids.*' => ['uuid'],
            'data.results.*.resolution_photo_media_ids' => ['nullable', 'array'],
            'data.results.*.resolution_photo_media_ids.*' => ['uuid'],
            'data.photo_status' => ['nullable', 'string', 'in:captured,unavailable'],
            'data.photo_unavailable_reason' => ['nullable', 'string', 'max:500'],
            'data.photo_media_asset_id' => ['nullable', 'uuid'],
            'data.photo_media_asset_ids' => ['nullable', 'array'],
            'data.photo_media_asset_ids.*' => ['uuid'],
            'data.selfie_status' => ['nullable', 'string', 'in:captured,unavailable'],
            'data.selfie_unavailable_reason' => ['nullable', 'string', 'max:500'],
            'data.selfie_media_asset_id' => ['nullable', 'uuid'],
            'data.purpose' => ['nullable', 'string', 'in:enrollment,random_selfie,manual_check'],
            'data.result' => ['nullable', 'string', 'in:passed,failed,manual_review,unavailable'],
            'data.liveness_result' => ['nullable', 'string', 'in:passed,failed,inconclusive,not_checked'],
            'data.model_version' => ['nullable', 'string', 'max:80'],
            'data.threshold_profile' => ['nullable', 'string', 'max:40'],
            'data.performed_at_device' => ['nullable', 'date'],
            'data.media_id' => ['nullable', 'uuid'],
            'data.embedding' => ['prohibited'],
            'data.face_embedding' => ['prohibited'],
            'data.landmarks' => ['prohibited'],
            'data.similarity_score' => ['prohibited'],
            'data.template' => ['prohibited'],
            'payload_hash' => ['nullable', 'string', 'size:64'],
        ]);

        $result = $this->events->ingest($request->user(), $device, $patrolSession, $data);

        return response()->json($result['body'], $result['http_status']);
    }

    public function complete(Request $request, PatrolSession $patrolSession): JsonResponse
    {
        $this->boundDevice($request);

        $data = $request->validate([
            'completed_at_device' => ['nullable', 'date'],
        ]);

        $session = $this->patrolSessions->complete($request->user(), $patrolSession, $data);

        return response()->json(['data' => $session]);
    }
}
