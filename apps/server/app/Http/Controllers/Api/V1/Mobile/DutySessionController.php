<?php

namespace App\Http\Controllers\Api\V1\Mobile;

use App\Http\Controllers\Api\V1\Mobile\Concerns\ResolvesBoundDevice;
use App\Http\Controllers\Controller;
use App\Models\DutySession;
use App\Services\Mobile\DutySessionService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class DutySessionController extends Controller
{
    use ResolvesBoundDevice;

    public function __construct(private readonly DutySessionService $dutySessions) {}

    public function start(Request $request): JsonResponse
    {
        $device = $this->boundDevice($request);

        $data = $request->validate([
            'assignment_id' => ['required', 'uuid', 'exists:schedule_assignments,id'],
            'check_in_device_at' => ['nullable', 'date'],
            'start_location' => ['nullable', 'array'],
            'start_location.latitude' => ['nullable', 'numeric', 'between:-90,90'],
            'start_location.longitude' => ['nullable', 'numeric', 'between:-180,180'],
            'start_location.accuracy_meters' => ['nullable', 'numeric', 'min:0'],
        ]);

        $duty = $this->dutySessions->start($request->user(), $device, $data);

        // A replayed check-in returns the existing session with 200.
        return response()->json(['data' => $duty], $duty->wasRecentlyCreated ? 201 : 200);
    }

    public function end(Request $request, DutySession $dutySession): JsonResponse
    {
        $this->boundDevice($request);

        $data = $request->validate([
            'check_out_device_at' => ['nullable', 'date'],
        ]);

        $duty = $this->dutySessions->end($request->user(), $dutySession, $data);

        return response()->json(['data' => $duty]);
    }
}
