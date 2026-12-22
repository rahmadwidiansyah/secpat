<?php

namespace App\Services\Mobile;

use App\Exceptions\ApiException;
use App\Models\Checkpoint;
use App\Models\Device;
use App\Models\MediaAsset;
use App\Models\PatrolChecklistResult;
use App\Models\PatrolFinding;
use App\Models\PatrolFindingMedia;
use App\Models\PatrolSession;
use App\Models\PatrolSessionCheckpoint;
use App\Models\User;
use App\Support\AuditLogger;
use Illuminate\Database\QueryException;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

class PatrolFindingService
{
    public const URGENCIES = ['low', 'medium', 'high', 'urgent'];

    public const HANDLING_STATUSES = ['open', 'resolved'];

    public function __construct(
        private readonly SyncChangeRecorder $changes,
        private readonly IncidentService $incidents,
    ) {}

    /**
     * @param  array<string, mixed>  $data
     * @return array{finding: PatrolFinding, created: bool}
     */
    public function createForPatrol(User $actor, Device $device, PatrolSession $session, array $data): array
    {
        if ($session->guard_user_id !== $actor->id) {
            throw new ApiException('PATROL_SESSION_NOT_OWNED', 403);
        }

        // A retry of an already stored finding must stay idempotent even if
        // the patrol has finished meanwhile (the first response was lost).
        $retryClientId = $data['finding_id'] ?? null;
        if (is_string($retryClientId) && $retryClientId !== '') {
            $existing = PatrolFinding::query()
                ->where('client_finding_uuid', $retryClientId)
                ->first();

            if ($existing !== null) {
                if ($existing->patrol_session_id !== $session->id
                    || $existing->guard_user_id !== $session->guard_user_id) {
                    throw new ApiException('FINDING_ID_CONFLICT', 409);
                }

                return ['finding' => $existing, 'created' => false];
            }
        }

        if ($session->status !== 'in_progress') {
            throw new ApiException('PATROL_SESSION_NOT_IN_PROGRESS', 422);
        }

        $normalized = $this->normalizeData($data);

        $sessionCheckpoint = null;
        $checkpointId = $data['checkpoint_id'] ?? null;
        if ($checkpointId !== null && $checkpointId !== '') {
            $sessionCheckpoint = PatrolSessionCheckpoint::query()
                ->where('patrol_session_id', $session->id)
                ->where('checkpoint_id', $checkpointId)
                ->first();

            if ($sessionCheckpoint === null) {
                throw new ApiException('CHECKPOINT_NOT_IN_SESSION', 422);
            }
        }

        $links = $this->resolveMediaLinks(
            $session->guard_user_id,
            $data['photo_media_ids'] ?? [],
            $data['resolution_photo_media_ids'] ?? [],
        );

        $clientId = $this->resolveClientId($data['finding_id'] ?? null);

        $attributes = [
            'client_finding_uuid' => $clientId,
            'patrol_session_id' => $session->id,
            'duty_session_id' => $session->duty_session_id,
            'session_checkpoint_id' => $sessionCheckpoint?->id,
            'checkpoint_id' => $sessionCheckpoint?->checkpoint_id,
            'patrol_checklist_result_id' => null,
            'guard_user_id' => $session->guard_user_id,
            'device_id' => $device->id,
            'incident_id' => null,
            'source' => 'manual',
            'checklist_item_key' => null,
            'note' => $normalized['note'],
            'urgency' => $normalized['urgency'],
            'handling_status' => $normalized['handling_status'],
            'resolution_note' => $normalized['resolution_note'],
            'resolved_at' => $normalized['resolved_at'],
            'occurred_at_device' => $normalized['occurred_at_device'],
            'latitude' => $data['latitude'] ?? null,
            'longitude' => $data['longitude'] ?? null,
            'gps_accuracy_m' => $data['gps_accuracy_m'] ?? null,
        ];

        $result = $this->persistIdempotent($session, $attributes, $links, $clientId, $data);

        if ($result['created']) {
            AuditLogger::log('patrol.finding_recorded', $result['finding'], [], [
                'source' => 'manual',
                'urgency' => $result['finding']->urgency,
                'handling_status' => $result['finding']->handling_status,
            ], $actor);
        }

        return $result;
    }

    /**
     * @param  array<string, mixed>  $data
     * @param  array<string, mixed>  $gps
     * @return array{finding: PatrolFinding, created: bool}
     */
    public function createFromChecklistFail(
        User $actor,
        Device $device,
        PatrolSession $session,
        PatrolSessionCheckpoint $sessionCheckpoint,
        PatrolChecklistResult $checklistResult,
        array $data,
        Carbon $occurredAt,
        array $gps = [],
    ): array {
        if ($session->guard_user_id !== $actor->id) {
            throw new ApiException('PATROL_SESSION_NOT_OWNED', 403);
        }

        $normalized = $this->normalizeData($data, $occurredAt);

        $links = $this->resolveMediaLinks(
            $session->guard_user_id,
            $data['photo_media_ids'] ?? [],
            $data['resolution_photo_media_ids'] ?? [],
        );

        $clientId = $this->resolveClientId($data['finding_id'] ?? null);

        $attributes = [
            'client_finding_uuid' => $clientId,
            'patrol_session_id' => $session->id,
            'duty_session_id' => $session->duty_session_id,
            'session_checkpoint_id' => $sessionCheckpoint->id,
            'checkpoint_id' => $sessionCheckpoint->checkpoint_id,
            'patrol_checklist_result_id' => $checklistResult->id,
            'guard_user_id' => $session->guard_user_id,
            'device_id' => $device->id,
            'incident_id' => null,
            'source' => 'checklist',
            'checklist_item_key' => $data['item_key'] ?? $checklistResult->item_key_snapshot,
            'note' => $normalized['note'],
            'urgency' => $normalized['urgency'],
            'handling_status' => $normalized['handling_status'],
            'resolution_note' => $normalized['resolution_note'],
            'resolved_at' => $normalized['resolved_at'],
            'occurred_at_device' => $normalized['occurred_at_device'],
            'latitude' => $gps['latitude'] ?? null,
            'longitude' => $gps['longitude'] ?? null,
            'gps_accuracy_m' => $gps['accuracy_meters'] ?? null,
        ];

        return $this->persistIdempotent($session, $attributes, $links, $clientId, $data);
    }

    /**
     * @return array{finding: PatrolFinding, incident: \App\Models\Incident}
     */
    public function promoteToIncident(User $actor, PatrolSession $session, PatrolFinding $finding): array
    {
        if (! $actor->isSupervisor()) {
            throw new ApiException('FORBIDDEN', 403);
        }

        $result = DB::transaction(function () use ($actor, $session, $finding): array {
            $locked = PatrolFinding::query()
                ->whereKey($finding->id)
                ->lockForUpdate()
                ->first();

            if ($locked === null || $locked->patrol_session_id !== $session->id) {
                throw new ApiException('FINDING_NOT_FOUND', 404);
            }

            if ($locked->handling_status !== 'open') {
                throw new ApiException('FINDING_NOT_OPEN', 422);
            }

            if ($locked->incident_id !== null) {
                throw new ApiException('FINDING_ALREADY_PROMOTED', 422);
            }

            $checkpoint = $locked->checkpoint_id !== null
                ? Checkpoint::query()->with('zone')->find($locked->checkpoint_id)
                : null;

            $mediaIds = PatrolFindingMedia::query()
                ->where('patrol_finding_id', $locked->id)
                ->orderBy('created_at')
                ->pluck('media_asset_id')
                ->all();

            $occurredAt = $locked->occurred_at_device ?? now();

            $incident = $this->incidents->create(
                User::findOrFail($locked->guard_user_id),
                [
                    'title' => Str::limit('Temuan patroli: '.$locked->note, 180),
                    'description' => $locked->note,
                    'priority' => $locked->urgency,
                    'duty_session_id' => $locked->duty_session_id,
                    'patrol_session_id' => $locked->patrol_session_id,
                    'building_id' => $checkpoint?->zone?->building_id,
                    'zone_id' => $checkpoint?->zone_id,
                    'checkpoint_id' => $locked->checkpoint_id,
                    'room_id' => $checkpoint?->room_id,
                    'occurred_at_device' => $occurredAt,
                    'reported_at_device' => $occurredAt,
                    'latitude' => $locked->latitude ?? $checkpoint?->latitude,
                    'longitude' => $locked->longitude ?? $checkpoint?->longitude,
                    'gps_accuracy_m' => $locked->gps_accuracy_m,
                    'media_ids' => $mediaIds,
                ],
                $actor,
            );

            $locked->forceFill(['incident_id' => $incident->id])->save();

            $this->recordFindingChange($locked->fresh());

            AuditLogger::log('patrol.finding_promoted', $locked, ['incident_id' => null], [
                'incident_id' => $incident->id,
                'report_number' => $incident->report_number,
            ], $actor);

            return ['finding' => $locked, 'incident' => $incident];
        });

        return [
            'finding' => $result['finding']->fresh(),
            'incident' => $result['incident'],
        ];
    }

    /**
     * @return array<string, mixed>
     */
    public function payload(PatrolFinding $finding): array
    {
        $finding->loadMissing([
            'media.mediaAsset',
            'sessionCheckpoint',
            'checkpoint',
            'incident',
        ]);

        $sessionCheckpoint = $finding->sessionCheckpoint;
        $checkpoint = $finding->checkpoint;
        $checkpointContext = null;
        $checkpointName = null;
        $zoneName = null;
        $buildingName = null;

        if ($sessionCheckpoint !== null) {
            $checkpointName = $sessionCheckpoint->checkpoint_name_snapshot;
            $zoneName = $sessionCheckpoint->zone_name_snapshot;
            $buildingName = $sessionCheckpoint->building_name_snapshot;
            $checkpointContext = [
                'id' => $sessionCheckpoint->checkpoint_id,
                'session_checkpoint_id' => $sessionCheckpoint->id,
                'code' => $sessionCheckpoint->checkpoint_code_snapshot,
                'name' => $sessionCheckpoint->checkpoint_name_snapshot,
                'zone_name' => $sessionCheckpoint->zone_name_snapshot,
                'building_name' => $sessionCheckpoint->building_name_snapshot,
            ];
        } elseif ($checkpoint !== null) {
            $checkpointName = $checkpoint->name;
            $checkpointContext = [
                'id' => $checkpoint->id,
                'session_checkpoint_id' => null,
                'code' => $checkpoint->code,
                'name' => $checkpoint->name,
                'zone_name' => null,
                'building_name' => null,
            ];
        }

        $photos = $finding->media->map(function (PatrolFindingMedia $media): array {
            $asset = $media->mediaAsset;

            return [
                'id' => $media->id,
                'media_role' => $media->media_role,
                'caption' => $media->caption,
                'media_id' => $asset?->id,
                'mime_type' => $asset?->mime_type,
                'sha256' => $asset?->sha256,
                'captured_at_device' => $asset?->captured_at_device?->toIso8601ZuluString(),
                'latitude' => $asset?->latitude,
                'longitude' => $asset?->longitude,
                'gps_accuracy_m' => $asset?->gps_accuracy_m,
                'download_path' => $asset?->download_path,
            ];
        })->values()->all();

        $incident = $finding->incident;

        return [
            'id' => $finding->id,
            'client_finding_uuid' => $finding->client_finding_uuid,
            'patrol_session_id' => $finding->patrol_session_id,
            'duty_session_id' => $finding->duty_session_id,
            'source' => $finding->source,
            'checklist_item_key' => $finding->checklist_item_key,
            'checkpoint_id' => $finding->checkpoint_id,
            'session_checkpoint_id' => $finding->session_checkpoint_id,
            'checkpoint_name' => $checkpointName,
            'zone_name' => $zoneName,
            'building_name' => $buildingName,
            'checkpoint' => $checkpointContext,
            'note' => $finding->note,
            'urgency' => $finding->urgency,
            'handling_status' => $finding->handling_status,
            'resolution_note' => $finding->resolution_note,
            'resolved_at' => $finding->resolved_at?->toIso8601ZuluString(),
            'occurred_at_device' => $finding->occurred_at_device?->toIso8601ZuluString(),
            'latitude' => $finding->latitude,
            'longitude' => $finding->longitude,
            'gps_accuracy_m' => $finding->gps_accuracy_m,
            'photo_count' => count($photos),
            'photos' => $photos,
            'can_promote' => $finding->handling_status === 'open' && $finding->incident_id === null,
            'incident' => $incident === null ? null : [
                'id' => $incident->id,
                'report_number' => $incident->report_number,
                'title' => $incident->title,
                'status' => $incident->status,
            ],
        ];
    }

    /**
     * @param  array<string, mixed>  $data
     * @return array{note: string, urgency: string, handling_status: string, resolution_note: ?string, resolved_at: ?Carbon, occurred_at_device: ?Carbon}
     */
    private function normalizeData(array $data, ?Carbon $occurredAt = null): array
    {
        $note = trim((string) ($data['note'] ?? ''));
        if ($note === '') {
            throw new ApiException('FINDING_NOTE_REQUIRED', 422);
        }

        $urgency = isset($data['urgency']) ? (string) $data['urgency'] : '';
        if ($urgency === '') {
            throw new ApiException('FINDING_URGENCY_REQUIRED', 422);
        }

        if (! in_array($urgency, self::URGENCIES, true)) {
            throw new ApiException('FINDING_URGENCY_INVALID', 422);
        }

        $handlingStatus = isset($data['handling_status']) && $data['handling_status'] !== ''
            ? (string) $data['handling_status']
            : 'open';

        if (! in_array($handlingStatus, self::HANDLING_STATUSES, true)) {
            throw new ApiException('FINDING_HANDLING_STATUS_INVALID', 422);
        }

        if ($occurredAt === null && ! empty($data['occurred_at_device'])) {
            $occurredAt = Carbon::parse($data['occurred_at_device']);
        }

        $resolutionNote = trim((string) ($data['resolution_note'] ?? ''));
        $resolutionPhotos = $data['resolution_photo_media_ids'] ?? [];

        if ($handlingStatus === 'resolved') {
            if ($resolutionNote === '') {
                throw new ApiException('RESOLUTION_NOTE_REQUIRED', 422);
            }

            $resolvedAt = $occurredAt?->copy() ?? now();
        } else {
            if ($resolutionNote !== '') {
                throw new ApiException('RESOLUTION_NOTE_NOT_ALLOWED', 422);
            }

            if (is_array($resolutionPhotos) && $resolutionPhotos !== []) {
                throw new ApiException('RESOLUTION_PHOTO_NOT_ALLOWED', 422);
            }

            $resolutionNote = null;
            $resolvedAt = null;
        }

        return [
            'note' => $note,
            'urgency' => $urgency,
            'handling_status' => $handlingStatus,
            'resolution_note' => $resolutionNote === '' ? null : $resolutionNote,
            'resolved_at' => $resolvedAt,
            'occurred_at_device' => $occurredAt,
        ];
    }

    /**
     * @param  array<int, mixed>  $photoIds
     * @param  array<int, mixed>  $resolutionPhotoIds
     * @return array<int, array{media_asset_id: string, media_role: string, caption: ?string}>
     */
    private function resolveMediaLinks(string $guardUserId, array $photoIds, array $resolutionPhotoIds): array
    {
        $links = [];
        $seen = [];

        $roles = [
            ['finding_photo', $photoIds],
            ['finding_resolution_photo', $resolutionPhotoIds],
        ];

        foreach ($roles as [$role, $ids]) {
            foreach ($ids as $mediaId) {
                if (! is_string($mediaId) || isset($seen[$mediaId])) {
                    continue;
                }

                $asset = MediaAsset::find($mediaId);
                if ($asset === null) {
                    throw new ApiException('FINDING_MEDIA_NOT_FOUND', 404);
                }

                if ($asset->uploaded_by_user_id !== $guardUserId) {
                    throw new ApiException('FINDING_MEDIA_FORBIDDEN', 403);
                }

                if ($asset->storage_status !== 'stored') {
                    throw new ApiException('FINDING_MEDIA_NOT_STORED', 422);
                }

                $seen[$mediaId] = true;
                $links[] = [
                    'media_asset_id' => $asset->id,
                    'media_role' => $role,
                    'caption' => null,
                ];
            }
        }

        return $links;
    }

    private function resolveClientId(mixed $value): string
    {
        if ($value === null || $value === '') {
            return (string) Str::uuid();
        }

        if (! is_string($value) || ! Str::isUuid($value)) {
            throw new ApiException('INVALID_FINDING_ID', 422);
        }

        return $value;
    }

    /**
     * @param  array<string, mixed>  $attributes
     * @param  array<int, array{media_asset_id: string, media_role: string, caption: ?string}>  $links
     * @param  array<string, mixed>  $sourceData
     * @return array{finding: PatrolFinding, created: bool}
     */
    private function persistIdempotent(
        PatrolSession $session,
        array $attributes,
        array $links,
        string $clientId,
        array $sourceData,
    ): array {
        $existing = PatrolFinding::query()
            ->where('client_finding_uuid', $clientId)
            ->first();

        if ($existing !== null) {
            if ($existing->patrol_session_id !== $session->id
                || $existing->guard_user_id !== $session->guard_user_id) {
                throw new ApiException('FINDING_ID_CONFLICT', 409);
            }

            return ['finding' => $existing, 'created' => false];
        }

        try {
            $finding = DB::transaction(function () use ($attributes, $links): PatrolFinding {
                $finding = PatrolFinding::create($attributes);

                foreach ($links as $link) {
                    PatrolFindingMedia::create([
                        'patrol_finding_id' => $finding->id,
                        'media_asset_id' => $link['media_asset_id'],
                        'media_role' => $link['media_role'],
                        'caption' => $link['caption'],
                    ]);
                }

                $this->recordFindingChange($finding);

                return $finding;
            });

            return ['finding' => $finding->fresh(), 'created' => true];
        } catch (QueryException $e) {
            if ($e->getCode() === '23505') {
                $existing = PatrolFinding::query()
                    ->where('client_finding_uuid', $clientId)
                    ->first();

                if ($existing !== null) {
                    if ($existing->patrol_session_id !== $session->id
                        || $existing->guard_user_id !== $session->guard_user_id) {
                        throw new ApiException('FINDING_ID_CONFLICT', 409);
                    }

                    return ['finding' => $existing, 'created' => false];
                }
            }

            throw $e;
        }
    }

    private function recordFindingChange(PatrolFinding $finding): void
    {
        $finding->loadMissing('media');

        $this->changes->record('patrol_finding', $finding->id, [
            'id' => $finding->id,
            'client_finding_uuid' => $finding->client_finding_uuid,
            'guard_user_id' => $finding->guard_user_id,
            'patrol_session_id' => $finding->patrol_session_id,
            'duty_session_id' => $finding->duty_session_id,
            'session_checkpoint_id' => $finding->session_checkpoint_id,
            'checkpoint_id' => $finding->checkpoint_id,
            'source' => $finding->source,
            'checklist_item_key' => $finding->checklist_item_key,
            'note' => $finding->note,
            'urgency' => $finding->urgency,
            'handling_status' => $finding->handling_status,
            'resolution_note' => $finding->resolution_note,
            'resolved_at' => $finding->resolved_at?->toIso8601ZuluString(),
            'incident_id' => $finding->incident_id,
            'photo_media_ids' => $finding->media->pluck('media_asset_id')->values()->all(),
        ]);
    }
}
