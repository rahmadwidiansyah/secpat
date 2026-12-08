<?php

namespace App\Http\Controllers\Api\V1\Auth;

use App\Enums\DeviceStatus;
use App\Enums\UserRole;
use App\Http\Controllers\Controller;
use App\Models\Device;
use App\Models\User;
use App\Support\AuditLogger;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\Rules\Password;

class AuthController extends Controller
{
    public function login(Request $request): JsonResponse
    {
        $data = $request->validate([
            'login' => ['required', 'string', 'max:190'],
            'password' => ['required', 'string'],
            'device_name' => ['nullable', 'string', 'max:120'],
            'device' => ['nullable', 'array'],
            'device.device_uuid' => ['required_with:device', 'uuid'],
            'device.device_name' => ['required_with:device', 'string', 'max:120'],
            'device.platform' => ['nullable', 'string', 'max:20'],
            'device.manufacturer' => ['nullable', 'string', 'max:80'],
            'device.model' => ['nullable', 'string', 'max:80'],
            'device.app_version' => ['nullable', 'string', 'max:40'],
        ]);

        $user = User::query()
            ->where('username', $data['login'])
            ->orWhere('email', $data['login'])
            ->first();

        if ($user === null || ! Hash::check($data['password'], $user->password)) {
            return response()->json([
                'message' => 'Invalid credentials.',
                'code' => 'INVALID_CREDENTIALS',
            ], 401);
        }

        if (! $user->isActive()) {
            return response()->json([
                'message' => 'Account is not active.',
                'code' => 'ACCOUNT_INACTIVE',
            ], 403);
        }

        $device = null;

        if ($user->role === UserRole::Guard && isset($data['device'])) {
            $device = DB::transaction(fn () => $this->bindDevice($user, $data['device']));

            if ($device instanceof JsonResponse) {
                return $device;
            }
        }

        $abilities = ['role:'.$user->role->value];

        if ($device !== null) {
            $abilities[] = 'device:'.$device->id;
        }

        $token = $user->createToken(
            $data['device_name'] ?? $device?->device_name ?? 'dashboard',
            $abilities,
        );

        $user->forceFill(['last_login_at' => now()])->save();

        AuditLogger::log('auth.login', $user, [], [
            'device_id' => $device?->id,
            'token_id' => $token->accessToken->id,
        ], $user);

        return response()->json([
            'token' => $token->plainTextToken,
            'abilities' => $abilities,
            'device' => $device ? $this->devicePayload($device) : null,
            'user' => $this->userPayload($user),
        ]);
    }

    public function sessionLogin(Request $request): JsonResponse
    {
        $data = $request->validate([
            'login' => ['required', 'string', 'max:190'],
            'password' => ['required', 'string'],
        ]);

        $user = User::query()
            ->where('username', $data['login'])
            ->orWhere('email', $data['login'])
            ->first();

        if ($user === null || ! Hash::check($data['password'], $user->password)) {
            return response()->json([
                'message' => 'Invalid credentials.',
                'code' => 'INVALID_CREDENTIALS',
            ], 401);
        }

        if (! $user->isActive()) {
            return response()->json([
                'message' => 'Account is not active.',
                'code' => 'ACCOUNT_INACTIVE',
            ], 403);
        }

        Auth::guard('web')->login($user);

        if ($request->hasSession()) {
            $request->session()->regenerate();
        }

        $user->forceFill(['last_login_at' => now()])->save();

        AuditLogger::log('auth.session_login', $user, [], [], $user);

        return response()->json([
            'user' => $this->userPayload($user),
        ]);
    }

    public function logout(Request $request): JsonResponse
    {
        $token = $request->user()?->currentAccessToken();

        if ($token !== null) {
            $token->delete();
        }

        if (Auth::guard('web')->check()) {
            Auth::guard('web')->logout();

            if ($request->hasSession()) {
                $request->session()->invalidate();
                $request->session()->regenerateToken();
            }
        }

        return response()->json(['message' => 'Logged out.']);
    }

    public function me(Request $request): JsonResponse
    {
        $user = $request->user()->load(['guardProfile', 'devices']);

        return response()->json(['data' => $this->userPayload($user)]);
    }

    public function changePassword(Request $request): JsonResponse
    {
        $data = $request->validate([
            'current_password' => ['required', 'string'],
            'password' => ['required', 'confirmed', Password::min(8)],
        ]);

        $user = $request->user();

        if (! Hash::check($data['current_password'], $user->password)) {
            return response()->json([
                'message' => 'Current password is incorrect.',
                'code' => 'INVALID_CURRENT_PASSWORD',
            ], 422);
        }

        $user->forceFill(['password' => $data['password']])->save();

        $currentTokenId = $user->currentAccessToken()?->id;
        $user->tokens()->when($currentTokenId, fn ($query) => $query->where('id', '!=', $currentTokenId))->delete();

        AuditLogger::log('auth.password_changed', $user, [], [], $user);

        return response()->json(['message' => 'Password updated. Other sessions were revoked.']);
    }

    /**
     * @param  array<string, mixed>  $data
     */
    private function bindDevice(User $user, array $data): Device|JsonResponse
    {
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
            'status' => DeviceStatus::Active,
            'registered_at' => $device->registered_at ?? now(),
            'last_seen_at' => now(),
        ]);

        $device->save();

        DB::table('device_sessions')
            ->where('device_id', $device->id)
            ->whereNull('revoked_at')
            ->update(['revoked_at' => now()]);

        return $device;
    }

    /**
     * @return array<string, mixed>
     */
    private function userPayload(User $user): array
    {
        return [
            'id' => $user->id,
            'name' => $user->name,
            'username' => $user->username,
            'email' => $user->email,
            'phone' => $user->phone,
            'role' => $user->role,
            'status' => $user->status,
            'last_login_at' => $user->last_login_at?->toIso8601ZuluString(),
            'guard_profile' => $user->guardProfile,
            'devices' => $user->relationLoaded('devices')
                ? $user->devices->map(fn (Device $device) => $this->devicePayload($device))->values()
                : null,
        ];
    }

    /**
     * @return array<string, mixed>
     */
    private function devicePayload(Device $device): array
    {
        return [
            'id' => $device->id,
            'device_uuid' => $device->device_uuid,
            'device_name' => $device->device_name,
            'platform' => $device->platform,
            'manufacturer' => $device->manufacturer,
            'model' => $device->model,
            'app_version' => $device->app_version,
            'status' => $device->status,
            'registered_at' => $device->registered_at?->toIso8601ZuluString(),
            'last_seen_at' => $device->last_seen_at?->toIso8601ZuluString(),
            'revoked_at' => $device->revoked_at?->toIso8601ZuluString(),
        ];
    }
}
