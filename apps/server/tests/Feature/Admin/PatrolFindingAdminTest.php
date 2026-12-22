<?php

namespace Tests\Feature\Admin;

use App\Models\Device;
use App\Models\Incident;
use App\Models\IncidentAttachment;
use App\Models\IncidentPriority;
use App\Models\MediaAsset;
use App\Models\PatrolFinding;
use App\Models\PatrolSession;
use Illuminate\Support\Str;
use Tests\Feature\Mobile\MobileTestCase;

class PatrolFindingAdminTest extends MobileTestCase
{
    public function test_admin_patrol_detail_lists_findings_with_context_photos_and_excludes_finding_media_from_unlinked_media(): void
    {
        [$guard, $device, $token] = $this->guardWithDevice();
        ['assignment' => $assignment, 'checkpoints' => $checkpoints] = $this->publishedAssignment($guard, ['checkpoint_count' => 1]);
        $patrolId = $this->startPatrol($token, $assignment->id);
        $findingPhotoId = $this->createStoredMedia($guard->id, $device->id);
        $unrelatedMediaId = $this->createStoredMedia($guard->id, $device->id);

        $findingId = $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/findings", [
                'finding_id' => (string) Str::uuid(),
                'note' => 'Jendela lantai dua terbuka.',
                'urgency' => 'high',
                'handling_status' => 'open',
                'checkpoint_id' => $checkpoints[0]->id,
                'photo_media_ids' => [$findingPhotoId],
            ])
            ->assertCreated()
            ->json('data.id');

        $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/findings", [
                'finding_id' => (string) Str::uuid(),
                'note' => 'Lampu gudang mati.',
                'urgency' => 'low',
                'handling_status' => 'resolved',
                'resolution_note' => 'Diganti langsung.',
                'resolution_photo_media_ids' => [$this->createStoredMedia($guard->id, $device->id)],
            ])
            ->assertCreated();

        [, $supervisorToken] = $this->supervisorWithToken();

        $response = $this->withToken($supervisorToken)
            ->getJson("/api/v1/admin/patrol-sessions/{$patrolId}")
            ->assertOk()
            ->assertJsonCount(2, 'data.findings');

        $findings = collect($response->json('data.findings'));
        $first = $findings->firstWhere('id', $findingId);
        $this->assertNotNull($first);
        $this->assertSame($patrolId, $first['patrol_session_id']);
        $this->assertSame('manual', $first['source']);
        $this->assertSame('Jendela lantai dua terbuka.', $first['note']);
        $this->assertSame('high', $first['urgency']);
        $this->assertSame('open', $first['handling_status']);
        $this->assertSame($checkpoints[0]->id, $first['checkpoint_id']);
        $this->assertSame(\App\Models\PatrolSessionCheckpoint::where('patrol_session_id', $patrolId)->firstOrFail()->checkpoint_name_snapshot, $first['checkpoint_name']);
        $this->assertNotNull($first['checkpoint']);
        $this->assertSame(1, $first['photo_count']);
        $this->assertSame($findingPhotoId, $first['photos'][0]['media_id']);
        $this->assertSame('finding_photo', $first['photos'][0]['media_role']);
        $this->assertSame("/api/v1/evidences/{$findingPhotoId}/download", $first['photos'][0]['download_path']);
        $this->assertArrayNotHasKey('storage_key', $first['photos'][0]);
        $this->assertTrue($first['can_promote']);
        $this->assertNull($first['incident']);

        $resolved = $findings->firstWhere('id', '!=', $findingId);
        $this->assertNotNull($resolved);
        $this->assertSame('resolved', $resolved['handling_status']);
        $this->assertSame('Diganti langsung.', $resolved['resolution_note']);
        $this->assertNotNull($resolved['resolved_at']);
        $this->assertFalse($resolved['can_promote']);

        $unlinked = collect($response->json('data.unlinked_media'));
        $this->assertTrue($unlinked->contains('media_id', $unrelatedMediaId));
        $this->assertFalse($unlinked->contains('media_id', $findingPhotoId));
    }

    public function test_promoting_open_finding_creates_one_linked_incident_without_duplicating_media_and_second_promotion_is_rejected(): void
    {
        [$guard, $device, $token] = $this->guardWithDevice();
        ['assignment' => $assignment, 'checkpoints' => $checkpoints] = $this->publishedAssignment($guard, ['checkpoint_count' => 1]);
        $patrolId = $this->startPatrol($token, $assignment->id);
        $photoId = $this->createStoredMedia($guard->id, $device->id);
        $mediaCountBefore = MediaAsset::count();

        $findingId = $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/findings", [
                'finding_id' => (string) Str::uuid(),
                'note' => 'Pagar belakang rusak.',
                'urgency' => 'high',
                'handling_status' => 'open',
                'checkpoint_id' => $checkpoints[0]->id,
                'photo_media_ids' => [$photoId],
                'occurred_at_device' => '2026-12-22 08:30:00',
                'latitude' => -6.2,
                'longitude' => 106.8,
                'gps_accuracy_m' => 9.5,
            ])
            ->assertCreated()
            ->json('data.id');

        // Unpromoted finding must not leak into any incident surface.
        $this->withToken($token)
            ->getJson('/api/v1/incidents')
            ->assertOk()
            ->assertJsonCount(0, 'data');
        $this->withToken($token)
            ->getJson('/api/v1/incidents/urgent')
            ->assertOk()
            ->assertJsonCount(0, 'data');
        [$supervisor, $supervisorToken] = $this->supervisorWithToken();
        $this->withToken($supervisorToken)
            ->getJson('/api/v1/admin/incidents')
            ->assertOk()
            ->assertJsonCount(0, 'data');
        $this->withToken($supervisorToken)
            ->getJson('/api/v1/admin/overview')
            ->assertOk()
            ->assertJsonPath('data.urgent.active_count', 0);
        $this->assertDatabaseCount('incidents', 0);

        $promotion = $this->withToken($supervisorToken)
            ->postJson("/api/v1/admin/patrol-sessions/{$patrolId}/findings/{$findingId}/promote")
            ->assertOk()
            ->assertJsonPath('data.id', $findingId)
            ->assertJsonPath('data.can_promote', false)
            ->assertJsonPath('data.incident.title', 'Temuan patroli: Pagar belakang rusak.')
            ->assertJsonPath('data.incident.status', 'submitted');

        $incidentId = $promotion->json('data.incident.id');
        $reportNumber = $promotion->json('data.incident.report_number');
        $this->assertTrue(Str::isUuid($incidentId));
        $this->assertMatchesRegularExpression('#^INS/\d{4}/\d{2}/\d{3}$#', $reportNumber);

        $finding = PatrolFinding::findOrFail($findingId);
        $this->assertSame($incidentId, $finding->incident_id);
        $this->assertSame('open', $finding->handling_status);
        $this->assertDatabaseHas('patrol_finding_media', [
            'patrol_finding_id' => $findingId,
            'media_asset_id' => $photoId,
            'media_role' => 'finding_photo',
        ]);

        $session = PatrolSession::findOrFail($patrolId);
        $incident = Incident::with('priority')->findOrFail($incidentId);
        $this->assertSame($guard->id, $incident->reporter_user_id);
        $this->assertSame($patrolId, $incident->patrol_session_id);
        $this->assertSame($session->duty_session_id, $incident->duty_session_id);
        $this->assertSame($checkpoints[0]->id, $incident->checkpoint_id);
        $this->assertSame($checkpoints[0]->zone_id, $incident->zone_id);
        $this->assertSame(\App\Models\Zone::findOrFail($checkpoints[0]->zone_id)->building_id, $incident->building_id);
        $this->assertSame('Temuan patroli: Pagar belakang rusak.', $incident->title);
        $this->assertSame('Pagar belakang rusak.', $incident->description);
        $this->assertSame('high', $incident->priority?->code);
        $this->assertSame('submitted', $incident->status);
        $this->assertSame('2026-12-22 08:30:00', $incident->occurred_at_device?->format('Y-m-d H:i:s'));
        $this->assertSame('-6.2000000', (string) $incident->latitude);
        $this->assertSame('106.8000000', (string) $incident->longitude);
        $this->assertDatabaseHas('incident_attachments', [
            'incident_id' => $incidentId,
            'media_asset_id' => $photoId,
            'attachment_type' => 'incident_photo',
        ]);
        $this->assertSame($mediaCountBefore, MediaAsset::count());
        $this->assertDatabaseCount('incident_attachments', 1);
        $this->assertDatabaseCount('incidents', 1);

        $this->assertDatabaseHas('sync_changes', ['entity_type' => 'incident', 'entity_id' => $incidentId]);
        $this->assertDatabaseHas('sync_changes', ['entity_type' => 'patrol_finding', 'entity_id' => $findingId]);
        $this->assertDatabaseHas('audit_logs', [
            'action' => 'patrol.finding_promoted',
            'subject_id' => $findingId,
            'actor_user_id' => $supervisor->id,
        ]);
        $this->assertDatabaseHas('audit_logs', [
            'action' => 'incident.created',
            'subject_id' => $incidentId,
            'actor_user_id' => $supervisor->id,
        ]);

        // Now visible in incident surfaces with a single linked record.
        $this->withToken($supervisorToken)
            ->getJson('/api/v1/admin/incidents')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.id', $incidentId);
        $this->withToken($this->tokenFor($guard, ['role:guard', 'device:'.$device->id]))
            ->getJson('/api/v1/incidents')
            ->assertOk()
            ->assertJsonCount(1, 'data');
        // High priority is not the urgent broadcast priority.
        $this->assertDatabaseCount('incident_recipients', 0);

        $detail = $this->withToken($supervisorToken)
            ->getJson("/api/v1/admin/patrol-sessions/{$patrolId}")
            ->assertOk();
        $findingPayload = collect($detail->json('data.findings'))->firstWhere('id', $findingId);
        $this->assertSame($incidentId, $findingPayload['incident']['id']);
        $this->assertSame($reportNumber, $findingPayload['incident']['report_number']);
        $this->assertSame('Temuan patroli: Pagar belakang rusak.', $findingPayload['incident']['title']);
        $this->assertSame('submitted', $findingPayload['incident']['status']);
        $this->assertFalse($findingPayload['can_promote']);

        // Promoting again is rejected and leaves exactly one incident/attachment.
        $this->withToken($supervisorToken)
            ->postJson("/api/v1/admin/patrol-sessions/{$patrolId}/findings/{$findingId}/promote")
            ->assertStatus(422)
            ->assertJsonPath('code', 'FINDING_ALREADY_PROMOTED');

        $this->assertDatabaseCount('incidents', 1);
        $this->assertDatabaseCount('incident_attachments', 1);
        $this->assertSame($mediaCountBefore, MediaAsset::count());
        $this->assertSame($incidentId, IncidentAttachment::firstOrFail()->incident_id);
    }

    public function test_promoting_urgent_finding_broadcasts_to_other_active_duty_guards_not_reporter(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        ['assignment' => $assignment] = $this->publishedAssignment($guard, ['checkpoint_count' => 1]);
        $patrolId = $this->startPatrol($token, $assignment->id);

        [$otherGuard] = $this->guardWithDevice();
        $otherAssignment = $this->publishedAssignment($otherGuard)['assignment'];
        $this->startDutyForGuard($otherGuard, $otherAssignment->id);

        $findingId = $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/findings", [
                'finding_id' => (string) Str::uuid(),
                'note' => 'Ada orang tidak dikenal di area parkir.',
                'urgency' => 'urgent',
            ])
            ->assertCreated()
            ->json('data.id');

        [, $supervisorToken] = $this->supervisorWithToken();
        $incidentId = $this->withToken($supervisorToken)
            ->postJson("/api/v1/admin/patrol-sessions/{$patrolId}/findings/{$findingId}/promote")
            ->assertOk()
            ->json('data.incident.id');

        $priority = IncidentPriority::where('code', 'urgent')->firstOrFail();
        $this->assertDatabaseHas('incidents', ['id' => $incidentId, 'priority_id' => $priority->id]);
        $this->assertDatabaseMissing('incident_recipients', ['incident_id' => $incidentId, 'user_id' => $guard->id]);
        $this->assertDatabaseHas('incident_recipients', [
            'incident_id' => $incidentId,
            'user_id' => $otherGuard->id,
            'notification_status' => 'queued',
        ]);
        $this->assertDatabaseHas('sync_changes', ['entity_type' => 'incident', 'entity_id' => $incidentId]);
    }

    public function test_resolved_finding_cannot_be_promoted_and_guard_cannot_promote(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        ['assignment' => $assignment, 'checkpoints' => $checkpoints] = $this->publishedAssignment($guard, ['checkpoint_count' => 1]);
        $patrolId = $this->startPatrol($token, $assignment->id);

        $findingId = $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/findings", [
                'finding_id' => (string) Str::uuid(),
                'note' => 'Sudah selesai.',
                'urgency' => 'low',
                'handling_status' => 'resolved',
                'resolution_note' => 'Sudah diperbaiki.',
            ])
            ->assertCreated()
            ->json('data.id');

        [, $supervisorToken] = $this->supervisorWithToken();
        $this->withToken($supervisorToken)
            ->postJson("/api/v1/admin/patrol-sessions/{$patrolId}/findings/{$findingId}/promote")
            ->assertStatus(422)
            ->assertJsonPath('code', 'FINDING_NOT_OPEN');

        // Guard cannot even reach the admin endpoint.
        $this->withToken($token)
            ->postJson("/api/v1/admin/patrol-sessions/{$patrolId}/findings/{$findingId}/promote")
            ->assertForbidden();

        $this->assertDatabaseCount('incidents', 0);

        // A finding from another patrol session is not found under this route.
        $openFindingId = $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/findings", [
                'finding_id' => (string) Str::uuid(),
                'note' => 'Masih terbuka.',
                'urgency' => 'low',
            ])
            ->assertCreated()
            ->json('data.id');
        $foreignPatrol = PatrolSession::create([
            'duty_session_id' => PatrolSession::findOrFail($patrolId)->duty_session_id,
            'guard_user_id' => $guard->id,
            'route_id' => PatrolSession::findOrFail($patrolId)->route_id,
            'route_version_snapshot' => 1,
            'run_number' => 99,
            'sequence_mode_snapshot' => 'fixed',
            'started_at_server' => now(),
            'status' => 'completed',
        ]);
        $this->withToken($supervisorToken)
            ->postJson("/api/v1/admin/patrol-sessions/{$foreignPatrol->id}/findings/{$openFindingId}/promote")
            ->assertStatus(404)
            ->assertJsonPath('code', 'FINDING_NOT_FOUND');

        $this->assertDatabaseCount('incidents', 0);
    }

    private function startPatrol(string $token, string $assignmentId): string
    {
        $dutyId = $this->withToken($token)
            ->postJson('/api/v1/duty-sessions/start', ['assignment_id' => $assignmentId])
            ->assertCreated()
            ->json('data.id');

        return $this->withToken($token)
            ->postJson('/api/v1/patrol-sessions', ['duty_session_id' => $dutyId])
            ->assertCreated()
            ->json('data.id');
    }

    private function startDutyForGuard($guard, string $assignmentId): string
    {
        $device = Device::where('user_id', $guard->id)->firstOrFail();
        $token = $this->tokenFor($guard, ['role:guard', 'device:'.$device->id]);

        return $this->withToken($token)
            ->postJson('/api/v1/duty-sessions/start', ['assignment_id' => $assignmentId])
            ->assertCreated()
            ->json('data.id');
    }

    private function createStoredMedia(string $userId, string $deviceId): string
    {
        $media = MediaAsset::create([
            'uploaded_by_user_id' => $userId,
            'device_id' => $deviceId,
            'storage_disk' => 'local',
            'storage_key' => 'media/'.Str::uuid().'/finding.jpg',
            'original_filename' => 'finding.jpg',
            'mime_type' => 'image/jpeg',
            'size_bytes' => 128,
            'sha256' => hash('sha256', (string) Str::uuid()),
            'storage_status' => 'stored',
            'received_at_server' => now(),
            'captured_at_device' => now(),
        ]);

        return $media->id;
    }
}
