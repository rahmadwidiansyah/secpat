<?php

namespace App\Services\Mobile;

use App\Exceptions\ApiException;
use App\Models\Device;
use App\Models\DutySession;
use App\Models\FaceVerification;
use App\Models\PatrolEvent;
use App\Models\PatrolSession;
use App\Models\User;
use App\Support\AuditLogger;

class FaceVerificationService
{
    public const RESULTS = ['passed', 'failed', 'manual_review', 'unavailable'];

    public const LIVENESS = ['passed', 'failed', 'inconclusive', 'not_checked'];

    public function __construct(private readonly SyncChangeRecorder $changes) {}

    /**
     * @param  array<string, mixed>  $data
     */
    public function record(User $guard, Device $device, array $data): FaceVerification
    {
        $result = $data['result'];

        if (! in_array($result, self::RESULTS, true)) {
            throw new ApiException('INVALID_RESULT', 422);
        }

        $liveness = $data['liveness_result'] ?? null;
        if ($liveness !== null && ! in_array($liveness, self::LIVENESS, true)) {
            throw new ApiException('INVALID_LIVENESS_RESULT', 422);
        }

        $dutyId = $data['duty_session_id'] ?? null;
        if ($dutyId !== null) {
            $duty = DutySession::find($dutyId);
            if ($duty === null || $duty->guard_user_id !== $guard->id) {
                throw new ApiException('DUTY_SESSION_NOT_OWNED', 422);
            }
        }

        $patrolId = $data['patrol_session_id'] ?? null;
        if ($patrolId !== null) {
            $patrol = PatrolSession::find($patrolId);
            if ($patrol === null || $patrol->guard_user_id !== $guard->id) {
                throw new ApiException('PATROL_SESSION_NOT_OWNED', 422);
            }
        }

        $eventId = $data['patrol_event_id'] ?? null;
        if ($eventId !== null) {
            $event = PatrolEvent::find($eventId);
            if ($event === null || $event->actor_user_id !== $guard->id) {
                throw new ApiException('PATROL_EVENT_NOT_OWNED', 422);
            }
        }

        $reviewStatus = in_array($result, ['manual_review', 'unavailable'], true) ? 'pending' : 'not_required';

        $fv = FaceVerification::create([
            'guard_user_id' => $guard->id,
            'device_id' => $device->id,
            'duty_session_id' => $dutyId,
            'patrol_session_id' => $patrolId,
            'patrol_event_id' => $eventId,
            'purpose' => $data['purpose'],
            'result' => $result,
            'liveness_result' => $liveness,
            'model_version' => $data['model_version'] ?? null,
            'threshold_profile' => $data['threshold_profile'] ?? null,
            'similarity_score' => $data['similarity_score'] ?? null,
            'performed_at_device' => $data['performed_at_device'] ?? null,
            'received_at_server' => now(),
            'review_status' => $reviewStatus,
        ]);

        // No patrol/incident status change; no embedding; no raw similarity in sync.
        $this->changes->record('face_verification', $fv->id, $this->payload($fv));

        AuditLogger::log('face.verification_recorded', $fv, [], [
            'result' => $result,
            'liveness_result' => $liveness,
            'review_status' => $reviewStatus,
        ], $guard);

        return $fv;
    }

    /**
     * Safe sync payload: no embedding, template, landmark, or raw similarity.
     *
     * @return array<string, mixed>
     */
    public function payload(FaceVerification $fv): array
    {
        return [
            'id' => $fv->id,
            'guard_user_id' => $fv->guard_user_id,
            'device_id' => $fv->device_id,
            'duty_session_id' => $fv->duty_session_id,
            'patrol_session_id' => $fv->patrol_session_id,
            'patrol_event_id' => $fv->patrol_event_id,
            'purpose' => $fv->purpose,
            'result' => $fv->result,
            'liveness_result' => $fv->liveness_result,
            'model_version' => $fv->model_version,
            'threshold_profile' => $fv->threshold_profile,
            'performed_at_device' => $fv->performed_at_device?->toIso8601ZuluString(),
            'received_at_server' => $fv->received_at_server?->toIso8601ZuluString(),
            'review_status' => $fv->review_status,
        ];
    }
}
