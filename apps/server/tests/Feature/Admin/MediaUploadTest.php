<?php

namespace Tests\Feature\Admin;

use Illuminate\Http\UploadedFile;
use Tests\Feature\ApiTestCase;

class MediaUploadTest extends ApiTestCase
{
    public function test_supervisor_can_upload_resolution_media(): void
    {
        [$supervisor, $token] = $this->supervisorWithToken();

        $response = $this->withToken($token)->post('/api/v1/admin/media', [
            'file' => $this->pngUpload(),
            'latitude' => -6.2,
            'longitude' => 106.8,
            'gps_accuracy_m' => 5.5,
        ], ['Accept' => 'application/json']);

        $response->assertCreated()
            ->assertJsonPath('data.mime_type', 'image/png');

        $id = $response->json('data.id');

        $this->assertDatabaseHas('media_assets', [
            'id' => $id,
            'uploaded_by_user_id' => $supervisor->id,
            'device_id' => null,
            'storage_status' => 'stored',
        ]);
        $this->assertSame("/api/v1/evidences/{$id}/download", $response->json('data.download_path'));
    }

    public function test_guard_cannot_upload_admin_media(): void
    {
        [, $guardToken] = $this->guardWithToken();

        $this->withToken($guardToken)
            ->post('/api/v1/admin/media', ['file' => $this->pngUpload()], ['Accept' => 'application/json'])
            ->assertForbidden();
    }

    public function test_non_image_upload_is_rejected_without_creating_media(): void
    {
        [, $token] = $this->supervisorWithToken();

        $this->withToken($token)
            ->post('/api/v1/admin/media', [
                'file' => UploadedFile::fake()->create('notes.pdf', 10, 'application/pdf'),
            ], ['Accept' => 'application/json'])
            ->assertStatus(422);

        $this->assertDatabaseCount('media_assets', 0);
    }

    private function pngUpload(string $name = 'resolution.png'): UploadedFile
    {
        $path = tempnam(sys_get_temp_dir(), 'secpat-media');
        file_put_contents($path, base64_decode(
            'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg=='
        ));

        return new UploadedFile($path, $name, 'image/png', null, true);
    }
}
