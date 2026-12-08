<?php

namespace App\Http\Controllers\Api\V1\Mobile;

use App\Http\Controllers\Api\V1\Mobile\Concerns\ResolvesBoundDevice;
use App\Http\Controllers\Controller;
use App\Models\MediaAsset;
use App\Services\Mobile\MediaService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class MediaController extends Controller
{
    use ResolvesBoundDevice;

    public function __construct(private readonly MediaService $media) {}

    public function createUploadSession(Request $request): JsonResponse
    {
        $device = $this->boundDevice($request);

        $data = $request->validate([
            'media_id' => ['nullable', 'uuid'],
            'owner_event_id' => ['nullable', 'uuid'],
            'media_role' => ['required', 'string', 'in:'.implode(',', MediaService::MEDIA_ROLES)],
            'mime_type' => ['required', 'string', 'in:'.implode(',', MediaService::MIME_WHITELIST)],
            'size_bytes' => ['required', 'integer', 'min:1', 'max:52428800'],
            'sha256' => ['required', 'string', 'size:64', 'regex:/^[a-f0-9]{64}$/i'],
            'original_filename' => ['nullable', 'string', 'max:255'],
            'source' => ['nullable', 'string', 'max:30'],
            'width' => ['nullable', 'integer', 'min:1'],
            'height' => ['nullable', 'integer', 'min:1'],
            'captured_at_device' => ['nullable', 'date'],
            'gps' => ['nullable', 'array'],
            'gps.latitude' => ['nullable', 'numeric', 'between:-90,90'],
            'gps.longitude' => ['nullable', 'numeric', 'between:-180,180'],
            'gps.accuracy_meters' => ['nullable', 'numeric', 'min:0'],
            'latitude' => ['nullable', 'numeric', 'between:-90,90'],
            'longitude' => ['nullable', 'numeric', 'between:-180,180'],
            'gps_accuracy_m' => ['nullable', 'numeric', 'min:0'],
        ]);

        $asset = $this->media->createUploadSession($request->user(), $device, $data);

        return response()->json([
            'data' => [
                'upload_id' => $asset->id,
                'media_id' => $asset->id,
                'method' => 'PUT',
                'upload_url' => "/api/v1/media/{$asset->id}/content",
                'expires_at' => now()->addMinutes(15)->toIso8601ZuluString(),
                'required_headers' => [
                    'Content-Type' => $asset->mime_type,
                    'X-Checksum-Sha256' => $asset->sha256,
                ],
                'status' => $asset->storage_status,
            ],
        ], 201);
    }

    public function storeContent(Request $request, MediaAsset $media): JsonResponse
    {
        $this->boundDevice($request);

        $contents = $request->getContent();

        $this->media->storeContent($request->user(), $media, $contents, [
            'patrol_event_id' => $request->input('patrol_event_id') ?? $request->query('patrol_event_id'),
            'media_role' => $request->input('media_role') ?? $request->query('media_role'),
            'caption' => $request->input('caption') ?? $request->query('caption'),
        ]);

        return response()->json(['data' => ['id' => $media->id, 'received_bytes' => strlen($contents)]]);
    }

    public function complete(Request $request, MediaAsset $media): JsonResponse
    {
        $this->boundDevice($request);

        $data = $request->validate([
            'media_id' => ['nullable', 'uuid'],
            'sha256' => ['nullable', 'string', 'size:64', 'regex:/^[a-f0-9]{64}$/i'],
            'size_bytes' => ['nullable', 'integer', 'min:1'],
        ]);

        $asset = $this->media->complete($request->user(), $media, $data);

        return response()->json([
            'data' => [
                'media_id' => $asset->id,
                'status' => 'uploaded',
                'server_verified_sha256' => $asset->sha256,
                'uploaded_at' => $asset->received_at_server?->toIso8601ZuluString(),
            ],
        ]);
    }

    public function download(Request $request, MediaAsset $media): Response
    {
        $file = $this->media->download($request->user(), $media);

        return response($file['contents'], 200, [
            'Content-Type' => $file['mime_type'],
            'Content-Disposition' => 'attachment; filename="'.$file['filename'].'"',
        ]);
    }
}
