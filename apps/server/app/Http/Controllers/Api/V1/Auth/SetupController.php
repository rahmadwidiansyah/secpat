<?php

namespace App\Http\Controllers\Api\V1\Auth;

use App\Enums\UserRole;
use App\Http\Controllers\Controller;
use App\Models\User;
use App\Support\AuditLogger;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rules\Password;

class SetupController extends Controller
{
    public function status(): JsonResponse
    {
        return response()->json([
            'requires_setup' => ! User::where('role', UserRole::Supervisor)->exists(),
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $data = $request->validate([
            'name' => ['required', 'string', 'max:150'],
            'username' => ['required', 'string', 'max:80', 'alpha_dash', 'unique:users,username'],
            'email' => ['nullable', 'email', 'max:190', 'unique:users,email'],
            'phone' => ['nullable', 'string', 'max:30'],
            'password' => ['required', 'confirmed', Password::min(8)],
        ]);

        return DB::transaction(function () use ($data) {
            DB::select('SELECT pg_advisory_xact_lock(?)', [7312042026]);

            if (User::where('role', UserRole::Supervisor)->exists()) {
                abort(423, 'SETUP_ALREADY_COMPLETED');
            }

            $user = User::create([
                'name' => $data['name'],
                'username' => $data['username'],
                'email' => $data['email'] ?? null,
                'phone' => $data['phone'] ?? null,
                'password' => $data['password'],
                'role' => UserRole::Supervisor,
                'status' => 'active',
            ]);

            AuditLogger::log(
                'setup.supervisor_created',
                $user,
                [],
                ['username' => $user->username],
                $user,
            );

            $token = $user->createToken('initial-setup', ['role:supervisor'])->plainTextToken;

            return response()->json([
                'user' => $user->only(['id', 'name', 'username', 'email', 'role', 'status']),
                'token' => $token,
            ], 201);
        });
    }
}
