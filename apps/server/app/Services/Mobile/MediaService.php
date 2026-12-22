<?php

namespace App\Services\Mobile;

use App\Exceptions\ApiException;
use App\Models\Device;
use App\Models\MediaAsset;
use App\Models\PatrolEvent;
use App\Models\PatrolEventMedia;
use App\Models\User;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;

class MediaService
{
    public const MEDIA_ROLES = ['checkpoint_photo', 'random_selfie', 'incident_photo', 'resolution_photo', 'finding_photo', 'finding_resolution_photo'];

    public const MIME_WHITELIST = ['image/jpeg', 'image/png', 'application/pdf'];

    public const DISK = 'local';

    public function __construct(private readonly SyncChangeRecorder $changes) {}

    /**
     * @param  array<string, mixed>  $data
     */
    public function createUploadSession(User $user, Device $device, array $data): MediaAsset
    {
        if (! in_array($data['mime_type'], self::MIME_WHITELIST, true)) {
            throw new ApiException('MEDIA_MIME_NOT_ALLOWED', 422);
        }

        if (! in_array($data['media_role'], self::MEDIA_ROLES, true)) {
            throw new ApiException('MEDIA_ROLE_NOT_ALLOWED', 422);
        }

        $ownerEvent = $this->resolveOwnerEvent($user, $data);

        $id = $data['media_id'] ?? (string) Str::uuid();

        $existing = MediaAsset::find($id);
        if ($existing !== null) {
            $samePayload = $existing->uploaded_by_user_id === $user->id
                && $existing->device_id === $device->id
                && $existing->mime_type === $data['mime_type']
                && (int) $existing->size_bytes === (int) $data['size_bytes']
                && hash_equals(strtolower($existing->sha256), strtolower($data['sha256']));

            if (! $samePayload) {
                throw new ApiException('MEDIA_ID_PAYLOAD_MISMATCH', 409);
            }

            $this->linkToOwnerEvent($ownerEvent, $existing, $data);

            return $existing;
        }

        $extension = $this->extensionFor($data['mime_type']);
        $originalFilename = $data['original_filename'] ?? ('media.'.$extension);
        $storageKey = 'media/'.$id.'/'.$originalFilename;

        $asset = new MediaAsset([
            'uploaded_by_user_id' => $user->id,
            'device_id' => $device->id,
            'storage_disk' => self::DISK,
            'storage_key' => $storageKey,
            'original_filename' => $originalFilename,
            'mime_type' => $data['mime_type'],
            'size_bytes' => (int) $data['size_bytes'],
            'sha256' => strtolower($data['sha256']),
            'source' => $data['source'] ?? 'camera',
            'width' => $data['width'] ?? null,
            'height' => $data['height'] ?? null,
            'latitude' => $data['gps']['latitude'] ?? $data['latitude'] ?? null,
            'longitude' => $data['gps']['longitude'] ?? $data['longitude'] ?? null,
            'gps_accuracy_m' => $data['gps']['accuracy_meters'] ?? $data['gps_accuracy_m'] ?? null,
            'captured_at_device' => $data['captured_at_device'] ?? null,
            'received_at_server' => null,
            'storage_status' => 'pending',
        ]);
        $asset->id = $id;
        $asset->save();

        $this->linkToOwnerEvent($ownerEvent, $asset, $data);

        return $asset;
    }

    /**
     * Resolve the owning event and reject uploads against another guard's event.
     * Unknown events stay unlinked instead of failing the upload.
     *
     * @param  array<string, mixed>  $data
     */
    private function resolveOwnerEvent(User $user, array $data): ?PatrolEvent
    {
        $eventId = $data['owner_event_id'] ?? null;
        if ($eventId === null || $eventId === '') {
            return null;
        }

        $event = PatrolEvent::find($eventId);
        if ($event === null) {
            return null;
        }

        if ($event->actor_user_id !== $user->id) {
            throw new ApiException('OWNER_EVENT_FORBIDDEN', 403);
        }

        return $event;
    }

    /**
     * @param  array<string, mixed>  $data
     */
    private function linkToOwnerEvent(?PatrolEvent $event, MediaAsset $asset, array $data): void
    {
        if ($event === null) {
            return;
        }

        // An asset belongs to one event. Retrying with a corrected owner must
        // not leave the evidence counted for both checkpoints.
        PatrolEventMedia::query()
            ->where('media_asset_id', $asset->id)
            ->where('patrol_event_id', '!=', $event->id)
            ->delete();

        PatrolEventMedia::updateOrCreate(
            ['patrol_event_id' => $event->id, 'media_asset_id' => $asset->id],
            [
                'media_role' => $data['media_role'] ?? 'checkpoint_photo',
                'caption' => $data['caption'] ?? null,
            ],
        );
    }

    /**
     * @param  array{patrol_event_id?: string, media_role?: string, caption?: string}  $context
     */
    public function storeContent(User $user, MediaAsset $asset, string $contents, array $context = []): void
    {
        $this->authorizeOwner($user, $asset);

        if ($asset->storage_status !== 'pending') {
            // Re-upload replaces the staged file; idempotent for retries.
        }

        Storage::disk($asset->storage_disk ?: self::DISK)->put($asset->storage_key, $contents);

        $contextData = [
            'owner_event_id' => $context['patrol_event_id'] ?? null,
            'media_role' => $context['media_role'] ?? 'checkpoint_photo',
            'caption' => $context['caption'] ?? null,
        ];

        $this->linkToOwnerEvent(
            $this->resolveOwnerEvent($user, $contextData),
            $asset,
            $contextData,
        );
    }

    /**
     * @param  array<string, mixed>  $data
     */
    public function complete(User $user, MediaAsset $asset, array $data): MediaAsset
    {
        $this->authorizeOwner($user, $asset);

        $disk = Storage::disk($asset->storage_disk ?: self::DISK);

        if (! $disk->exists($asset->storage_key)) {
            $asset->forceFill(['storage_status' => 'quarantined'])->save();
            throw new ApiException('MEDIA_INTEGRITY_MISMATCH', 422);
        }

        $contents = $disk->get($asset->storage_key);
        $actualSize = strlen($contents);
        $actualSha = hash('sha256', $contents);

        $expectedSha = strtolower($data['sha256'] ?? $asset->sha256);
        $expectedSize = (int) ($data['size_bytes'] ?? $asset->size_bytes);

        if (! hash_equals($asset->sha256, $expectedSha)
            || ! hash_equals($actualSha, $asset->sha256)
            || $actualSize !== (int) $asset->size_bytes
            || $actualSize !== $expectedSize) {
            $asset->forceFill(['storage_status' => 'quarantined'])->save();

            throw new ApiException('MEDIA_INTEGRITY_MISMATCH', 422);
        }

        $asset->forceFill([
            'storage_status' => 'stored',
            'received_at_server' => now(),
        ])->save();

        $this->changes->record('media', $asset->id, [
            'id' => $asset->id,
            'storage_status' => 'stored',
            'sha256' => $asset->sha256,
            'size_bytes' => $asset->size_bytes,
            'mime_type' => $asset->mime_type,
        ]);

        return $asset->fresh();
    }

    public function download(User $user, MediaAsset $asset): array
    {
        if (! $user->isSupervisor() && $asset->uploaded_by_user_id !== $user->id) {
            throw new ApiException('FORBIDDEN', 403);
        }

        if ($asset->storage_status !== 'stored') {
            throw new ApiException('MEDIA_NOT_AVAILABLE', 404);
        }

        $disk = Storage::disk($asset->storage_disk ?: self::DISK);

        return [
            'contents' => $disk->get($asset->storage_key),
            'mime_type' => $asset->mime_type,
            'filename' => $asset->original_filename,
        ];
    }

    public function authorizeOwner(User $user, MediaAsset $asset): void
    {
        if (! $user->isSupervisor() && $asset->uploaded_by_user_id !== $user->id) {
            throw new ApiException('FORBIDDEN', 403);
        }
    }

    private function extensionFor(string $mime): string
    {
        return match ($mime) {
            'image/png' => 'png',
            'application/pdf' => 'pdf',
            default => 'jpg',
        };
    }
}
