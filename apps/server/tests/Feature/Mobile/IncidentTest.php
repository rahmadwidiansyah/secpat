<?php

namespace Tests\Feature\Mobile;

use App\Models\Building;
use App\Models\BuildingFloor;
use App\Models\BuildingRoom;
use App\Models\Device;
use App\Models\Incident;
use App\Models\IncidentPriority;
use App\Models\IncidentRecipient;
use App\Models\MediaAsset;
use App\Models\ScheduleAssignment;
use App\Models\User;
use Illuminate\Support\Str;

class IncidentTest extends MobileTestCase
{
    public function test_guard_can_create_an_incident_and_server_issues_a_report_number(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        ['assignment' => $assignment] = $this->publishedAssignment($guard);
        $dutyId = $this->startDuty($token, $assignment->id);

        $response = $this->withToken($token)
            ->postJson('/api/v1/incidents', [
                'title' => 'Pintu belakang terbuka',
                'description' => 'Pintu ditemukan terbuka tanpa jejak.',
                'priority' => 'urgent',
                'duty_session_id' => $dutyId,
                'occurred_at_device' => now()->toIso8601String(),
            ])
            ->assertCreated()
            ->assertJsonPath('data.status', 'submitted');

        $number = $response->json('data.report_number');
        $this->assertNotNull($number);
        // INS/YYYY/MM/NNN
        $this->assertMatchesRegularExpression('#^INS/\d{4}/\d{2}/\d{3}$#', $number);

        $this->assertDatabaseHas('incidents', [
            'id' => $response->json('data.id'),
            'report_number' => $number,
            'reporter_user_id' => $guard->id,
        ]);
    }

    public function test_guard_can_reference_a_room_on_an_incident(): void
    {
        [, , $token] = $this->guardWithDevice();
        $building = Building::create(['code' => 'GPO', 'name' => 'Gedung GPO']);
        $floor = BuildingFloor::create([
            'building_id' => $building->id,
            'floor_code' => 'L1',
            'floor_number' => 1,
            'name' => 'Lantai 1',
        ]);
        $room = BuildingRoom::create([
            'floor_id' => $floor->id,
            'room_code' => 'TU',
            'name' => 'Tata Usaha',
        ]);

        $response = $this->withToken($token)
            ->postJson('/api/v1/incidents', [
                ...$this->incidentPayload(),
                'room_id' => $room->id,
            ])
            ->assertCreated();

        $this->assertDatabaseHas('incidents', [
            'id' => $response->json('data.id'),
            'room_id' => $room->id,
        ]);

        $this->withToken($token)
            ->getJson('/api/v1/incidents/'.$response->json('data.id'))
            ->assertOk()
            ->assertJsonPath('data.room.id', $room->id);
    }

    public function test_report_numbers_increment_transactionally(): void
    {
        [$guard, , $token] = $this->guardWithDevice();

        $first = $this->withToken($token)->postJson('/api/v1/incidents', $this->incidentPayload())->assertCreated()->json('data.report_number');
        $second = $this->withToken($token)->postJson('/api/v1/incidents', $this->incidentPayload())->assertCreated()->json('data.report_number');

        $this->assertNotSame($first, $second);

        $suffixFirst = (int) substr($first, -3);
        $suffixSecond = (int) substr($second, -3);
        $this->assertSame($suffixFirst + 1, $suffixSecond);
    }

    public function test_urgent_incident_snapshots_active_duty_sessions_excluding_the_reporter(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        ['assignment' => $assignment] = $this->publishedAssignment($guard);
        $dutyId = $this->startDuty($token, $assignment->id);

        // A second on-duty guard who should receive the broadcast.
        [$otherGuard, $otherDevice] = $this->guardWithDevice();
        $otherAssignment = $this->publishedAssignment($otherGuard)['assignment'];
        $otherDutyId = $this->startDutyFor($otherGuard, $otherAssignment->id);

        $response = $this->withToken($token)
            ->postJson('/api/v1/incidents', [
                'title' => 'Darurat',
                'description' => 'Situasi darurat di lokasi.',
                'priority' => 'urgent',
                'duty_session_id' => $dutyId,
            ])
            ->assertCreated();

        $incidentId = $response->json('data.id');

        // Reporter is not a recipient; other on-duty guard is.
        $this->assertDatabaseMissing('incident_recipients', ['incident_id' => $incidentId, 'user_id' => $guard->id]);
        $this->assertDatabaseHas('incident_recipients', [
            'incident_id' => $incidentId,
            'user_id' => $otherGuard->id,
            'duty_session_id' => $otherDutyId,
            'notification_status' => 'queued',
        ]);

        // And a urgent sync change was recorded.
        $this->assertDatabaseHas('sync_changes', ['entity_type' => 'incident', 'entity_id' => $incidentId]);
    }

    public function test_non_urgent_incident_does_not_create_recipients(): void
    {
        [$guard, , $token] = $this->guardWithDevice();

        $id = $this->withToken($token)
            ->postJson('/api/v1/incidents', ['title' => 'x', 'description' => 'y', 'priority' => 'medium'])
            ->assertCreated()->json('data.id');

        $this->assertDatabaseCount('incident_recipients', 0);
    }

    public function test_acknowledgement_does_not_change_incident_status(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        ['assignment' => $assignment] = $this->publishedAssignment($guard);
        $dutyId = $this->startDuty($token, $assignment->id);

        // Make guard on-duty so they become an urgent recipient, then a second
        // guard reports the urgent incident.
        [$reporter, , $reporterToken] = $this->guardWithDevice();
        $reporterAssignment = $this->publishedAssignment($reporter)['assignment'];
        $reporterDuty = $this->startDutyFor($reporter, $reporterAssignment->id);

        $incidentId = $this->withToken($reporterToken)
            ->postJson('/api/v1/incidents', ['title' => 'Darurat', 'description' => 'x', 'priority' => 'urgent', 'duty_session_id' => $reporterDuty])
            ->assertCreated()->json('data.id');

        // Guard acknowledges.
        $this->withToken($token)
            ->postJson("/api/v1/incidents/{$incidentId}/acknowledge", ['note' => 'Saya datang.'])
            ->assertOk();

        $this->assertDatabaseHas('incident_recipients', [
            'incident_id' => $incidentId,
            'user_id' => $guard->id,
        ]);

        $ack = IncidentRecipient::where('incident_id', $incidentId)->where('user_id', $guard->id)->first();
        $this->assertNotNull($ack->acknowledged_at);

        $this->assertSame('submitted', Incident::find($incidentId)->status);
    }

    public function test_every_guard_and_supervisor_sees_all_incidents(): void
    {
        [$guardA, , $tokenA] = $this->guardWithDevice();
        [$guardB, , $tokenB] = $this->guardWithDevice();

        $this->withToken($tokenB)->postJson('/api/v1/incidents', ['title' => 'B', 'description' => 'x', 'priority' => 'medium'])->assertCreated();
        $this->withToken($tokenA)->postJson('/api/v1/incidents', ['title' => 'A', 'description' => 'x', 'priority' => 'low'])->assertCreated();

        $aTitles = $this->withToken($tokenA)->getJson('/api/v1/incidents')->assertOk()->json('data.*.title');
        $this->assertEqualsCanonicalizing(['A', 'B'], $aTitles);

        $bTitles = $this->withToken($tokenB)->getJson('/api/v1/incidents')->assertOk()->json('data.*.title');
        $this->assertEqualsCanonicalizing(['A', 'B'], $bTitles);

        [$sup, $supToken] = $this->supervisorWithToken();
        $all = $this->withToken($supToken)->getJson('/api/v1/incidents')->assertOk()->json('data.*.title');
        $this->assertEqualsCanonicalizing(['A', 'B'], $all);
    }

    public function test_guard_can_view_foreign_incident_detail_with_chronology_and_media(): void
    {
        [$reporter, , $reporterToken] = $this->guardWithDevice();
        $incidentId = $this->withToken($reporterToken)
            ->postJson('/api/v1/incidents', ['title' => 'Atap bocor', 'description' => 'Air menetes.', 'priority' => 'medium'])
            ->assertCreated()->json('data.id');

        [$otherGuard, , $otherToken] = $this->guardWithDevice();

        $this->withToken($otherToken)
            ->getJson("/api/v1/incidents/{$incidentId}")
            ->assertOk()
            ->assertJsonPath('data.title', 'Atap bocor')
            ->assertJsonPath('data.can_acknowledge', false)
            ->assertJsonStructure(['data' => ['actions', 'attachments', 'recipients']]);
    }

    public function test_can_acknowledge_is_true_only_for_unacknowledged_recipient_of_urgent_incident(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        $incidentId = $this->withToken($token)
            ->postJson('/api/v1/incidents', ['title' => 'Darurat', 'description' => 'x', 'priority' => 'urgent'])
            ->assertCreated()->json('data.id');

        $recipient = $this->guardUser();
        IncidentRecipient::create([
            'incident_id' => $incidentId,
            'user_id' => $recipient->id,
            'notification_status' => 'sent',
            'queued_at' => now(),
            'sent_at' => now(),
        ]);

        $recipientToken = $recipient->createToken('test')->plainTextToken;
        $this->withToken($recipientToken)
            ->getJson("/api/v1/incidents/{$incidentId}")
            ->assertOk()
            ->assertJsonPath('data.can_acknowledge', true);

        $this->withToken($recipientToken)
            ->postJson("/api/v1/incidents/{$incidentId}/acknowledge", ['note' => 'Siap'])
            ->assertOk();

        $this->withToken($recipientToken)
            ->getJson("/api/v1/incidents/{$incidentId}")
            ->assertOk()
            ->assertJsonPath('data.can_acknowledge', false);

        $other = $this->guardUser();
        $otherToken = $other->createToken('test')->plainTextToken;
        $this->withToken($otherToken)
            ->postJson("/api/v1/incidents/{$incidentId}/acknowledge")
            ->assertForbidden();
    }

    public function test_supervisor_can_change_priority_with_reason_and_it_is_logged(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        $id = $this->withToken($token)->postJson('/api/v1/incidents', ['title' => 'x', 'description' => 'y', 'priority' => 'medium'])->assertCreated()->json('data.id');

        [$sup, $supToken] = $this->supervisorWithToken();
        $urgent = IncidentPriority::where('code', 'urgent')->first();

        $this->withToken($supToken)
            ->patchJson("/api/v1/admin/incidents/{$id}/priority", ['priority_id' => $urgent->id, 'reason' => 'Ditemukan pelaku aktif'])
            ->assertOk()
            ->assertJsonPath('data.priority_id', $urgent->id);

        $this->assertDatabaseHas('incident_actions', ['incident_id' => $id, 'action_type' => 'priority_changed']);
        $this->assertDatabaseHas('audit_logs', ['action' => 'incident.priority_changed']);
    }

    public function test_supervisor_can_generate_versioned_pdf_documents(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        $incidentId = $this->withToken($token)
            ->postJson('/api/v1/incidents', ['title' => 'Lampu rusak', 'description' => 'Koridor gelap.'])
            ->assertCreated()
            ->json('data.id');

        [, $supervisorToken] = $this->supervisorWithToken();

        $first = $this->withToken($supervisorToken)
            ->postJson("/api/v1/admin/incidents/{$incidentId}/documents")
            ->assertCreated()
            ->assertJsonPath('data.version', 1)
            ->assertJsonPath('data.status', 'published');

        $this->assertDatabaseHas('incident_documents', [
            'incident_id' => $incidentId,
            'version' => 1,
            'status' => 'published',
        ]);

        $this->withToken($supervisorToken)
            ->postJson("/api/v1/admin/incidents/{$incidentId}/documents")
            ->assertCreated()
            ->assertJsonPath('data.version', 2);

        $this->assertDatabaseHas('incident_documents', [
            'incident_id' => $incidentId,
            'version' => 1,
            'status' => 'superseded',
        ]);
        $this->assertDatabaseHas('incident_documents', [
            'incident_id' => $incidentId,
            'version' => 2,
            'status' => 'published',
        ]);

        $documentId = $first->json('data.id');
        $this->withToken($supervisorToken)
            ->get("/api/v1/admin/documents/{$documentId}/download")
            ->assertOk()
            ->assertHeader('content-type', 'application/pdf');
    }

    public function test_priority_change_requires_a_reason(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        $id = $this->withToken($token)->postJson('/api/v1/incidents', ['title' => 'x', 'description' => 'y'])->assertCreated()->json('data.id');

        [, $supToken] = $this->supervisorWithToken();

        $this->withToken($supToken)
            ->patchJson("/api/v1/admin/incidents/{$id}/priority", ['priority' => 'urgent'])
            ->assertStatus(422);
    }

    public function test_supervisor_can_set_status_assign_and_add_action(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        $id = $this->withToken($token)->postJson('/api/v1/incidents', ['title' => 'x', 'description' => 'y'])->assertCreated()->json('data.id');

        [, $supToken] = $this->supervisorWithToken();

        $this->withToken($supToken)->patchJson("/api/v1/admin/incidents/{$id}/status", ['status' => 'verified'])->assertOk();
        $this->withToken($supToken)->patchJson("/api/v1/admin/incidents/{$id}/status", ['status' => 'in_progress'])->assertOk()->assertJsonPath('data.status', 'in_progress');
        $this->withToken($supToken)->postJson("/api/v1/admin/incidents/{$id}/assignments", ['assigned_to_user_id' => $guard->id])->assertCreated();
        $this->withToken($supToken)->postJson("/api/v1/admin/incidents/{$id}/actions", ['action_type' => 'note', 'note' => 'Sudah dicek.'])->assertCreated();

        // Supervisor can resolve directly.
        $this->withToken($supToken)->patchJson("/api/v1/admin/incidents/{$id}/status", ['status' => 'resolved'])->assertOk()->assertJsonPath('data.status', 'resolved');
        $this->assertDatabaseHas('incident_actions', ['incident_id' => $id, 'action_type' => 'status_changed']);
    }

    public function test_invalid_status_is_rejected(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        $id = $this->withToken($token)->postJson('/api/v1/incidents', ['title' => 'x', 'description' => 'y'])->assertCreated()->json('data.id');
        [, $supToken] = $this->supervisorWithToken();

        $this->withToken($supToken)->patchJson("/api/v1/admin/incidents/{$id}/status", ['status' => 'flying'])->assertStatus(422);
    }

    public function test_urgent_inbox_lists_unacknowledged_urgent_for_recipient(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        $this->publishedAssignment($guard);
        $assignment = ScheduleAssignment::latest('created_at')->first();
        $dutyId = $this->startDuty($token, $assignment->id);

        [$reporter, , $reporterToken] = $this->guardWithDevice();
        $ra = $this->publishedAssignment($reporter)['assignment'];
        $rd = $this->startDutyFor($reporter, $ra->id);

        $id = $this->withToken($reporterToken)
            ->postJson('/api/v1/incidents', ['title' => 'Darurat', 'description' => 'x', 'priority' => 'urgent', 'duty_session_id' => $rd])
            ->assertCreated()->json('data.id');

        $urgent = $this->withToken($token)->getJson('/api/v1/incidents/urgent')->assertOk()->json('data');
        $this->assertNotEmpty($urgent);
        $this->assertSame($id, $urgent[0]['id']);
        $this->assertSame(1, $urgent[0]['recipients_total']);
        $this->assertSame(0, $urgent[0]['recipients_acknowledged']);
        $this->assertTrue($urgent[0]['can_acknowledge']);

        $list = $this->withToken($token)->getJson('/api/v1/incidents')->assertOk()->json('data');
        $listed = collect($list)->firstWhere('id', $id);
        $this->assertNotNull($listed);
        $this->assertSame(1, $listed['recipients_total']);
        $this->assertSame(0, $listed['recipients_acknowledged']);
        $this->assertTrue($listed['can_acknowledge']);
    }

    public function test_incident_media_ids_create_attachments(): void
    {
        [$guard, , $token] = $this->guardWithDevice();

        $media = MediaAsset::create([
            'uploaded_by_user_id' => $guard->id,
            'storage_disk' => 'local',
            'storage_key' => 'media/test.jpg',
            'original_filename' => 'test.jpg',
            'mime_type' => 'image/jpeg',
            'size_bytes' => 10,
            'sha256' => str_repeat('a', 64),
            'storage_status' => 'stored',
        ]);

        $id = $this->withToken($token)
            ->postJson('/api/v1/incidents', [
                'title' => 'x',
                'description' => 'y',
                'media_ids' => [$media->id],
            ])->assertCreated()->json('data.id');

        $this->assertDatabaseHas('incident_attachments', [
            'incident_id' => $id,
            'media_asset_id' => $media->id,
            'attachment_type' => 'incident_photo',
        ]);
    }

    public function test_admin_action_media_ids_create_action_media(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        $id = $this->withToken($token)->postJson('/api/v1/incidents', ['title' => 'x', 'description' => 'y'])->assertCreated()->json('data.id');

        $media = MediaAsset::create([
            'uploaded_by_user_id' => $guard->id,
            'storage_disk' => 'local',
            'storage_key' => 'media/resolution.jpg',
            'original_filename' => 'resolution.jpg',
            'mime_type' => 'image/jpeg',
            'size_bytes' => 10,
            'sha256' => str_repeat('b', 64),
            'storage_status' => 'stored',
        ]);

        [$sup, $supToken] = $this->supervisorWithToken();

        // resolution media uploaded by the supervisor who records the action
        $media->forceFill(['uploaded_by_user_id' => $sup->id])->save();

        $this->withToken($supToken)
            ->postJson("/api/v1/admin/incidents/{$id}/actions", [
                'action_type' => 'resolved',
                'media_ids' => [$media->id],
            ])->assertCreated();

        $this->assertDatabaseHas('incident_action_media', ['media_asset_id' => $media->id]);
    }

    private function incidentPayload(): array
    {
        return ['title' => 'x', 'description' => 'y', 'priority' => 'medium'];
    }

    private function startDuty(string $token, string $assignmentId): string
    {
        return $this->withToken($token)->postJson('/api/v1/duty-sessions/start', ['assignment_id' => $assignmentId])->assertCreated()->json('data.id');
    }

    private function startDutyFor(User $guard, string $assignmentId): string
    {
        $device = Device::where('user_id', $guard->id)
            ->where('status', 'active')
            ->first() ?? Device::create([
                'user_id' => $guard->id,
                'device_uuid' => (string) Str::uuid(),
                'device_name' => 'Other',
                'status' => 'active',
                'registered_at' => now(),
            ]);
        $token = $this->tokenFor($guard, ['role:guard', 'device:'.$device->id]);

        return $this->startDuty($token, $assignmentId);
    }
}
