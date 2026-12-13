<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Models\MediaAsset;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;

class MediaUploadController extends Controller
{
    public function store(Request $request): JsonResponse
    {
        $data = $request->validate([
            'file' => ['required', 'file', 'mimes:jpg,jpeg,png', 'max:10240'],
            'latitude' => ['nullable', 'numeric', 'between:-90,90'],
            'longitude' => ['nullable', 'numeric', 'between:-180,180'],
            'gps_accuracy_m' => ['nullable', 'numeric', 'min:0'],
            'captured_at_device' => ['nullable', 'date'],
        ]);

        $file = $data['file'];
        $contents = (string) file_get_contents($file->getRealPath());
        $id = (string) Str::uuid();
        $extension = $file->extension() ?: 'bin';
        $storageKey = "media/{$id}/upload.{$extension}";

        Storage::disk('local')->put($storageKey, $contents);

        $media = MediaAsset::create([
            'id' => $id,
            'uploaded_by_user_id' => $request->user()->id,
            'device_id' => null,
            'storage_disk' => 'local',
            'storage_key' => $storageKey,
            'original_filename' => $file->getClientOriginalName(),
            'mime_type' => $file->getMimeType() ?: 'application/octet-stream',
            'size_bytes' => strlen($contents),
            'sha256' => hash('sha256', $contents),
            'source' => 'upload',
            'latitude' => $data['latitude'] ?? null,
            'longitude' => $data['longitude'] ?? null,
            'gps_accuracy_m' => $data['gps_accuracy_m'] ?? null,
            'captured_at_device' => $data['captured_at_device'] ?? null,
            'received_at_server' => now(),
            'storage_status' => 'stored',
        ]);

        return response()->json([
            'data' => [
                'id' => $media->id,
                'mime_type' => $media->mime_type,
                'size_bytes' => $media->size_bytes,
                'sha256' => $media->sha256,
                'download_path' => $media->download_path,
            ],
        ], 201);
    }
}
