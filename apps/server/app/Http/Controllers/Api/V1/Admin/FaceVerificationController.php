<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Models\FaceVerification;
use App\Support\AuditLogger;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class FaceVerificationController extends Controller
{
    public function index(): JsonResponse
    {
        return response()->json([
            'data' => FaceVerification::with(['guardUser:id,name,username', 'patrolSession:id,run_number', 'device:id,device_name'])
                ->where('review_status', 'pending')
                ->orderByDesc('received_at_server')
                ->limit(100)
                ->get(),
        ]);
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
