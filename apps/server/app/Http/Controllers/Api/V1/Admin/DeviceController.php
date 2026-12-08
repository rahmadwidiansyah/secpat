<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Enums\DeviceStatus;
use App\Http\Controllers\Controller;
use App\Models\Device;
use App\Support\AuditLogger;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

class DeviceController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $data = $request->validate([
            'user_id' => ['nullable', 'uuid'],
            'status' => ['nullable', Rule::enum(DeviceStatus::class)],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:100'],
        ]);

        $devices = Device::query()
            ->with('user:id,name,username,role,status')
            ->when($data['user_id'] ?? null, fn ($query, $userId) => $query->where('user_id', $userId))
            ->when($data['status'] ?? null, fn ($query, $status) => $query->where('status', $status))
            ->latest('registered_at')
            ->paginate($data['per_page'] ?? 25);

        return response()->json($devices);
    }

    public function revoke(Request $request, Device $device): JsonResponse
    {
        $data = $request->validate([
            'reason' => ['nullable', 'string', 'max:500'],
        ]);

        $before = [
            'status' => $device->status,
            'revoked_at' => $device->revoked_at?->toIso8601ZuluString(),
        ];

        DB::transaction(function () use ($device, $data) {
            $device->forceFill([
                'status' => DeviceStatus::Revoked,
                'revoked_at' => now(),
                'revocation_reason' => $data['reason'] ?? 'Revoked by supervisor',
            ])->save();

            // Tokens are kept so the middleware can answer DEVICE_REVOKED
            // instead of a generic 401. They are unusable while the device is
            // revoked and are purged when the account is deactivated.
            DB::table('device_sessions')
                ->where('device_id', $device->id)
                ->whereNull('revoked_at')
                ->update(['revoked_at' => now()]);
        });

        AuditLogger::log('device.revoked', $device, $before, [
            'status' => DeviceStatus::Revoked->value,
            'reason' => $device->revocation_reason,
        ]);

        return response()->json(['message' => 'Device revoked.']);
    }
}
