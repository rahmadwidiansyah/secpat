<?php

namespace Tests\Feature\Admin;

use App\Models\IncidentAttachment;
use App\Models\IncidentRecipient;
use App\Models\MediaAsset;
use Tests\Feature\ApiTestCase;

class IncidentDetailTest extends ApiTestCase
{
    public function test_show_includes_recipients_user_ack_and_media_metadata(): void
    {
        [$reporter, $reporterToken] = $this->guardWithToken();
        $attachmentMedia = $this->storedMedia($reporter->id, 'attachment.jpg', 'a');
        $id = $this->withToken($reporterToken)->postJson('/api/v1/incidents', [
            'title' => 'Darurat',
            'description' => 'Situasi darurat.',
            'media_ids' => [$attachmentMedia->id],
        ])->assertCreated()->json('data.id');

        $recipient = $this->guardUser(['name' => 'Penerima Satu']);
        IncidentRecipient::create([
            'incident_id' => $id,
            'user_id' => $recipient->id,
            'notification_status' => 'sent',
            'queued_at' => now(),
            'sent_at' => now(),
            'acknowledged_at' => now(),
            'acknowledgement_note' => 'Siap',
        ]);

        [$supervisor, $supervisorToken] = $this->supervisorWithToken();
        $actionMedia = $this->storedMedia($supervisor->id, 'resolution.jpg', 'b');
        $this->withToken($supervisorToken)
            ->postJson("/api/v1/admin/incidents/{$id}/actions", [
                'action_type' => 'resolved',
                'note' => 'Selesai.',
                'media_ids' => [$actionMedia->id],
            ])->assertCreated();

        $this->withToken($supervisorToken)
            ->getJson("/api/v1/incidents/{$id}")
            ->assertOk()
            ->assertJsonPath('data.recipients.0.user.name', 'Penerima Satu')
            ->assertJsonPath('data.recipients.0.acknowledgement_note', 'Siap')
            ->assertJsonMissingPath('data.attachments.0.media.storage_key')
            ->assertJsonMissingPath('data.attachments.0.media.storage_disk')
            ->assertJsonMissingPath('data.actions.0.media.0.media.storage_key')
            ->assertJsonPath('data.attachments.0.media.download_path', "/api/v1/evidences/{$attachmentMedia->id}/download")
            ->assertJsonPath('data.actions.0.actor.name', $supervisor->name)
            ->assertJsonPath('data.actions.0.media.0.media.download_path', "/api/v1/evidences/{$actionMedia->id}/download");
    }

    public function test_guard_who_is_not_reporter_or_recipient_gets_403(): void
    {
        [$reporter, $token] = $this->guardWithToken();
        $id = $this->withToken($token)
            ->postJson('/api/v1/incidents', ['title' => 'x', 'description' => 'y'])
            ->assertCreated()->json('data.id');

        [$outsider, $outsiderToken] = $this->guardWithToken();

        $this->withToken($outsiderToken)->getJson("/api/v1/incidents/{$id}")->assertForbidden();
    }

    public function test_non_urgent_incident_has_no_recipients(): void
    {
        [$reporter, $token] = $this->guardWithToken();
        $id = $this->withToken($token)
            ->postJson('/api/v1/incidents', ['title' => 'x', 'description' => 'y'])
            ->assertCreated()->json('data.id');

        [, $supervisorToken] = $this->supervisorWithToken();

        $this->withToken($supervisorToken)
            ->getJson("/api/v1/incidents/{$id}")
            ->assertOk()
            ->assertJsonPath('data.recipients', []);
    }

    public function test_recipient_without_acknowledgement_is_returned_as_null(): void
    {
        [$reporter, $token] = $this->guardWithToken();
        $id = $this->withToken($token)
            ->postJson('/api/v1/incidents', ['title' => 'x', 'description' => 'y'])
            ->assertCreated()->json('data.id');

        $recipient = $this->guardUser(['name' => 'Belum Acknowledge']);
        IncidentRecipient::create([
            'incident_id' => $id,
            'user_id' => $recipient->id,
            'notification_status' => 'sent',
            'queued_at' => now(),
            'sent_at' => now(),
        ]);

        [, $supervisorToken] = $this->supervisorWithToken();

        $this->withToken($supervisorToken)
            ->getJson("/api/v1/incidents/{$id}")
            ->assertOk()
            ->assertJsonPath('data.recipients.0.acknowledged_at', null)
            ->assertJsonPath('data.recipients.0.acknowledgement_note', null);
    }

    public function test_unstored_media_has_no_download_path(): void
    {
        [$reporter, $token] = $this->guardWithToken();
        $id = $this->withToken($token)
            ->postJson('/api/v1/incidents', ['title' => 'x', 'description' => 'y'])
            ->assertCreated()->json('data.id');

        $pending = $this->storedMedia($reporter->id, 'pending.jpg', 'd', 'pending');
        IncidentAttachment::create(['incident_id' => $id, 'media_asset_id' => $pending->id]);

        [, $supervisorToken] = $this->supervisorWithToken();

        $this->withToken($supervisorToken)
            ->getJson("/api/v1/incidents/{$id}")
            ->assertOk()
            ->assertJsonPath('data.attachments.0.media.download_path', null);
    }

    private function storedMedia(string $uploaderId, string $filename, string $hashChar, string $status = 'stored'): MediaAsset
    {
        return MediaAsset::create([
            'uploaded_by_user_id' => $uploaderId,
            'storage_disk' => 'local',
            'storage_key' => 'media/'.$filename,
            'original_filename' => $filename,
            'mime_type' => 'image/jpeg',
            'size_bytes' => 10,
            'sha256' => str_repeat($hashChar, 64),
            'storage_status' => $status,
        ]);
    }
}
