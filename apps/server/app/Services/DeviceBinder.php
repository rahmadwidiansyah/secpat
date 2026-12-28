<?php

namespace App\Services;

use App\Enums\DeviceBindingPolicy;
use App\Enums\DeviceStatus;
use App\Exceptions\ApiException;
use App\Models\AppSetting;
use App\Models\Device;
use App\Models\User;
use App\Support\AuditLogger;
use Illuminate\Support\Facades\DB;

/**
 * Single place that applies the device binding policy. Both guard login and
 * the device registration endpoint call it, so the two can never disagree.
 */
final class DeviceBinder
{
    /**
     * @param  array<string, mixed>  $data
     */
    public function bind(User $user, array $data): DeviceBindingResult
    {
        // Serialize binding per account: the DB-level one-active index is gone,
        // so two simultaneous logins could otherwise both see "no active device".
        User::query()->whereKey($user->id)->lockForUpdate()->first();

        // device_uuid unik secara global: satu HP hanya punya satu baris.
        // Cari berdasarkan uuid saja, lalu pindahkan kepemilikan bila akun
        // yang login berbeda (mis. HP dipakai bergantian antar satpam).
        $device = Device::query()
            ->where('device_uuid', $data['device_uuid'])
            ->lockForUpdate()
            ->first();

        if ($device === null) {
            $device = new Device([
                'user_id' => $user->id,
                'device_uuid' => $data['device_uuid'],
            ]);
        } elseif ($device->user_id !== $user->id) {
            $device->user_id = $user->id;
        }

        if ($device->exists && $device->status === DeviceStatus::Revoked) {
            throw new ApiException(
                'DEVICE_REVOKED',
                403,
                'This device has been revoked.',
            );
        }

        $otherActive = Device::query()
            ->where('user_id', $user->id)
            ->where('status', DeviceStatus::Active)
            ->when($device->exists, fn ($query) => $query->whereKeyNot($device->id))
            ->orderBy('registered_at')
            ->get();

        $policy = AppSetting::deviceBindingPolicy();

        if ($policy === DeviceBindingPolicy::Strict && $otherActive->isNotEmpty()) {
            throw new ApiException(
                'DEVICE_ALREADY_BOUND',
                409,
                'Another device is already bound to this account.',
            );
        }

        $replacedDeviceIds = [];

        if ($policy === DeviceBindingPolicy::Replace) {
            foreach ($otherActive as $old) {
                $old->forceFill([
                    'status' => DeviceStatus::Revoked,
                    'revoked_at' => now(),
                    'revocation_reason' => 'Replaced by a new device login.',
                ])->save();

                DB::table('device_sessions')
                    ->where('device_id', $old->id)
                    ->whereNull('revoked_at')
                    ->update(['revoked_at' => now()]);

                $replacedDeviceIds[] = $old->id;
            }

            if ($replacedDeviceIds !== []) {
                AuditLogger::log(
                    'device.binding_replaced',
                    null,
                    ['device_ids' => $replacedDeviceIds],
                    [
                        'user_id' => $user->id,
                        'new_device_uuid' => $data['device_uuid'],
                    ],
                    $user,
                );
            }
        }

        $device->fill([
            'device_name' => $data['device_name'],
            'platform' => $data['platform'] ?? 'android',
            'manufacturer' => $data['manufacturer'] ?? null,
            'model' => $data['model'] ?? null,
            'app_version' => $data['app_version'] ?? null,
            'public_key' => $data['public_key'] ?? $device->public_key,
            'key_fingerprint' => $data['key_fingerprint'] ?? $device->key_fingerprint,
            'status' => DeviceStatus::Active,
            // A fresh bind may come from an APK without native urgent action
            // handlers; the current client opts back in with its token upload.
            'supports_native_urgent_push' => false,
            'registered_at' => $device->registered_at ?? now(),
            'last_seen_at' => now(),
            'revoked_at' => null,
            'revocation_reason' => null,
        ]);

        $device->save();

        DB::table('device_sessions')
            ->where('device_id', $device->id)
            ->whereNull('revoked_at')
            ->update(['revoked_at' => now()]);

        return new DeviceBindingResult($device, $replacedDeviceIds);
    }
}
