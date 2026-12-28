<?php

namespace App\Services\Mobile;

use App\Exceptions\ApiException;
use App\Models\Checkpoint;
use App\Models\CheckpointChecklistItem;
use App\Models\Device;
use App\Models\FaceVerification;
use App\Models\PatrolChecklistResult;
use App\Models\PatrolEvent;
use App\Models\PatrolSession;
use App\Models\PatrolSessionCheckpoint;
use App\Models\SyncReceipt;
use App\Models\User;
use App\Support\AuditLogger;
use App\Support\Geo\Coordinates;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;

class EventIngestionService
{
    public function __construct(
        private readonly SyncChangeRecorder $changes,
        private readonly PatrolSessionService $patrolSessions,
        private readonly PatrolFindingService $findings,
    ) {}

    /**
     * Ingest a single client event for a patrol session.
     *
     * @param  array<string, mixed>  $data
     * @return array{http_status: int, body: array<string, mixed>}
     */
    public function ingest(User $actor, Device $device, PatrolSession $session, array $data): array
    {
        if ($session->guard_user_id !== $actor->id) {
            throw new ApiException('PATROL_SESSION_NOT_OWNED', 403);
        }

        $eventId = $data['event_id'];
        $hash = $this->payloadHash($data);
        $occurredAt = isset($data['occurred_at'])
            ? Carbon::parse($data['occurred_at'])
            : now();

        $receipt = SyncReceipt::query()
            ->where('device_id', $device->id)
            ->where('client_event_uuid', $eventId)
            ->first();

        if ($receipt !== null) {
            if (! hash_equals($receipt->payload_sha256, $hash)) {
                AuditLogger::log('sync.event_payload_mismatch', $session, [], [
                    'event_id' => $eventId,
                    'device_id' => $device->id,
                    'existing_payload_sha256' => $receipt->payload_sha256,
                    'incoming_payload_sha256' => $hash,
                ], $actor);

                return $this->rejected(
                    'EVENT_ID_PAYLOAD_MISMATCH',
                    409,
                    PatrolEvent::find($eventId),
                );
            }

            $existing = PatrolEvent::find($eventId);

            return [
                'http_status' => 200,
                'body' => [
                    'data' => [
                        'status' => 'duplicate',
                        'event_id' => $eventId,
                        'server_event_id' => $existing?->id,
                        'validation_status' => $existing?->validation_status,
                        'validation_reason' => $existing?->validation_reason,
                        'received_at' => $existing?->received_at_server?->toIso8601ZuluString(),
                    ],
                ],
            ];
        }

        // Only a genuinely new event needs an in-progress session; a retry of
        // an accepted event is answered as duplicate above.
        if ($session->status !== 'in_progress') {
            throw new ApiException('PATROL_SESSION_NOT_IN_PROGRESS', 422);
        }

        $sequence = $data['local_sequence'] ?? null;
        if ($sequence !== null) {
            $sequenceReceipt = SyncReceipt::query()
                ->where('device_id', $device->id)
                ->where('local_sequence', $sequence)
                ->first();

            if ($sequenceReceipt !== null && $sequenceReceipt->client_event_uuid !== $eventId) {
                return $this->rejected('INVALID_SEQUENCE', 422, null);
            }
        }

        if (in_array($data['event_type'], ['face.verification_completed', 'face.verification_failed'], true)) {
            return $this->faceVerification($actor, $device, $session, $data, $occurredAt, $hash);
        }

        $checkpointId = $data['data']['checkpoint_id']
            ?? $data['context']['checkpoint_id']
            ?? null;

        $sessionCheckpoint = $checkpointId === null
            ? null
            : PatrolSessionCheckpoint::query()
                ->where('patrol_session_id', $session->id)
                ->where('checkpoint_id', $checkpointId)
                ->first();

        if ($sessionCheckpoint === null) {
            $event = $this->persistEvent($actor, $device, $session, $data, [
                'checkpoint_id' => $checkpointId,
                'validation_status' => 'rejected',
                'validation_reason' => 'CHECKPOINT_NOT_IN_SESSION',
                'occurred_at' => $occurredAt,
                'hash' => $hash,
            ]);

            $this->persistReceipt($device, $eventId, $data, 'rejected', $hash);

            return $this->rejected('CHECKPOINT_NOT_IN_SESSION', 422, $event);
        }

        return match ($data['event_type']) {
            'patrol.checkpoint_scanned' => $this->scan($actor, $device, $session, $sessionCheckpoint, $data, $occurredAt, $hash),
            'patrol.checkpoint_skipped' => $this->skip($actor, $device, $session, $sessionCheckpoint, $data, $occurredAt, $hash),
            'checklist.submitted' => $this->checklist($actor, $device, $session, $sessionCheckpoint, $data, $occurredAt, $hash),
            default => (function () use ($actor, $device, $session, $sessionCheckpoint, $data, $occurredAt, $hash) {
                $event = $this->persistEvent($actor, $device, $session, $data, [
                    'session_checkpoint_id' => $sessionCheckpoint->id,
                    'checkpoint_id' => $sessionCheckpoint->checkpoint_id,
                    'validation_status' => 'rejected',
                    'validation_reason' => 'UNSUPPORTED_EVENT_TYPE',
                    'occurred_at' => $occurredAt,
                    'hash' => $hash,
                ]);
                $this->persistReceipt($device, $data['event_id'], $data, 'rejected', $hash);

                return $this->rejected('UNSUPPORTED_EVENT_TYPE', 422, $event);
            })(),
        };
    }

    /**
     * Persist verification metadata only. Embeddings and similarity scores are never stored.
     *
     * @param  array<string, mixed>  $data
     * @return array{http_status: int, body: array<string, mixed>}
     */
    private function faceVerification(
        User $actor,
        Device $device,
        PatrolSession $session,
        array $data,
        Carbon $occurredAt,
        string $hash,
    ): array {
        $metadata = $data['data'];
        if ($this->containsForbiddenBiometricData($metadata)) {
            return $this->rejected('BIOMETRIC_PAYLOAD_FORBIDDEN', 422, null);
        }

        $result = $metadata['result'] ?? null;
        $liveness = $metadata['liveness_result'] ?? null;

        if (! in_array($result, ['passed', 'failed', 'manual_review', 'unavailable'], true)
            || ! in_array($liveness, ['passed', 'failed', 'inconclusive', 'not_checked'], true)
            || ($data['event_type'] === 'face.verification_completed' && $result !== 'passed')
            || ($data['event_type'] === 'face.verification_failed' && $result === 'passed')) {
            return $this->rejected('INVALID_FACE_VERIFICATION_RESULT', 422, null);
        }

        $safePayload = [
            'event_id' => $data['event_id'],
            'event_type' => $data['event_type'],
            'schema_version' => $data['schema_version'] ?? 1,
            'local_sequence' => $data['local_sequence'] ?? null,
            'occurred_at' => $data['occurred_at'] ?? $occurredAt->toIso8601String(),
            'context' => ['patrol_session_id' => $session->id],
            'data' => array_intersect_key($metadata, array_flip([
                'purpose', 'result', 'liveness_result', 'model_version',
                'threshold_profile', 'performed_at_device', 'media_id',
            ])),
        ];

        $event = DB::transaction(function () use ($actor, $device, $session, $data, $safePayload, $occurredAt, $hash, $result, $liveness, $metadata) {
            $event = $this->persistEvent($actor, $device, $session, $safePayload, [
                'validation_status' => 'valid',
                'validation_reason' => null,
                'occurred_at' => $occurredAt,
                'hash' => $hash,
            ]);
            $verification = FaceVerification::create([
                'guard_user_id' => $actor->id,
                'device_id' => $device->id,
                'duty_session_id' => $session->duty_session_id,
                'patrol_session_id' => $session->id,
                'patrol_event_id' => $event->id,
                'purpose' => $metadata['purpose'] ?? 'random_selfie',
                'result' => $result,
                'liveness_result' => $liveness,
                'model_version' => $metadata['model_version'] ?? null,
                'threshold_profile' => $metadata['threshold_profile'] ?? null,
                'performed_at_device' => $metadata['performed_at_device'] ?? $occurredAt,
                'received_at_server' => now(),
                'review_status' => in_array($result, ['failed', 'manual_review', 'unavailable'], true)
                    ? 'pending'
                    : 'not_required',
            ]);
            $this->persistReceipt($device, $data['event_id'], $data, 'accepted', $hash);
            $this->changes->record('face_verification', $verification->id, [
                'id' => $verification->id,
                'guard_user_id' => $actor->id,
                'patrol_session_id' => $session->id,
                'patrol_event_id' => $event->id,
                'purpose' => $verification->purpose,
                'result' => $verification->result,
                'liveness_result' => $verification->liveness_result,
                'review_status' => $verification->review_status,
                'received_at_server' => $verification->received_at_server?->toIso8601ZuluString(),
            ]);

            return $event;
        });

        return $this->accepted($event);
    }

    /**
     * @param  array<string, mixed>  $value
     */
    private function containsForbiddenBiometricData(array $value): bool
    {
        $forbidden = ['embedding', 'face_embedding', 'landmarks', 'similarity_score', 'template'];

        foreach ($value as $key => $item) {
            if (in_array(strtolower((string) $key), $forbidden, true)) {
                return true;
            }

            if (is_array($item) && $this->containsForbiddenBiometricData($item)) {
                return true;
            }
        }

        return false;
    }

    /**
     * @param  array<string, mixed>  $data
     * @return array{http_status: int, body: array<string, mixed>}
     */
    private function scan(
        User $actor,
        Device $device,
        PatrolSession $session,
        PatrolSessionCheckpoint $sessionCheckpoint,
        array $data,
        Carbon $occurredAt,
        string $hash,
    ): array {
        if ($session->sequence_mode_snapshot === 'fixed') {
            $violatesOrder = PatrolSessionCheckpoint::query()
                ->where('patrol_session_id', $session->id)
                ->where('is_required', true)
                ->whereNotNull('planned_order')
                ->where('planned_order', '<', $sessionCheckpoint->planned_order)
                ->where('status', 'pending')
                ->exists();

            if ($violatesOrder) {
                $event = $this->persistEvent($actor, $device, $session, $data, [
                    'session_checkpoint_id' => $sessionCheckpoint->id,
                    'checkpoint_id' => $sessionCheckpoint->checkpoint_id,
                    'validation_status' => 'rejected',
                    'validation_reason' => 'FIXED_ROUTE_ORDER_VIOLATION',
                    'occurred_at' => $occurredAt,
                    'hash' => $hash,
                ]);

                $this->persistReceipt($device, $data['event_id'], $data, 'rejected', $hash);

                return $this->rejected('FIXED_ROUTE_ORDER_VIOLATION', 422, $event);
            }
        }

        $checkpoint = Checkpoint::find($sessionCheckpoint->checkpoint_id);
        $gps = is_array($data['data']['gps'] ?? null) ? $data['data']['gps'] : [];
        $hasFix = isset($gps['latitude'], $gps['longitude']);
        $integrityReason = null;
        $warningReason = null;

        if ($checkpoint?->gps_required && ! $hasFix) {
            $integrityReason = 'GPS_REQUIRED';
        } elseif ($hasFix && $checkpoint?->gps_radius_m !== null
            && $checkpoint->latitude !== null && $checkpoint->longitude !== null) {
            $distance = Coordinates::haversineMeters(
                (float) $gps['latitude'],
                (float) $gps['longitude'],
                (float) $checkpoint->latitude,
                (float) $checkpoint->longitude,
            );
            // Akurasi perangkat dibatasi 30 m agar fix buruk tidak menghukum satpam.
            $tolerance = min((float) ($gps['accuracy_meters'] ?? 0), 30.0);
            if ($distance > (float) $checkpoint->gps_radius_m + $tolerance) {
                $integrityReason = 'OUTSIDE_GEOFENCE';
            }
        } elseif (! $hasFix) {
            $warningReason = 'GPS_NOT_CAPTURED';
        }

        if ($integrityReason === null && $sessionCheckpoint->minimum_dwell_seconds > 0) {
            $claimedDwell = (int) ($data['data']['dwell_seconds'] ?? 0);
            if ($claimedDwell < $sessionCheckpoint->minimum_dwell_seconds) {
                $integrityReason = 'MINIMUM_DWELL_NOT_MET';
            }
        }

        if ($integrityReason !== null) {
            $event = $this->persistEvent($actor, $device, $session, $data, [
                'session_checkpoint_id' => $sessionCheckpoint->id,
                'checkpoint_id' => $sessionCheckpoint->checkpoint_id,
                'validation_status' => 'rejected',
                'validation_reason' => $integrityReason,
                'occurred_at' => $occurredAt,
                'hash' => $hash,
            ]);

            $this->persistReceipt($device, $data['event_id'], $data, 'rejected', $hash);

            return $this->rejected($integrityReason, 422, $event);
        }

        $revisited = $sessionCheckpoint->visit_count > 0 || $sessionCheckpoint->status === 'visited';
        $result = DB::transaction(function () use ($actor, $device, $session, $sessionCheckpoint, $data, $occurredAt, $hash, $revisited, $warningReason) {
            $sessionCheckpoint->forceFill([
                'status' => 'visited',
                'visited_at_device' => $sessionCheckpoint->visited_at_device ?? $occurredAt,
                'visit_count' => $sessionCheckpoint->visit_count + 1,
            ])->save();

            $validationReason = $revisited ? 'CHECKPOINT_REVISITED' : $warningReason;
            $validationStatus = $validationReason !== null ? 'warning' : 'valid';

            $event = $this->persistEvent($actor, $device, $session, $data, [
                'session_checkpoint_id' => $sessionCheckpoint->id,
                'checkpoint_id' => $sessionCheckpoint->checkpoint_id,
                'validation_status' => $validationStatus,
                'validation_reason' => $validationReason,
                'occurred_at' => $occurredAt,
                'hash' => $hash,
            ]);

            $this->persistReceipt($device, $data['event_id'], $data, 'accepted', $hash);

            return ['event' => $event, 'cursor' => $this->recordSessionChange($session)];
        });

        return $this->accepted($result['event'], $result['cursor']);
    }

    /**
     * @param  array<string, mixed>  $data
     * @return array{http_status: int, body: array<string, mixed>}
     */
    private function skip(
        User $actor,
        Device $device,
        PatrolSession $session,
        PatrolSessionCheckpoint $sessionCheckpoint,
        array $data,
        Carbon $occurredAt,
        string $hash,
    ): array {
        $result = DB::transaction(function () use ($actor, $device, $session, $sessionCheckpoint, $data, $occurredAt, $hash) {
            if ($sessionCheckpoint->status === 'pending') {
                $sessionCheckpoint->forceFill(['status' => 'skipped'])->save();
            }

            $event = $this->persistEvent($actor, $device, $session, $data, [
                'session_checkpoint_id' => $sessionCheckpoint->id,
                'checkpoint_id' => $sessionCheckpoint->checkpoint_id,
                'validation_status' => 'valid',
                'occurred_at' => $occurredAt,
                'hash' => $hash,
            ]);

            $this->persistReceipt($device, $data['event_id'], $data, 'accepted', $hash);

            return ['event' => $event, 'cursor' => $this->recordSessionChange($session)];
        });

        AuditLogger::log('patrol.checkpoint_skipped', $session, [], [
            'checkpoint_id' => $sessionCheckpoint->checkpoint_id,
            'reason' => $data['data']['reason'] ?? null,
        ], $actor);

        return $this->accepted($result['event'], $result['cursor']);
    }

    /**
     * @param  array<string, mixed>  $data
     * @return array{http_status: int, body: array<string, mixed>}
     */
    private function checklist(
        User $actor,
        Device $device,
        PatrolSession $session,
        PatrolSessionCheckpoint $sessionCheckpoint,
        array $data,
        Carbon $occurredAt,
        string $hash,
    ): array {
        $result = DB::transaction(function () use ($actor, $device, $session, $sessionCheckpoint, $data, $occurredAt, $hash) {
            $results = $data['data']['results'] ?? [];
            $gps = is_array($data['data']['gps'] ?? null) ? $data['data']['gps'] : [];

            foreach ($results as $result) {
                $item = CheckpointChecklistItem::query()
                    ->where('checkpoint_id', $sessionCheckpoint->checkpoint_id)
                    ->where('item_key', $result['item_key'])
                    ->first();

                $checklistResult = PatrolChecklistResult::updateOrCreate(
                    [
                        'session_checkpoint_id' => $sessionCheckpoint->id,
                        'checklist_item_id' => $item?->id,
                    ],
                    [
                        'item_key_snapshot' => $result['item_key'],
                        'label_snapshot' => $item?->label ?? ($result['label'] ?? $result['item_key']),
                        'result' => $result['result'],
                        'note' => $result['note'] ?? null,
                        'checked_at_device' => $occurredAt,
                    ],
                );

                if (($result['result'] ?? null) === 'fail') {
                    $this->findings->createFromChecklistFail(
                        $actor,
                        $device,
                        $session,
                        $sessionCheckpoint,
                        $checklistResult,
                        $result,
                        $occurredAt,
                        $gps,
                    );
                }
            }

            $event = $this->persistEvent($actor, $device, $session, $data, [
                'session_checkpoint_id' => $sessionCheckpoint->id,
                'checkpoint_id' => $sessionCheckpoint->checkpoint_id,
                'validation_status' => 'valid',
                'occurred_at' => $occurredAt,
                'hash' => $hash,
            ]);

            $this->persistReceipt($device, $data['event_id'], $data, 'accepted', $hash);

            return ['event' => $event, 'cursor' => $this->recordSessionChange($session)];
        });

        return $this->accepted($result['event'], $result['cursor']);
    }

    /**
     * @param  array<string, mixed>  $data
     * @param  array<string, mixed>  $attributes
     */
    private function persistEvent(User $actor, Device $device, PatrolSession $session, array $data, array $attributes): PatrolEvent
    {
        $event = new PatrolEvent([
            'patrol_session_id' => $session->id,
            'duty_session_id' => $session->duty_session_id,
            'session_checkpoint_id' => $attributes['session_checkpoint_id'] ?? null,
            'checkpoint_id' => $attributes['checkpoint_id'] ?? null,
            'actor_user_id' => $actor->id,
            'device_id' => $device->id,
            'local_sequence' => $data['local_sequence'] ?? null,
            'event_type' => $data['event_type'],
            'validation_status' => $attributes['validation_status'],
            'validation_reason' => $attributes['validation_reason'] ?? null,
            'schema_version' => $data['schema_version'] ?? 1,
            'occurred_at_device' => $attributes['occurred_at'],
            'received_at_server' => now(),
            'latitude' => $data['data']['gps']['latitude'] ?? null,
            'longitude' => $data['data']['gps']['longitude'] ?? null,
            'gps_accuracy_m' => $data['data']['gps']['accuracy_meters'] ?? null,
            'payload' => $data,
            'payload_hash' => $attributes['hash'],
        ]);

        $event->id = $data['event_id'];
        $event->save();

        return $event;
    }

    /**
     * @param  array<string, mixed>  $data
     */
    private function persistReceipt(Device $device, string $eventId, array $data, string $resultCode, string $hash): void
    {
        SyncReceipt::create([
            'device_id' => $device->id,
            'client_event_uuid' => $eventId,
            'local_sequence' => $data['local_sequence'] ?? null,
            'entity_type' => $data['event_type'],
            'result_code' => $resultCode,
            'payload_sha256' => $hash,
            'received_at' => now(),
        ]);
    }

    /**
     * @return array{http_status: int, body: array<string, mixed>}
     */
    private function accepted(PatrolEvent $event, ?int $changeCursor = null): array
    {
        return [
            'http_status' => 201,
            'body' => [
                'data' => [
                    'status' => 'accepted',
                    'event_id' => $event->id,
                    'server_event_id' => $event->id,
                    'validation_status' => $event->validation_status,
                    'validation_reason' => $event->validation_reason,
                    'received_at' => $event->received_at_server?->toIso8601ZuluString(),
                    'server_change_id' => $changeCursor,
                ],
            ],
        ];
    }

    private function recordSessionChange(PatrolSession $session): int
    {
        return $this->changes->record(
            'patrol_session',
            $session->id,
            $this->patrolSessions->payload($session->fresh('sessionCheckpoints')),
        );
    }

    /**
     * @return array{http_status: int, body: array<string, mixed>}
     */
    private function rejected(string $code, int $status, ?PatrolEvent $event): array
    {
        return [
            'http_status' => $status,
            'body' => [
                'data' => [
                    'status' => 'rejected',
                    'event_id' => $event?->id,
                    'error_code' => $code,
                    'validation_status' => $event?->validation_status,
                    'validation_reason' => $event?->validation_reason,
                ],
            ],
        ];
    }

    /**
     * @param  array<string, mixed>  $data
     */
    private function payloadHash(array $data): string
    {
        if (isset($data['payload_hash']) && is_string($data['payload_hash']) && strlen($data['payload_hash']) === 64) {
            return $data['payload_hash'];
        }

        return hash('sha256', json_encode($data, JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE));
    }
}
