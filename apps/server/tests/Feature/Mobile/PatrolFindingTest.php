<?php

namespace Tests\Feature\Mobile;

use App\Models\CheckpointChecklistItem;
use App\Models\Device;
use App\Models\MediaAsset;
use App\Models\PatrolEvent;
use App\Models\PatrolFinding;
use App\Models\PatrolSession;
use App\Models\Zone;
use Illuminate\Support\Str;
use Illuminate\Testing\TestResponse;

class PatrolFindingTest extends MobileTestCase
{
    public function test_guard_can_record_manual_open_finding_outside_checkpoint_with_photo_and_idempotent_retry(): void
    {
        [$guard, $device, $token] = $this->guardWithDevice();
        ['assignment' => $assignment] = $this->publishedAssignment($guard, ['checkpoint_count' => 1]);
        $patrolId = $this->startPatrol($token, $assignment->id);
        $mediaId = $this->createStoredMedia($guard->id, $device->id);
        $findingId = (string) Str::uuid();

        $payload = [
            'finding_id' => $findingId,
            'note' => 'Pintu gudang tidak terkunci.',
            'urgency' => 'high',
            'handling_status' => 'open',
            'photo_media_ids' => [$mediaId],
            'occurred_at_device' => now()->toIso8601String(),
            'latitude' => -6.2,
            'longitude' => 106.8,
            'gps_accuracy_m' => 7.5,
        ];

        $created = $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/findings", $payload)
            ->assertCreated()
            ->assertJsonPath('data.status', 'accepted')
            ->assertJsonPath('data.client_finding_uuid', $findingId)
            ->assertJsonPath('data.patrol_session_id', $patrolId)
            ->assertJsonPath('data.source', 'manual')
            ->assertJsonPath('data.note', 'Pintu gudang tidak terkunci.')
            ->assertJsonPath('data.urgency', 'high')
            ->assertJsonPath('data.handling_status', 'open')
            ->assertJsonPath('data.checkpoint_id', null)
            ->assertJsonPath('data.session_checkpoint_id', null)
            ->assertJsonPath('data.photo_count', 1)
            ->assertJsonPath('data.photos.0.media_id', $mediaId)
            ->assertJsonPath('data.photos.0.media_role', 'finding_photo')
            ->assertJsonPath('data.can_promote', true)
            ->assertJsonPath('data.incident', null);

        $serverFindingId = $created->json('data.id');
        $this->assertTrue(Str::isUuid($serverFindingId));

        $this->assertDatabaseHas('patrol_findings', [
            'id' => $serverFindingId,
            'client_finding_uuid' => $findingId,
            'patrol_session_id' => $patrolId,
            'duty_session_id' => PatrolSession::findOrFail($patrolId)->duty_session_id,
            'guard_user_id' => $guard->id,
            'device_id' => $device->id,
            'source' => 'manual',
            'note' => 'Pintu gudang tidak terkunci.',
            'urgency' => 'high',
            'handling_status' => 'open',
            'incident_id' => null,
        ]);
        $this->assertDatabaseHas('patrol_finding_media', [
            'patrol_finding_id' => $serverFindingId,
            'media_asset_id' => $mediaId,
            'media_role' => 'finding_photo',
        ]);
        $this->assertDatabaseCount('incidents', 0);
        $this->assertDatabaseCount('media_assets', 1);

        // Retry with the same client finding UUID must not duplicate rows.
        $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/findings", $payload)
            ->assertOk()
            ->assertJsonPath('data.status', 'duplicate')
            ->assertJsonPath('data.id', $serverFindingId)
            ->assertJsonPath('data.photo_count', 1);

        $this->assertDatabaseCount('patrol_findings', 1);
        $this->assertDatabaseCount('patrol_finding_media', 1);
        $this->assertDatabaseCount('media_assets', 1);
        $this->assertDatabaseCount('incidents', 0);
    }

    public function test_manual_finding_can_reference_a_session_checkpoint_and_rejects_a_foreign_checkpoint(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        ['assignment' => $assignment, 'checkpoints' => $checkpoints] = $this->publishedAssignment($guard, ['checkpoint_count' => 1]);
        $patrolId = $this->startPatrol($token, $assignment->id);
        $sessionCheckpoint = PatrolSession::findOrFail($patrolId)->sessionCheckpoints()->firstOrFail();

        $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/findings", [
                'finding_id' => (string) Str::uuid(),
                'note' => 'Lampu koridor redup.',
                'urgency' => 'low',
                'checkpoint_id' => $checkpoints[0]->id,
            ])
            ->assertCreated()
            ->assertJsonPath('data.checkpoint_id', $checkpoints[0]->id)
            ->assertJsonPath('data.session_checkpoint_id', $sessionCheckpoint->id)
            ->assertJsonPath('data.checkpoint.id', $checkpoints[0]->id)
            ->assertJsonPath('data.checkpoint.code', $sessionCheckpoint->checkpoint_code_snapshot)
            ->assertJsonPath('data.checkpoint.name', $sessionCheckpoint->checkpoint_name_snapshot);

        $foreign = \App\Models\Checkpoint::create([
            'zone_id' => Zone::firstOrFail()->id,
            'code' => 'FOREIGN-'.Str::upper(Str::random(5)),
            'name' => 'Titik Asing',
        ]);

        $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/findings", [
                'finding_id' => (string) Str::uuid(),
                'note' => 'Titik asing.',
                'urgency' => 'low',
                'checkpoint_id' => $foreign->id,
            ])
            ->assertStatus(422)
            ->assertJsonPath('code', 'CHECKPOINT_NOT_IN_SESSION');

        $this->assertDatabaseCount('patrol_findings', 1);
    }

    public function test_guard_can_record_immediately_resolved_finding_with_resolution_note_and_after_photo(): void
    {
        [$guard, $device, $token] = $this->guardWithDevice();
        ['assignment' => $assignment] = $this->publishedAssignment($guard, ['checkpoint_count' => 1]);
        $patrolId = $this->startPatrol($token, $assignment->id);
        $photoId = $this->createStoredMedia($guard->id, $device->id);
        $afterPhotoId = $this->createStoredMedia($guard->id, $device->id);

        $response = $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/findings", [
                'finding_id' => (string) Str::uuid(),
                'note' => 'Pintu samping terbuka.',
                'urgency' => 'medium',
                'handling_status' => 'resolved',
                'resolution_note' => 'Pintu sudah ditutup dan dikunci.',
                'photo_media_ids' => [$photoId],
                'resolution_photo_media_ids' => [$afterPhotoId],
            ])
            ->assertCreated()
            ->assertJsonPath('data.handling_status', 'resolved')
            ->assertJsonPath('data.resolution_note', 'Pintu sudah ditutup dan dikunci.')
            ->assertJsonPath('data.photo_count', 2)
            ->assertJsonPath('data.can_promote', false)
            ->assertJsonPath('data.incident', null);

        $findingId = $response->json('data.id');
        $this->assertNotNull($response->json('data.resolved_at'));
        $this->assertDatabaseHas('patrol_findings', [
            'id' => $findingId,
            'handling_status' => 'resolved',
            'resolution_note' => 'Pintu sudah ditutup dan dikunci.',
        ]);
        $this->assertDatabaseHas('patrol_finding_media', [
            'patrol_finding_id' => $findingId,
            'media_asset_id' => $photoId,
            'media_role' => 'finding_photo',
        ]);
        $this->assertDatabaseHas('patrol_finding_media', [
            'patrol_finding_id' => $findingId,
            'media_asset_id' => $afterPhotoId,
            'media_role' => 'finding_resolution_photo',
        ]);
        $this->assertDatabaseCount('incidents', 0);
    }

    public function test_resolved_finding_requires_a_resolution_note_and_open_finding_rejects_resolution_fields(): void
    {
        [$guard, $device, $token] = $this->guardWithDevice();
        ['assignment' => $assignment] = $this->publishedAssignment($guard, ['checkpoint_count' => 1]);
        $patrolId = $this->startPatrol($token, $assignment->id);
        $afterPhotoId = $this->createStoredMedia($guard->id, $device->id);

        $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/findings", [
                'finding_id' => (string) Str::uuid(),
                'note' => 'Pintu terbuka.',
                'urgency' => 'medium',
                'handling_status' => 'resolved',
                'resolution_note' => '   ',
            ])
            ->assertStatus(422)
            ->assertJsonPath('code', 'RESOLUTION_NOTE_REQUIRED');

        $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/findings", [
                'finding_id' => (string) Str::uuid(),
                'note' => 'Pintu terbuka.',
                'urgency' => 'medium',
                'handling_status' => 'open',
                'resolution_note' => 'Tidak boleh ada.',
            ])
            ->assertStatus(422)
            ->assertJsonPath('code', 'RESOLUTION_NOTE_NOT_ALLOWED');

        $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/findings", [
                'finding_id' => (string) Str::uuid(),
                'note' => 'Pintu terbuka.',
                'urgency' => 'medium',
                'handling_status' => 'open',
                'resolution_photo_media_ids' => [$afterPhotoId],
            ])
            ->assertStatus(422)
            ->assertJsonPath('code', 'RESOLUTION_PHOTO_NOT_ALLOWED');

        $this->assertDatabaseCount('patrol_findings', 0);
    }

    public function test_manual_finding_validates_note_urgency_ownership_and_patrol_state(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        ['assignment' => $assignment, 'checkpoints' => $checkpoints] = $this->publishedAssignment($guard, ['checkpoint_count' => 1]);
        $patrolId = $this->startPatrol($token, $assignment->id);

        $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/findings", [
                'finding_id' => (string) Str::uuid(),
                'urgency' => 'low',
            ])
            ->assertStatus(422);

        $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/findings", [
                'finding_id' => (string) Str::uuid(),
                'note' => 'Catatan.',
                'urgency' => 'critical',
            ])
            ->assertStatus(422);

        [$otherGuard, , $otherToken] = $this->guardWithDevice();
        $this->withToken($otherToken)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/findings", [
                'finding_id' => (string) Str::uuid(),
                'note' => 'Bukan patroli saya.',
                'urgency' => 'low',
            ])
            ->assertStatus(403)
            ->assertJsonPath('code', 'PATROL_SESSION_NOT_OWNED');

        $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/complete", [])
            ->assertStatus(422);

        // Complete properly then ensure findings cannot be added to a finished patrol.
        foreach ($checkpoints as $index => $checkpoint) {
            $this->withToken($token)
                ->postJson("/api/v1/patrol-sessions/{$patrolId}/events", $this->scanPayload($patrolId, $checkpoint->id, $index + 1))
                ->assertCreated();
        }
        $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/complete", [])
            ->assertOk();

        $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/findings", [
                'finding_id' => (string) Str::uuid(),
                'note' => 'Terlambat.',
                'urgency' => 'low',
            ])
            ->assertStatus(422)
            ->assertJsonPath('code', 'PATROL_SESSION_NOT_IN_PROGRESS');

        $this->assertDatabaseCount('patrol_findings', 0);
        $this->assertDatabaseCount('incidents', 0);
    }

    public function test_manual_finding_rejects_foreign_or_unstored_media(): void
    {
        [$guard, $device, $token] = $this->guardWithDevice();
        ['assignment' => $assignment] = $this->publishedAssignment($guard, ['checkpoint_count' => 1]);
        $patrolId = $this->startPatrol($token, $assignment->id);

        [$otherGuard, $otherDevice] = $this->guardWithDevice();
        $foreignMediaId = $this->createStoredMedia($otherGuard->id, $otherDevice->id);

        $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/findings", [
                'finding_id' => (string) Str::uuid(),
                'note' => 'Foto milik orang lain.',
                'urgency' => 'low',
                'photo_media_ids' => [$foreignMediaId],
            ])
            ->assertStatus(403)
            ->assertJsonPath('code', 'FINDING_MEDIA_FORBIDDEN');

        $pendingMediaId = $this->createMedia($guard->id, $device->id, 'pending');
        $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/findings", [
                'finding_id' => (string) Str::uuid(),
                'note' => 'Foto belum terunggah.',
                'urgency' => 'low',
                'photo_media_ids' => [$pendingMediaId],
            ])
            ->assertStatus(422)
            ->assertJsonPath('code', 'FINDING_MEDIA_NOT_STORED');

        $this->assertDatabaseCount('patrol_findings', 0);
        $this->assertDatabaseCount('patrol_finding_media', 0);
    }

    public function test_media_upload_session_accepts_finding_roles_and_stores_media(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        ['assignment' => $assignment] = $this->publishedAssignment($guard, ['checkpoint_count' => 1]);
        $patrolId = $this->startPatrol($token, $assignment->id);
        $bytes = "\xFF\xD8\xFF\xE0".str_repeat("\x00", 32)."\xFF\xD9";
        $sha = hash('sha256', $bytes);

        foreach (['finding_photo', 'finding_resolution_photo'] as $role) {
            $mediaId = $this->withToken($token)
                ->postJson('/api/v1/media/upload-sessions', [
                    'media_id' => (string) Str::uuid(),
                    'media_role' => $role,
                    'mime_type' => 'image/jpeg',
                    'size_bytes' => strlen($bytes),
                    'sha256' => $sha,
                ])
                ->assertCreated()
                ->json('data.media_id');

            $this->putRaw($token, "/api/v1/media/{$mediaId}/content", $bytes)->assertOk();
            $this->withToken($token)
                ->postJson("/api/v1/media/{$mediaId}/complete", ['sha256' => $sha, 'size_bytes' => strlen($bytes)])
                ->assertOk();
        }

        $mediaIds = MediaAsset::where('uploaded_by_user_id', $guard->id)->pluck('id')->all();
        $this->assertCount(2, $mediaIds);

        $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/findings", [
                'finding_id' => (string) Str::uuid(),
                'note' => 'Temuan dengan foto role baru.',
                'urgency' => 'low',
                'photo_media_ids' => [$mediaIds[0]],
            ])
            ->assertCreated()
            ->assertJsonPath('data.photo_count', 1);

        $this->assertDatabaseHas('patrol_finding_media', ['media_asset_id' => $mediaIds[0], 'media_role' => 'finding_photo']);
    }

    public function test_checklist_fail_creates_finding_while_pass_and_not_applicable_do_not(): void
    {
        [$guard, $device, $token] = $this->guardWithDevice();
        ['assignment' => $assignment, 'checkpoints' => $checkpoints] = $this->publishedAssignment($guard, ['checkpoint_count' => 1]);
        $checkpoint = $checkpoints[0];
        foreach (['lampu' => 'Lampu menyala', 'pintu' => 'Pintu terkunci', 'ac' => 'AC berfungsi'] as $key => $label) {
            CheckpointChecklistItem::create([
                'checkpoint_id' => $checkpoint->id,
                'item_key' => $key,
                'label' => $label,
            ]);
        }
        $patrolId = $this->startPatrol($token, $assignment->id);
        $mediaId = $this->createStoredMedia($guard->id, $device->id);
        $findingId = (string) Str::uuid();
        $eventId = (string) Str::uuid();

        $event = $this->checklistPayload($patrolId, $checkpoint->id, [
            ['item_key' => 'lampu', 'result' => 'pass', 'note' => null],
            ['item_key' => 'ac', 'result' => 'not_applicable', 'note' => 'Tidak ada AC'],
            [
                'item_key' => 'pintu',
                'result' => 'fail',
                'note' => 'Kunci pintu patah.',
                'finding_id' => $findingId,
                'urgency' => 'high',
                'handling_status' => 'open',
                'photo_media_ids' => [$mediaId],
            ],
        ], $eventId);

        $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/events", $event)
            ->assertCreated()
            ->assertJsonPath('data.status', 'accepted');

        $this->assertDatabaseCount('patrol_findings', 1);
        $finding = PatrolFinding::firstOrFail();
        $this->assertSame($findingId, $finding->client_finding_uuid);
        $this->assertSame('checklist', $finding->source);
        $this->assertSame('pintu', $finding->checklist_item_key);
        $this->assertSame('Kunci pintu patah.', $finding->note);
        $this->assertSame('high', $finding->urgency);
        $this->assertSame('open', $finding->handling_status);
        $this->assertSame($patrolId, $finding->patrol_session_id);
        $this->assertSame($checkpoint->id, $finding->checkpoint_id);
        $this->assertNotNull($finding->session_checkpoint_id);
        $this->assertNotNull($finding->patrol_checklist_result_id);
        $this->assertDatabaseHas('patrol_checklist_results', [
            'id' => $finding->patrol_checklist_result_id,
            'item_key_snapshot' => 'pintu',
            'result' => 'fail',
        ]);
        $this->assertDatabaseHas('patrol_finding_media', [
            'patrol_finding_id' => $finding->id,
            'media_asset_id' => $mediaId,
            'media_role' => 'finding_photo',
        ]);
        $this->assertDatabaseCount('incidents', 0);

        // Retrying the same event is duplicate and creates no second finding.
        $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/events", $event)
            ->assertOk()
            ->assertJsonPath('data.status', 'duplicate');
        $this->assertDatabaseCount('patrol_findings', 1);
        $this->assertDatabaseCount('patrol_finding_media', 1);

        // A subsequent checklist with only pass/not_applicable creates no finding.
        $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/events", $this->checklistPayload($patrolId, $checkpoint->id, [
                ['item_key' => 'lampu', 'result' => 'pass', 'note' => 'Menyala'],
                ['item_key' => 'ac', 'result' => 'not_applicable', 'note' => null],
                ['item_key' => 'pintu', 'result' => 'pass', 'note' => 'Terkunci'],
            ]))
            ->assertCreated();

        $this->assertDatabaseCount('patrol_findings', 1);
    }

    public function test_checklist_fail_requires_note_and_urgency_and_supports_immediate_resolution(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        ['assignment' => $assignment, 'checkpoints' => $checkpoints] = $this->publishedAssignment($guard, ['checkpoint_count' => 1]);
        $checkpoint = $checkpoints[0];
        foreach (['lampu', 'pintu'] as $key) {
            CheckpointChecklistItem::create([
                'checkpoint_id' => $checkpoint->id,
                'item_key' => $key,
                'label' => Str::upper($key),
            ]);
        }
        $patrolId = $this->startPatrol($token, $assignment->id);

        $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/events", $this->checklistPayload($patrolId, $checkpoint->id, [
                ['item_key' => 'lampu', 'result' => 'fail', 'urgency' => 'medium'],
            ]))
            ->assertStatus(422)
            ->assertJsonPath('code', 'FINDING_NOTE_REQUIRED');

        $this->assertDatabaseCount('patrol_findings', 0);
        $this->assertDatabaseCount('patrol_checklist_results', 0);

        $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/events", $this->checklistPayload($patrolId, $checkpoint->id, [
                ['item_key' => 'lampu', 'result' => 'fail', 'note' => 'Lampu putus'],
            ]))
            ->assertStatus(422)
            ->assertJsonPath('code', 'FINDING_URGENCY_REQUIRED');

        $this->assertDatabaseCount('patrol_findings', 0);

        $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/events", $this->checklistPayload($patrolId, $checkpoint->id, [
                [
                    'item_key' => 'pintu',
                    'result' => 'fail',
                    'note' => 'Pintu macet.',
                    'urgency' => 'medium',
                    'handling_status' => 'resolved',
                    'resolution_note' => 'Sudah dilumasi.',
                ],
            ]))
            ->assertCreated();

        $finding = PatrolFinding::firstOrFail();
        $this->assertSame('resolved', $finding->handling_status);
        $this->assertSame('Sudah dilumasi.', $finding->resolution_note);
        $this->assertNotNull($finding->resolved_at);
        $this->assertDatabaseCount('incidents', 0);
    }

    public function test_checklist_findings_are_idempotent_by_client_finding_uuid_across_events(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        ['assignment' => $assignment, 'checkpoints' => $checkpoints] = $this->publishedAssignment($guard, ['checkpoint_count' => 1]);
        CheckpointChecklistItem::create([
            'checkpoint_id' => $checkpoints[0]->id,
            'item_key' => 'lampu',
            'label' => 'Lampu',
        ]);
        $patrolId = $this->startPatrol($token, $assignment->id);
        $findingId = (string) Str::uuid();
        $results = [[
            'item_key' => 'lampu',
            'result' => 'fail',
            'note' => 'Lampu mati',
            'finding_id' => $findingId,
            'urgency' => 'low',
        ]];

        $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/events", $this->checklistPayload($patrolId, $checkpoints[0]->id, $results))
            ->assertCreated();
        $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/events", $this->checklistPayload($patrolId, $checkpoints[0]->id, $results))
            ->assertCreated();

        $this->assertDatabaseCount('patrol_findings', 1);
        $this->assertDatabaseCount('patrol_events', 2);
    }

    public function test_manual_finding_retry_after_completion_returns_duplicate(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        ['assignment' => $assignment, 'checkpoints' => $checkpoints] = $this->publishedAssignment($guard, ['checkpoint_count' => 1]);
        $patrolId = $this->startPatrol($token, $assignment->id);
        $findingId = (string) Str::uuid();
        $payload = [
            'finding_id' => $findingId,
            'note' => 'Kunci rusak.',
            'urgency' => 'medium',
        ];

        $serverFindingId = $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/findings", $payload)
            ->assertCreated()
            ->json('data.id');

        $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/events", $this->scanPayload($patrolId, $checkpoints[0]->id, 1))
            ->assertCreated();
        $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/complete", [])
            ->assertOk();

        // The response of the first create may have been lost: the retry must
        // return the existing finding, not PATROL_SESSION_NOT_IN_PROGRESS.
        $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/findings", $payload)
            ->assertOk()
            ->assertJsonPath('data.status', 'duplicate')
            ->assertJsonPath('data.id', $serverFindingId);

        $this->assertDatabaseCount('patrol_findings', 1);
    }

    public function test_checklist_event_retry_after_completion_returns_duplicate(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        ['assignment' => $assignment, 'checkpoints' => $checkpoints] = $this->publishedAssignment($guard, ['checkpoint_count' => 1]);
        CheckpointChecklistItem::create([
            'checkpoint_id' => $checkpoints[0]->id,
            'item_key' => 'lampu',
            'label' => 'Lampu',
        ]);
        $patrolId = $this->startPatrol($token, $assignment->id);

        $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/events", $this->scanPayload($patrolId, $checkpoints[0]->id, 1))
            ->assertCreated();

        $payload = $this->checklistPayload($patrolId, $checkpoints[0]->id, [[
            'item_key' => 'lampu',
            'result' => 'pass',
        ]]);
        $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/events", $payload)
            ->assertCreated();

        $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/complete", [])
            ->assertOk();

        $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/events", $payload)
            ->assertOk()
            ->assertJsonPath('data.status', 'duplicate');
    }

    public function test_guard_sync_pull_includes_own_finding_changes_only(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        ['assignment' => $assignment] = $this->publishedAssignment($guard, ['checkpoint_count' => 1]);
        $patrolId = $this->startPatrol($token, $assignment->id);

        $this->withToken($token)
            ->postJson("/api/v1/patrol-sessions/{$patrolId}/findings", [
                'finding_id' => (string) Str::uuid(),
                'note' => 'Temuan guard A.',
                'urgency' => 'low',
            ])
            ->assertCreated();

        $changes = $this->withToken($token)
            ->getJson('/api/v1/sync/pull?cursor=0&limit=200')
            ->assertOk()
            ->json('changes');
        $findingChanges = collect($changes)->where('entity_type', 'patrol_finding');
        $this->assertCount(1, $findingChanges);
        $this->assertSame($guard->id, $findingChanges->first()['payload']['guard_user_id']);

        [$otherGuard, , $otherToken] = $this->guardWithDevice();
        $otherChanges = $this->withToken($otherToken)
            ->getJson('/api/v1/sync/pull?cursor=0&limit=200')
            ->assertOk()
            ->json('changes');
        $this->assertCount(0, collect($otherChanges)->where('entity_type', 'patrol_finding'));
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

    private function createStoredMedia(string $userId, string $deviceId): string
    {
        return $this->createMedia($userId, $deviceId, 'stored');
    }

    private function createMedia(string $userId, string $deviceId, string $status): string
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
            'storage_status' => $status,
            'received_at_server' => $status === 'stored' ? now() : null,
            'captured_at_device' => now(),
        ]);

        return $media->id;
    }

    /**
     * @param  array<int, array<string, mixed>>  $results
     * @return array<string, mixed>
     */
    private function checklistPayload(string $patrolId, string $checkpointId, array $results, ?string $eventId = null): array
    {
        return [
            'event_id' => $eventId ?? (string) Str::uuid(),
            'event_type' => 'checklist.submitted',
            'schema_version' => 1,
            'local_sequence' => random_int(1, 100000),
            'occurred_at' => now()->toIso8601String(),
            'context' => [
                'patrol_session_id' => $patrolId,
                'checkpoint_id' => $checkpointId,
            ],
            'data' => [
                'checkpoint_id' => $checkpointId,
                'results' => $results,
            ],
        ];
    }

    /**
     * @return array<string, mixed>
     */
    private function scanPayload(string $patrolId, string $checkpointId, int $sequence): array
    {
        return [
            'event_id' => (string) Str::uuid(),
            'event_type' => 'patrol.checkpoint_scanned',
            'schema_version' => 1,
            'local_sequence' => $sequence,
            'occurred_at' => now()->toIso8601String(),
            'context' => [
                'patrol_session_id' => $patrolId,
                'checkpoint_id' => $checkpointId,
            ],
            'data' => [
                'checkpoint_id' => $checkpointId,
                'qr_signature_valid' => true,
            ],
        ];
    }

    private function putRaw(string $token, string $uri, string $bytes): TestResponse
    {
        $this->app['auth']->forgetGuards();

        return $this->call(
            'PUT',
            $uri,
            [],
            [],
            [],
            ['HTTP_AUTHORIZATION' => 'Bearer '.$token, 'CONTENT_TYPE' => 'image/jpeg'],
            $bytes,
        );
    }
}
