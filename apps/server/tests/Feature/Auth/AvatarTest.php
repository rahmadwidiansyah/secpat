<?php

namespace Tests\Feature\Auth;

use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Laravel\Sanctum\Sanctum;
use Tests\Feature\ApiTestCase;

class AvatarTest extends ApiTestCase
{
    public function test_guard_can_upload_fetch_and_remove_avatar(): void
    {
        Storage::fake('local');
        $guard = $this->guardUser();
        Sanctum::actingAs($guard);

        $this->postJson('/api/v1/auth/avatar', [
            'photo' => UploadedFile::fake()->create('me.jpg', 12, 'image/jpeg'),
        ])->assertOk();

        $path = $guard->fresh()->avatar_path;
        $this->assertNotNull($path);
        Storage::disk('local')->assertExists($path);

        $this->get("/api/v1/auth/avatar/{$guard->id}")
            ->assertOk()
            ->assertHeader('Content-Type', 'image/jpeg');

        $this->deleteJson('/api/v1/auth/avatar')->assertOk();
        $this->assertNull($guard->fresh()->avatar_path);
        Storage::disk('local')->assertMissing($path);
    }

    public function test_avatar_must_be_an_image(): void
    {
        $guard = $this->guardUser();
        Sanctum::actingAs($guard);

        $this->postJson('/api/v1/auth/avatar', [
            'photo' => UploadedFile::fake()->create('notes.pdf', 8, 'application/pdf'),
        ])->assertStatus(422);
    }
}
