<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Exceptions\ApiException;
use App\Http\Controllers\Controller;
use App\Models\FaceVerification;
use App\Models\MediaAsset;
use App\Models\PatrolEvent;
use App\Models\PatrolEventMedia;
use App\Models\PatrolFinding;
use App\Models\PatrolFindingMedia;
use App\Models\PatrolSession;
use App\Models\PatrolSessionCheckpoint;
use App\Services\Mobile\PatrolFindingService;
use App\Services\Mobile\PatrolSessionService;
use App\Services\Mobile\SyncChangeRecorder;
use App\Support\AuditLogger;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class PatrolSessionController extends Controller
{
    public function __construct(
        private readonly PatrolSessionService $patrolSessions,
        private readonly SyncChangeRecorder $changes,
        private readonly PatrolFindingService $findings,
    ) {}
    private const LIST_FIELDS = [
        'id', 'duty_session_id', 'guard_user_id', 'assignment_id', 'route_id',
        'route_version_snapshot', 'run_number', 'sequence_mode_snapshot', 'status',
        'started_at_server', 'completed_at_server', 'started_at_device', 'completed_at_device',
    ];

    public function index(Request $request): JsonResponse
    {
        $data = $request->validate([
            'from' => ['nullable', 'date'],
            'to' => ['nullable', 'date'],
            'status' => ['nullable', 'string', 'max:30'],
            'guard_user_id' => ['nullable', 'uuid'],
            'route_id' => ['nullable', 'uuid'],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:100'],
        ]);

        $rows = PatrolSession::query()
            ->with(['guardUser:id,name,username', 'route:id,code,name'])
            ->when($data['from'] ?? null, fn ($query, $from) => $query->whereDate('started_at_server', '>=', $from))
            ->when($data['to'] ?? null, fn ($query, $to) => $query->whereDate('started_at_server', '<=', $to))
            ->when($data['status'] ?? null, fn ($query, $status) => $query->where('status', $status))
            ->when($data['guard_user_id'] ?? null, fn ($query, $id) => $query->where('guard_user_id', $id))
            ->when($data['route_id'] ?? null, fn ($query, $id) => $query->where('route_id', $id))
            ->orderByDesc('started_at_server')
            ->limit($data['per_page'] ?? 50)
            ->get(self::LIST_FIELDS);

        $rows->each(fn (PatrolSession $row) => $this->exposeGuard($row));

        return response()->json(['data' => $rows]);
    }

    public function show(PatrolSession $patrolSession): JsonResponse
    {
        $patrolSession->load([
            'guardUser:id,name,username',
            'route:id,code,name',
            'dutySession:id,device_id',
            'sessionCheckpoints.checklistResults',
            'events' => fn ($query) => $query->orderBy('occurred_at_device')->orderBy('received_at_server'),
            'events.media.mediaAsset',
            'events.faceVerification',
            'faceVerifications',
            'findings.media.mediaAsset',
            'findings.sessionCheckpoint',
            'findings.checkpoint',
            'findings.incident',
        ]);

        $this->exposeGuard($patrolSession);

        $patrolSession->events->each(function (PatrolEvent $event): void {
            $event->setRelation('media', $event->media->map(fn ($media) => [
                'id' => $media->id,
                'media_role' => $media->media_role,
                'caption' => $media->caption,
                'media_id' => $media->mediaAsset?->id,
                'mime_type' => $media->mediaAsset?->mime_type,
                'sha256' => $media->mediaAsset?->sha256,
                'captured_at_device' => $media->mediaAsset?->captured_at_device,
                'latitude' => $media->mediaAsset?->latitude,
                'longitude' => $media->mediaAsset?->longitude,
                'gps_accuracy_m' => $media->mediaAsset?->gps_accuracy_m,
                'download_path' => $media->mediaAsset?->download_path,
            ]));
            $event->setRelation(
                'face_verification',
                $event->faceVerification ? $this->faceVerificationPayload($event->faceVerification) : null,
            )->unsetRelation('faceVerification');
        });

        $patrolSession->setRelation(
            'face_verifications',
            $patrolSession->faceVerifications->map(fn (FaceVerification $verification) => $this->faceVerificationPayload($verification)),
        )->unsetRelation('faceVerifications');

        $patrolSession->setRelation('checkpoints', $patrolSession->sessionCheckpoints->map(
            fn (PatrolSessionCheckpoint $checkpoint) => [
                'id' => $checkpoint->id,
                'checkpoint_id' => $checkpoint->checkpoint_id,
                'code' => $checkpoint->checkpoint_code_snapshot,
                'name' => $checkpoint->checkpoint_name_snapshot,
                'zone_name' => $checkpoint->zone_name_snapshot,
                'building_name' => $checkpoint->building_name_snapshot,
                'planned_order' => $checkpoint->planned_order,
                'is_required' => $checkpoint->is_required,
                'photo_required' => $checkpoint->photo_required,
                'minimum_dwell_seconds' => $checkpoint->minimum_dwell_seconds,
                'status' => $checkpoint->status,
                'visited_at_device' => $checkpoint->visited_at_device,
                'visit_count' => $checkpoint->visit_count,
                'checklist_results' => $checkpoint->checklistResults->map(fn ($result) => [
                    'item_key' => $result->item_key_snapshot,
                    'label' => $result->label_snapshot,
                    'result' => $result->result,
                    'note' => $result->note,
                    'checked_at_device' => $result->checked_at_device,
                ]),
            ],
        ))->unsetRelation('sessionCheckpoints');

        $patrolSession->setRelation(
            'findings',
            $patrolSession->findings->map(fn (PatrolFinding $finding) => $this->findings->payload($finding))->values(),
        );

        $patrolSession->setRelation('unlinked_media', $this->unlinkedMedia($patrolSession));
        $patrolSession->unsetRelation('dutySession');

        return response()->json(['data' => $patrolSession]);
    }

    /**
     * Supervisor safety valve: close a patrol that the guard's device cannot
     * finish (system error, lost phone, stuck session) so the duty is not
     * blocked by PATROL_SESSION_IN_PROGRESS. A reason is mandatory.
     */
    public function forceComplete(Request $request, PatrolSession $patrolSession): JsonResponse
    {
        $data = $request->validate([
            'reason' => ['required', 'string', 'min:10', 'max:500'],
        ]);

        if ($patrolSession->status === 'completed') {
            throw new ApiException('PATROL_SESSION_ALREADY_COMPLETED', 422);
        }

        if ($patrolSession->status !== 'in_progress') {
            throw new ApiException('PATROL_SESSION_NOT_IN_PROGRESS', 422);
        }

        $before = ['status' => $patrolSession->status];

        $patrolSession->forceFill([
            'status' => 'completed',
            'completed_at_server' => now(),
            'completion_summary' => array_merge(
                $patrolSession->completion_summary ?? [],
                [
                    'forced_by_supervisor' => true,
                    'force_completed' => [
                        'reason' => $data['reason'],
                        'by_user_id' => $request->user()->id,
                        'at' => now()->toIso8601ZuluString(),
                    ],
                ],
            ),
        ])->save();

        // The guard's app learns about it through sync and drops the round.
        $this->changes->record(
            'patrol_session',
            $patrolSession->id,
            $this->patrolSessions->payload($patrolSession->fresh()),
        );

        AuditLogger::log('patrol.force_completed', $patrolSession, $before, [
            'status' => 'completed',
            'reason' => $data['reason'],
        ], $request->user());

        return response()->json(['data' => $patrolSession->fresh()]);
    }

    /**
     * Evidence uploaded by this guard during this patrol that could not be tied
     * to a specific event yet. Supervisors must still see it.
     *
     * @return \Illuminate\Support\Collection<int, array<string, mixed>>
     */
    private function unlinkedMedia(PatrolSession $session): \Illuminate\Support\Collection
    {
        $start = $session->started_at_server ?? $session->started_at_device;
        $end = $session->completed_at_server;
        // Media is usually uploaded after the completion event is pushed, so
        // the received-at window needs a grace period past completion.
        $receivedEnd = $end?->copy()->addHours(6);
        $deviceId = $session->dutySession?->device_id;

        return MediaAsset::query()
            ->where('uploaded_by_user_id', $session->guard_user_id)
            ->where('storage_status', 'stored')
            ->whereNotNull('received_at_server')
            ->when($deviceId !== null, fn ($query) => $query->where('device_id', $deviceId))
            ->where(function ($query) use ($start, $end, $receivedEnd) {
                $query->where(function ($q) use ($start, $end) {
                    $q->whereNotNull('captured_at_device');
                    if ($start !== null) $q->where('captured_at_device', '>=', $start);
                    if ($end !== null) $q->where('captured_at_device', '<=', $end);
                })->orWhere(function ($q) use ($start, $receivedEnd) {
                    $q->whereNull('captured_at_device');
                    if ($start !== null) $q->where('received_at_server', '>=', $start);
                    if ($receivedEnd !== null) $q->where('received_at_server', '<=', $receivedEnd);
                });
            })
            ->whereNotIn('id', PatrolEventMedia::query()->select('media_asset_id'))
            ->whereNotIn('id', PatrolFindingMedia::query()->select('media_asset_id'))
            ->orderBy('received_at_server')
            ->get()
            ->map(fn (MediaAsset $asset) => [
                'id' => null,
                'media_role' => null,
                'caption' => null,
                'media_id' => $asset->id,
                'mime_type' => $asset->mime_type,
                'sha256' => $asset->sha256,
                'captured_at_device' => $asset->captured_at_device,
                'latitude' => $asset->latitude,
                'longitude' => $asset->longitude,
                'gps_accuracy_m' => $asset->gps_accuracy_m,
                'download_path' => $asset->download_path,
            ]);
    }

    private function exposeGuard(PatrolSession $session): void
    {
        $session->setRelation('guard', $session->guardUser)->unsetRelation('guardUser');
    }

    /**
     * Explicit allowlist: never serialize embeddings, templates, or scores.
     */
    private function faceVerificationPayload(FaceVerification $verification): FaceVerification
    {
        return $verification->setVisible([
            'id', 'result', 'liveness_result', 'model_version',
            'review_status', 'review_note', 'performed_at_device', 'patrol_event_id',
        ]);
    }
}
