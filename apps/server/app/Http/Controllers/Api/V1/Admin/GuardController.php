<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Enums\DeviceStatus;
use App\Enums\UserRole;
use App\Enums\UserStatus;
use App\Http\Controllers\Controller;
use App\Models\Guard;
use App\Models\User;
use App\Support\AuditLogger;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;
use Illuminate\Validation\Rules\Password;

class GuardController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $data = $request->validate([
            'q' => ['nullable', 'string', 'max:100'],
            'status' => ['nullable', Rule::enum(UserStatus::class)],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:100'],
        ]);

        $guards = User::query()
            ->whereIn('role', [UserRole::Guard, UserRole::Supervisor])
            ->with(['guardProfile', 'devices'])
            ->when($data['q'] ?? null, function ($query, string $q) {
                $query->where(function ($query) use ($q) {
                    $query->where('name', 'ilike', "%{$q}%")
                        ->orWhere('username', 'ilike', "%{$q}%")
                        ->orWhere('email', 'ilike', "%{$q}%")
                        ->orWhereHas('guardProfile', fn ($query) => $query->where('employee_number', 'ilike', "%{$q}%"));
                });
            })
            ->when($data['status'] ?? null, fn ($query, $status) => $query->where('status', $status))
            ->orderBy('name')
            ->paginate($data['per_page'] ?? 25);

        return response()->json($guards);
    }

    public function store(Request $request): JsonResponse
    {
        $data = $request->validate([
            'name' => ['required', 'string', 'max:150'],
            'username' => ['required', 'string', 'max:80', 'alpha_dash', 'unique:users,username'],
            'email' => ['nullable', 'email', 'max:190', 'unique:users,email'],
            'phone' => ['nullable', 'string', 'max:30'],
            'password' => ['required', 'confirmed', Password::min(8)],
            'employee_number' => ['required', 'string', 'max:50', 'unique:guards,employee_number'],
            'hired_at' => ['nullable', 'date'],
            'notes' => ['nullable', 'string'],
            'status' => ['nullable', Rule::enum(UserStatus::class)],
            'role' => ['nullable', Rule::enum(UserRole::class)],
        ]);

        // Akun baru dari menu Akun dibatasi ke Security.
        $role = UserRole::Guard;

        $result = DB::transaction(function () use ($data, $role) {
            $user = User::create([
                'name' => $data['name'],
                'username' => $data['username'],
                'email' => $data['email'] ?? null,
                'phone' => $data['phone'] ?? null,
                'password' => $data['password'],
                'role' => $role,
                'status' => $data['status'] ?? UserStatus::Active,
            ]);

            $guard = Guard::create([
                'user_id' => $user->id,
                'employee_number' => $data['employee_number'],
                'hired_at' => $data['hired_at'] ?? null,
                'notes' => $data['notes'] ?? null,
            ]);

            AuditLogger::log('guard.created', $user, [], [
                'username' => $user->username,
                'employee_number' => $guard->employee_number,
                'role' => $user->role->value,
                'status' => $user->status,
            ]);

            return $user->load('guardProfile');
        });

        return response()->json(['data' => $result], 201);
    }

    public function show(User $guard): JsonResponse
    {
        $this->ensureGuard($guard);

        return response()->json([
            'data' => $guard->load(['guardProfile', 'devices']),
        ]);
    }

    public function update(Request $request, User $guard): JsonResponse
    {
        $this->ensureGuard($guard);

        $data = $request->validate([
            'name' => ['sometimes', 'string', 'max:150'],
            'username' => ['sometimes', 'string', 'max:80', 'alpha_dash', Rule::unique('users', 'username')->ignore($guard->id)],
            'email' => ['sometimes', 'nullable', 'email', 'max:190', Rule::unique('users', 'email')->ignore($guard->id)],
            'phone' => ['sometimes', 'nullable', 'string', 'max:30'],
            'employee_number' => ['sometimes', 'string', 'max:50', Rule::unique('guards', 'employee_number')->ignore($guard->guardProfile?->id)],
            'hired_at' => ['sometimes', 'nullable', 'date'],
            'notes' => ['sometimes', 'nullable', 'string'],
            'status' => ['sometimes', Rule::enum(UserStatus::class)],
            'role' => ['sometimes', Rule::enum(UserRole::class)],
        ]);

        // Pembatasan role dari menu Akun: tidak menaikkan ke Admin.
        if (($data['role'] ?? null) === UserRole::Supervisor->value) {
            abort(422, 'ROLE_NOT_ALLOWED');
        }

        $before = $guard->only(['name', 'username', 'email', 'phone', 'status', 'role']);

        $newStatus = $data['status'] ?? $guard->status->value;
        $newRole = $data['role'] ?? $guard->role->value;
        $willBeActiveSupervisor = $newRole === UserRole::Supervisor->value && $newStatus === UserStatus::Active->value;
        $isActiveSupervisor = $guard->role === UserRole::Supervisor && $guard->status === UserStatus::Active;

        if ($request->user()?->id === $guard->id && $newStatus !== UserStatus::Active->value) {
            abort(422, 'CANNOT_DEACTIVATE_SELF');
        }

        if ($isActiveSupervisor && ! $willBeActiveSupervisor) {
            $otherActiveAdmins = User::query()
                ->where('role', UserRole::Supervisor)
                ->where('status', UserStatus::Active)
                ->where('id', '!=', $guard->id)
                ->count();
            if ($otherActiveAdmins === 0) {
                abort(422, 'LAST_ACTIVE_ADMIN');
            }
        }

        DB::transaction(function () use ($guard, $data) {
            $guard->fill(array_intersect_key($data, array_flip(['name', 'username', 'email', 'phone', 'status', 'role'])))->save();

            $profileData = array_intersect_key($data, array_flip(['employee_number', 'hired_at', 'notes']));

            if ($profileData !== []) {
                $guard->guardProfile()->updateOrCreate([], $profileData);
            }

            if (($data['status'] ?? null) !== null && $data['status'] !== UserStatus::Active->value) {
                $this->revokeAccess($guard);
            }
        });

        AuditLogger::log('guard.updated', $guard, $before, $guard->only(['name', 'username', 'email', 'phone', 'status', 'role']));

        return response()->json(['data' => $guard->fresh(['guardProfile', 'devices'])]);
    }

    public function resetPassword(Request $request, User $guard): JsonResponse
    {
        $this->ensureGuard($guard);

        $data = $request->validate([
            'password' => ['required', 'confirmed', Password::min(8)],
        ]);

        DB::transaction(function () use ($guard, $data) {
            $guard->forceFill(['password' => $data['password']])->save();
            $this->revokeAccess($guard);
        });

        AuditLogger::log('guard.password_reset', $guard, [], [
            'tokens_revoked' => true,
        ]);

        return response()->json([
            'message' => 'Password updated. All guard sessions were revoked.',
        ]);
    }

    public function destroy(Request $request, User $guard): JsonResponse
    {
        $this->ensureGuard($guard);

        if ($request->user()?->id === $guard->id) {
            abort(422, 'CANNOT_DEACTIVATE_SELF');
        }

        if ($guard->role === UserRole::Supervisor && $guard->status === UserStatus::Active) {
            $otherActiveAdmins = User::query()
                ->where('role', UserRole::Supervisor)
                ->where('status', UserStatus::Active)
                ->where('id', '!=', $guard->id)
                ->count();
            if ($otherActiveAdmins === 0) {
                abort(422, 'LAST_ACTIVE_ADMIN');
            }
        }

        DB::transaction(function () use ($guard) {
            $guard->forceFill(['status' => UserStatus::Inactive])->save();
            $this->revokeAccess($guard);
        });

        AuditLogger::log('guard.deactivated', $guard, [], ['status' => UserStatus::Inactive->value]);

        return response()->json(['message' => 'Guard deactivated.']);
    }

    private function ensureGuard(User $user): void
    {
        abort_unless($user->canAccessMobileApp(), 404, 'GUARD_NOT_FOUND');
    }

    private function revokeAccess(User $user): void
    {
        $user->tokens()->delete();

        $user->devices()
            ->whereIn('status', [DeviceStatus::Active, DeviceStatus::Pending])
            ->update([
                'status' => DeviceStatus::Revoked,
                'revoked_at' => now(),
                'revocation_reason' => 'Account access revoked by supervisor',
            ]);

        DB::table('device_sessions')
            ->where('user_id', $user->id)
            ->whereNull('revoked_at')
            ->update(['revoked_at' => now()]);
    }
}
