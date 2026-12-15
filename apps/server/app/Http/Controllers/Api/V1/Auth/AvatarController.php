<?php

namespace App\Http\Controllers\Api\V1\Auth;

use App\Http\Controllers\Controller;
use App\Models\User;
use App\Support\AuditLogger;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Response;
use Illuminate\Support\Facades\Storage;

/**
 * Foto profil pengguna. File disimpan privat dan disajikan lewat API karena
 * klien (mobile & dashboard) memanggilnya dengan Bearer token.
 */
class AvatarController extends Controller
{
    public function store(Request $request): JsonResponse
    {
        $data = $request->validate([
            'photo' => ['required', 'image', 'mimes:jpg,jpeg,png,webp', 'max:5120'],
        ]);

        $user = $request->user();
        $path = $data['photo']->store('avatars', 'local');

        if ($user->avatar_path) {
            Storage::disk('local')->delete($user->avatar_path);
        }
        $user->forceFill(['avatar_path' => $path])->save();

        AuditLogger::log('user.avatar_updated', $user, [], ['path' => $path], $user);

        return response()->json([
            'message' => 'Avatar updated.',
            'avatar_url' => "/api/v1/auth/avatar/{$user->id}",
        ]);
    }

    public function destroy(Request $request): JsonResponse
    {
        $user = $request->user();

        if ($user->avatar_path) {
            Storage::disk('local')->delete($user->avatar_path);
        }
        $user->forceFill(['avatar_path' => null])->save();

        AuditLogger::log('user.avatar_removed', $user, [], [], $user);

        return response()->json(['message' => 'Avatar removed.']);
    }

    public function show(User $user): Response
    {
        abort_if($user->avatar_path === null, 404);

        $disk = Storage::disk('local');
        abort_unless($disk->exists($user->avatar_path), 404);

        return response($disk->get($user->avatar_path), 200, [
            'Content-Type' => $disk->mimeType($user->avatar_path) ?? 'image/jpeg',
            'Cache-Control' => 'private, max-age=300',
        ]);
    }
}
