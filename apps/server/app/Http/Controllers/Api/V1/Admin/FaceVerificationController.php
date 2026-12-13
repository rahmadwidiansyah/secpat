<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Models\FaceVerification;
use App\Models\PatrolEventMedia;
use App\Support\AuditLogger;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class FaceVerificationController extends Controller
{
    public function index(): JsonResponse
    {
        $rows = FaceVerification::query()
            ->with([
                'guardUser:id,name,username',
                'device:id,device_name',
                'patrolSession:id,run_number',
                'patrolEvent:id,latitude,longitude,gps_accuracy_m',
                'patrolEvent.media.mediaAsset',
            ])
            ->where('review_status', 'pending')
            ->orderByDesc('received_at_server')
            ->limit(100)
            ->get()
            ->map(fn (FaceVerification $verification) => [
                'id' => $verification->id,
                'guard' => $verification->guardUser?->only(['id', 'name', 'username']),
                'device' => $verification->device?->only(['id', 'device_name']),
                'patrol_session' => $verification->patrolSession?->only(['id', 'run_number']),
                'purpose' => $verification->purpose,
                'result' => $verification->result,
                'liveness_result' => $verification->liveness_result,
                'model_version' => $verification->model_version,
                'review_status' => $verification->review_status,
                'performed_at_device' => $verification->performed_at_device,
                'received_at_server' => $verification->received_at_server,
                'gps' => $verification->patrolEvent ? [
                    'latitude' => $verification->patrolEvent->latitude !== null ? (float) $verification->patrolEvent->latitude : null,
                    'longitude' => $verification->patrolEvent->longitude !== null ? (float) $verification->patrolEvent->longitude : null,
                    'accuracy_m' => $verification->patrolEvent->gps_accuracy_m !== null ? (float) $verification->patrolEvent->gps_accuracy_m : null,
                ] : null,
                'media' => $verification->patrolEvent?->media->map(function (PatrolEventMedia $media): array {
                    $asset = $media->mediaAsset;

                    return [
                        'id' => $media->id,
                        'media_role' => $media->media_role,
                        'caption' => $media->caption,
                        'media_id' => $asset?->id,
                        'mime_type' => $asset?->mime_type,
                        'sha256' => $asset?->sha256,
                        'captured_at_device' => $asset?->captured_at_device,
                        'latitude' => $asset?->latitude !== null ? (float) $asset->latitude : null,
                        'longitude' => $asset?->longitude !== null ? (float) $asset->longitude : null,
                        'gps_accuracy_m' => $asset?->gps_accuracy_m !== null ? (float) $asset->gps_accuracy_m : null,
                        'download_path' => $asset?->download_path,
                    ];
                })->values()->all() ?? [],
            ]);

        return response()->json(['data' => $rows]);
    }

    public function review(Request $request, FaceVerification $faceVerification): JsonResponse
    {
        $data = $request->validate([
            'review_note' => ['required', 'string', 'max:2000'],
        ]);

        if ($faceVerification->review_status !== 'pending') {
            return response()->json([
                'message' => 'FACE_VERIFICATION_ALREADY_REVIEWED',
                'code' => 'FACE_VERIFICATION_ALREADY_REVIEWED',
            ], 409);
        }

        $before = $faceVerification->review_status;
        $faceVerification->forceFill([
            'review_status' => 'reviewed',
            'review_note' => $data['review_note'],
        ])->save();

        AuditLogger::log(
            'face_verification.reviewed',
            $faceVerification,
            ['review_status' => $before],
            ['review_status' => 'reviewed'],
            $request->user(),
        );

        return response()->json(['data' => $faceVerification->fresh()]);
    }
}
