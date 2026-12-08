<?php

namespace App\Http\Controllers\Api\V1\Device;

use App\Enums\DeviceStatus;
use App\Enums\UserRole;
use App\Http\Controllers\Controller;
use App\Models\Device;
use App\Support\AuditLogger;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class DeviceController extends Controller
{
    public function register(Request $request): JsonResponse
    {
        $user = $request->user();

        if ($user->role !== UserRole::Guard) {
            return response()->json([
                'message' => 'Only guard accounts can bind a mobile device.',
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

        $device = Device::firstOrNew([
            'user_id' => $user->id,
            'device_uuid' => $data['device_uuid'],
        ]);

        if ($device->exists && $device->status === DeviceStatus::Revoked) {
            return response()->json([
                'message' => 'This device has been revoked.',
                'code' => 'DEVICE_REVOKED',
            ], 403);
        }

        $anotherActive = Device::query()
            ->where('user_id', $user->id)
            ->where('status', DeviceStatus::Active)
            ->when($device->exists, fn ($query) => $query->whereKeyNot($device->id))
            ->exists();

        if ($anotherActive) {
            return response()->json([
                'message' => 'Another device is already bound to this account.',
                'code' => 'DEVICE_ALREADY_BOUND',
            ], 409);
        }

        $device->fill([
            'device_name' => $data['device_name'],
            'platform' => $data['platform'] ?? 'android',
            'manufacturer' => $data['manufacturer'] ?? null,
            'model' => $data['model'] ?? null,
            'app_version' => $data['app_version'] ?? null,
            'public_key' => $data['public_key'] ?? null,
            'key_fingerprint' => $data['key_fingerprint'] ?? null,
            'status' => DeviceStatus::Active,
            'registered_at' => $device->registered_at ?? now(),
            'last_seen_at' => now(),
        ])->save();

        AuditLogger::log('device.registered', $device, [], [
            'device_uuid' => $device->device_uuid,
        ]);

        return response()->json(['data' => $device], 201);
    }

    public function fcmToken(Request $request): JsonResponse
    {
        $data = $request->validate([
            'device_uuid' => ['required', 'uuid'],
            'fcm_token' => ['required', 'string'],
        ]);

        $device = Device::where('user_id', $request->user()->id)
            ->where('device_uuid', $data['device_uuid'])
            ->where('status', DeviceStatus::Active)
            ->firstOrFail();

        $device->forceFill([
            'fcm_token' => $data['fcm_token'],
            'last_seen_at' => now(),
        ])->save();

        return response()->json(['message' => 'FCM token updated.']);
    }
}
