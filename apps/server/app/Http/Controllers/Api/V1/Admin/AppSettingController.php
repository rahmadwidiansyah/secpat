<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Enums\DeviceBindingPolicy;
use App\Http\Controllers\Controller;
use App\Models\AppSetting;
use App\Support\AuditLogger;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class AppSettingController extends Controller
{
    public function index(): JsonResponse
    {
        return response()->json([
            'data' => [
                'device_binding_policy' => AppSetting::deviceBindingPolicy()->value,
                'building_name_overrides' => AppSetting::buildingNameOverrides(),
                'presence_geofence' => AppSetting::presenceGeofence(),
                'patrol_alert_minutes' => AppSetting::patrolAlertMinutes(),
            ],
        ]);
    }

    public function updateDeviceBindingPolicy(Request $request): JsonResponse
    {
        $data = $request->validate([
            'value' => ['required', Rule::enum(DeviceBindingPolicy::class)],
        ]);

        $before = AppSetting::deviceBindingPolicy();
        $policy = DeviceBindingPolicy::from($data['value']);

        AppSetting::setDeviceBindingPolicy($policy, $request->user());

        AuditLogger::log('setting.device_binding_policy_updated', null, [
            'device_binding_policy' => $before->value,
        ], [
            'device_binding_policy' => $policy->value,
        ]);

        return response()->json([
            'data' => ['device_binding_policy' => $policy->value],
        ]);
    }

    public function updateBuildingNameOverrides(Request $request): JsonResponse
    {
        $data = $request->validate([
            'overrides' => ['present', 'array', 'max:80'],
            'overrides.*' => ['nullable', 'string', 'max:120'],
        ]);

        $overrides = [];
        foreach ($data['overrides'] as $key => $value) {
            if (! is_string($key) || trim((string) $value) === '') {
                continue;
            }
            $overrides[$key] = trim((string) $value);
        }

        $before = AppSetting::buildingNameOverrides();
        AppSetting::setBuildingNameOverrides($overrides, $request->user());

        AuditLogger::log('setting.building_name_overrides_updated', null, [
            'building_name_overrides' => $before,
        ], [
            'building_name_overrides' => $overrides,
        ]);

        return response()->json([
            'data' => ['building_name_overrides' => $overrides],
        ]);
    }

    public function updatePresenceGeofence(Request $request): JsonResponse
    {
        $data = $request->validate([
            'enabled' => ['required', 'boolean'],
            'latitude' => ['required', 'numeric', 'between:-90,90'],
            'longitude' => ['required', 'numeric', 'between:-180,180'],
            'radius_m' => ['required', 'integer', 'min:25', 'max:20000'],
        ]);

        $before = AppSetting::presenceGeofence();
        $config = [
            'enabled' => (bool) $data['enabled'],
            'latitude' => (float) $data['latitude'],
            'longitude' => (float) $data['longitude'],
            'radius_m' => (int) $data['radius_m'],
        ];

        AppSetting::setPresenceGeofence($config, $request->user());

        AuditLogger::log('setting.presence_geofence_updated', null, [
            'presence_geofence' => $before,
        ], [
            'presence_geofence' => $config,
        ]);

        return response()->json(['data' => ['presence_geofence' => $config]]);
    }

    public function updatePatrolAlertMinutes(Request $request): JsonResponse
    {
        $data = $request->validate([
            'minutes' => ['required', 'integer', 'min:5', 'max:480'],
        ]);

        $before = AppSetting::patrolAlertMinutes();
        $minutes = (int) $data['minutes'];
        AppSetting::setPatrolAlertMinutes($minutes, $request->user());

        AuditLogger::log('setting.patrol_alert_minutes_updated', null, [
            'patrol_alert_minutes' => $before,
        ], [
            'patrol_alert_minutes' => $minutes,
        ]);

        return response()->json(['data' => ['patrol_alert_minutes' => $minutes]]);
    }
}
