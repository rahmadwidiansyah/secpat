<?php

namespace App\Http\Controllers\Api\V1\Device;

use App\Enums\DeviceStatus;
use App\Http\Controllers\Controller;
use App\Models\Device;
use App\Services\DeviceBinder;
use App\Support\AuditLogger;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class DeviceController extends Controller
{
    public function register(Request $request, DeviceBinder $binder): JsonResponse
    {
        $user = $request->user();

        if (! $user->canAccessMobileApp()) {
            return response()->json([
                'message' => 'Only Security and Admin accounts can bind a mobile device.',
                'code' => 'DEVICE_BINDING_NOT_ALLOWED',
            ], 403);
        }

        $data = $request->validate([
            'device_uuid' => ['required', 'uuid'],
            'device_name' => ['required', 'string', 'max:120'],
            'platform' => ['nullable', 'string', 'max:20'],
            'manufacturer' => ['nullable', 'string', 'max:80'],
            'model' => ['nullable', 'string', 'max:80'],
            'app_version' => ['nullable', 'string', 'max:40'],
            'public_key' => ['nullable', 'string'],
            'key_fingerprint' => ['nullable', 'string', 'max:100'],
        ]);

        $binding = DB::transaction(fn () => $binder->bind($user, $data));
        $device = $binding->device;

        AuditLogger::log('device.registered', $device, [], [
            'device_uuid' => $device->device_uuid,
            'replaced_device_ids' => $binding->replacedDeviceIds,
        ]);

        return response()->json([
            'data' => $device,
            'meta' => ['replaced_device_ids' => $binding->replacedDeviceIds],
        ], 201);
    }

    public function fcmToken(Request $request): JsonResponse
    {
        $data = $request->validate([
            'device_uuid' => ['required', 'uuid'],
            'fcm_token' => ['required', 'string'],
            'supports_native_urgent_push' => ['sometimes', 'boolean'],
        ]);

        $device = Device::where('user_id', $request->user()->id)
            ->where('device_uuid', $data['device_uuid'])
            ->where('status', DeviceStatus::Active)
            ->firstOrFail();

        $updates = [
            'fcm_token' => $data['fcm_token'],
            'last_seen_at' => now(),
        ];

        if (array_key_exists('supports_native_urgent_push', $data)) {
            $updates['supports_native_urgent_push'] = (bool) $data['supports_native_urgent_push'];
        }

        $device->forceFill($updates)->save();

        return response()->json(['message' => 'FCM token updated.']);
    }
}
