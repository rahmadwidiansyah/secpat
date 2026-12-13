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
}
