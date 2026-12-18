<?php

namespace Tests\Feature\Admin;

use App\Models\IncidentAttachment;
use App\Models\IncidentRecipient;
use App\Models\MediaAsset;
use App\Services\Mobile\IncidentService;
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

    public function test_guard_who_is_not_reporter_or_recipient_can_read_detail(): void
    {
        [$reporter, $token] = $this->guardWithToken();
        $id = $this->withToken($token)
            ->postJson('/api/v1/incidents', ['title' => 'x', 'description' => 'y'])
            ->assertCreated()->json('data.id');

        [$outsider, $outsiderToken] = $this->guardWithToken();

        $this->withToken($outsiderToken)
            ->getJson("/api/v1/incidents/{$id}")
            ->assertOk()
            ->assertJsonPath('data.id', $id)
            ->assertJsonPath('data.can_acknowledge', false);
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

    public function test_reopening_a_resolved_incident_clears_final_timestamps(): void
    {
        [$reporter, $token] = $this->guardWithToken();
        $id = $this->withToken($token)
            ->postJson('/api/v1/incidents', ['title' => 'x', 'description' => 'y'])
            ->assertCreated()->json('data.id');

        [, $supervisorToken] = $this->supervisorWithToken();

        $this->withToken($supervisorToken)
            ->patchJson("/api/v1/admin/incidents/{$id}/status", ['status' => 'verified'])
            ->assertOk();
        $this->withToken($supervisorToken)
            ->patchJson("/api/v1/admin/incidents/{$id}/status", ['status' => 'in_progress'])
            ->assertOk();
        $this->withToken($supervisorToken)
            ->patchJson("/api/v1/admin/incidents/{$id}/status", ['status' => 'resolved'])
            ->assertOk()
            ->assertJsonPath('data.status', 'resolved');

        $this->withToken($supervisorToken)
            ->patchJson("/api/v1/admin/incidents/{$id}/status", [
                'status' => 'in_progress',
                'note' => 'Dibuka kembali karena laporan tambahan.',
            ])
            ->assertOk()
            ->assertJsonPath('data.status', 'in_progress')
            ->assertJsonPath('data.resolved_at', null)
            ->assertJsonPath('data.closed_at', null);
    }

    public function test_reopening_a_closed_incident_clears_closed_timestamp(): void
    {
        [$reporter, $token] = $this->guardWithToken();
        $id = $this->withToken($token)
            ->postJson('/api/v1/incidents', ['title' => 'x', 'description' => 'y'])
            ->assertCreated()->json('data.id');

        [, $supervisorToken] = $this->supervisorWithToken();

        foreach (['verified', 'in_progress', 'resolved', 'closed'] as $status) {
            $this->withToken($supervisorToken)
                ->patchJson("/api/v1/admin/incidents/{$id}/status", ['status' => $status])
                ->assertOk();
        }

        $this->withToken($supervisorToken)
            ->patchJson("/api/v1/admin/incidents/{$id}/status", [
                'status' => 'in_progress',
                'note' => 'Dibuka kembali setelah klarifikasi.',
            ])
            ->assertOk()
            ->assertJsonPath('data.closed_at', null)
            ->assertJsonPath('data.resolved_at', null);
    }

    public function test_transition_matrix_matches_q01_decision(): void
    {
        $this->assertSame([
            'submitted' => ['verified', 'rejected'],
            'verified' => ['in_progress', 'rejected'],
            'in_progress' => ['resolved'],
            'resolved' => ['closed', 'in_progress'],
            'closed' => ['in_progress'],
            'rejected' => ['submitted'],
        ], IncidentService::TRANSITIONS);
    }

    public function test_status_transition_matrix_is_enforced(): void
    {
        [$reporter, $token] = $this->guardWithToken();
        $id = $this->withToken($token)
            ->postJson('/api/v1/incidents', ['title' => 'x', 'description' => 'y'])
            ->assertCreated()->json('data.id');

        [, $supervisorToken] = $this->supervisorWithToken();

        $this->withToken($supervisorToken)
            ->patchJson("/api/v1/admin/incidents/{$id}/status", ['status' => 'resolved'])
            ->assertStatus(422)
            ->assertJsonPath('code', 'INVALID_STATUS_TRANSITION');

        $this->withToken($supervisorToken)
            ->patchJson("/api/v1/admin/incidents/{$id}/status", ['status' => 'verified'])
            ->assertOk();
    }

    public function test_reject_and_reopen_require_a_reason(): void
    {
        [$reporter, $token] = $this->guardWithToken();
        $id = $this->withToken($token)
            ->postJson('/api/v1/incidents', ['title' => 'x', 'description' => 'y'])
            ->assertCreated()->json('data.id');

        [, $supervisorToken] = $this->supervisorWithToken();

        $this->withToken($supervisorToken)
            ->patchJson("/api/v1/admin/incidents/{$id}/status", ['status' => 'rejected'])
            ->assertStatus(422)
            ->assertJsonPath('code', 'STATUS_REASON_REQUIRED');

        $this->withToken($supervisorToken)
            ->patchJson("/api/v1/admin/incidents/{$id}/status", [
                'status' => 'rejected',
                'note' => 'Laporan duplikat.',
            ])->assertOk();

        $this->withToken($supervisorToken)
            ->patchJson("/api/v1/admin/incidents/{$id}/status", ['status' => 'submitted'])
            ->assertStatus(422)
            ->assertJsonPath('code', 'STATUS_REASON_REQUIRED');

        $this->withToken($supervisorToken)
            ->patchJson("/api/v1/admin/incidents/{$id}/status", [
                'status' => 'submitted',
                'note' => 'Laporan dibuka kembali.',
            ])->assertOk();
    }

    public function test_detail_exposes_allowed_status_transitions(): void
    {
        [$reporter, $token] = $this->guardWithToken();
        $id = $this->withToken($token)
            ->postJson('/api/v1/incidents', ['title' => 'x', 'description' => 'y'])
            ->assertCreated()->json('data.id');

        [, $supervisorToken] = $this->supervisorWithToken();

        $this->withToken($supervisorToken)
            ->getJson("/api/v1/incidents/{$id}")
            ->assertOk()
            ->assertJsonPath('data.allowed_status_transitions', ['verified', 'rejected']);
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
