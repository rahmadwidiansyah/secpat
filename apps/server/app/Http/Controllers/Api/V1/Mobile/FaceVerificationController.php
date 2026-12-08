<?php

namespace App\Http\Controllers\Api\V1\Mobile;

use App\Exceptions\ApiException;
use App\Http\Controllers\Api\V1\Mobile\Concerns\ResolvesBoundDevice;
use App\Http\Controllers\Controller;
use App\Models\FaceVerification;
use App\Services\Mobile\FaceVerificationService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class FaceVerificationController extends Controller
{
    use ResolvesBoundDevice;

    private const FORBIDDEN = [
        'embedding', 'face_embedding', 'template', 'face_template', 'encrypted_template',
        'raw_template', 'raw_face', 'raw_image', 'raw_image_base64', 'landmark', 'landmarks',
    ];

    public function __construct(private readonly FaceVerificationService $faceVerifications) {}

    public function store(Request $request): JsonResponse
    {
        $device = $this->boundDevice($request);

        // Hard reject any biometric template/embedding payload. Server never receives it.
        foreach (self::FORBIDDEN as $key) {
            if ($request->has($key) || array_key_exists($key, $request->json()->all())) {
                return response()->json(['message' => 'EMBEDDING_NOT_ALLOWED', 'code' => 'EMBEDDING_NOT_ALLOWED'], 422);
            }
        }

        $data = $request->validate([
            'purpose' => ['required', 'string', 'max:30'],
            'result' => ['required', 'string', 'in:'.implode(',', FaceVerificationService::RESULTS)],
            'liveness_result' => ['nullable', 'string', 'in:'.implode(',', FaceVerificationService::LIVENESS)],
            'model_version' => ['nullable', 'string', 'max:80'],
            'threshold_profile' => ['nullable', 'string', 'max:40'],
            'similarity_score' => ['nullable', 'numeric', 'min:0', 'max:1'],
            'performed_at_device' => ['nullable', 'date'],
            'duty_session_id' => ['nullable', 'uuid', 'exists:duty_sessions,id'],
            'patrol_session_id' => ['nullable', 'uuid', 'exists:patrol_sessions,id'],
            'patrol_event_id' => ['nullable', 'uuid', 'exists:patrol_events,id'],
            'event_type' => ['nullable', 'string', 'max:60'],
            // review_status is NOT accepted on create; reviewed only by supervisor
        ]);

        $fv = $this->faceVerifications->record($request->user(), $device, $data);

        return response()->json(['data' => $fv], 201);
    }

    public function index(Request $request): JsonResponse
    {
        $user = $request->user();
        $query = FaceVerification::query()->orderByDesc('received_at_server');

        if ($user->isGuard()) {
            $query->where('guard_user_id', $user->id);
        }

        if ($request->filled('review_status')) {
            $query->where('review_status', $request->query('review_status'));
        }

        return response()->json(['data' => $query->get()]);
    }

    public function show(Request $request, FaceVerification $faceVerification): JsonResponse
    {
        $user = $request->user();

        if (! $user->isSupervisor() && $faceVerification->guard_user_id !== $user->id) {
            throw new ApiException('FORBIDDEN', 403);
        }

        return response()->json(['data' => $faceVerification]);
    }
}
