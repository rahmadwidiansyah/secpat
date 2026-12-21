<?php

namespace Tests\Feature\Admin;

use App\Models\Building;
use App\Models\Checkpoint;
use App\Models\CheckpointQrCode;
use App\Models\QrSigningKey;
use App\Models\Zone;
use App\Services\QrSigningService;
use Tests\Feature\ApiTestCase;

class QrCodeTest extends ApiTestCase
{
    protected function setUp(): void
    {
        parent::setUp();

        config([
            'qr.key_id' => 'test-key',
            'qr.private_key_path' => storage_path('framework/testing/qr/private.pem'),
            'qr.public_key_set_path' => storage_path('framework/testing/qr/public-keys.json'),
        ]);

        app(QrSigningService::class)->generateKeyPair('test-key');
    }

    public function test_supervisor_can_issue_and_rotate_signed_qr_codes(): void
    {
        [$supervisor, $token] = $this->supervisorWithToken();
        $checkpoint = $this->checkpoint();

        $first = $this->withToken($token)
            ->postJson("/api/v1/admin/checkpoints/{$checkpoint->id}/qr-codes", [
                'validity_days' => 30,
                'grace_days' => 5,
            ])
            ->assertCreated()
            ->assertJsonPath('data.status', 'active')
            ->assertJsonPath('data.version', 1)
            ->assertJsonPath('print.checkpoint_code', 'CP-001');

        $this->assertStringNotContainsString('PRIVATE KEY', $first->getContent());

        $payload = $first->json('data.payload');
        $key = QrSigningKey::where('key_id', 'test-key')->firstOrFail();

        $this->assertSame('test-key', $payload['key_id']);
        $this->assertSame($checkpoint->id, $payload['checkpoint_id']);
        $this->assertArrayHasKey('signature', $payload);
        $this->assertTrue(app(QrSigningService::class)->verify($payload, $key));

        $second = $this->withToken($token)
            ->postJson("/api/v1/admin/checkpoints/{$checkpoint->id}/qr-codes", [
                'validity_days' => 10,
            ])
            ->assertCreated()
            ->assertJsonPath('data.version', 2)
            ->assertJsonPath('data.status', 'active');

        $this->assertNotSame($first->json('data.public_id'), $second->json('data.public_id'));

        $old = CheckpointQrCode::where('id', $first->json('data.id'))->firstOrFail();
        $this->assertSame('superseded', $old->status);
        $this->assertNotNull($old->grace_until);
        $this->assertTrue($old->grace_until->isFuture());

        $history = $this->withToken($token)
            ->getJson("/api/v1/admin/checkpoints/{$checkpoint->id}/qr-codes")
            ->assertOk()
            ->assertJsonPath('data.0.print.checkpoint_code', 'CP-001')
            ->assertJsonPath('data.0.print.checkpoint_name', 'Lobby')
            ->assertJsonPath('data.0.print.version', 2);

        $rows = collect($history->json('data'))->keyBy('version');
        $key = QrSigningKey::where('key_id', 'test-key')->firstOrFail();
        // jsonb does not preserve key order, so compare the decoded payload and
        // prove the re-printed string still verifies against the signing key.
        $this->assertEquals(json_decode($second->json('qr'), true), $rows[2]['payload']);
        $this->assertTrue(app(QrSigningService::class)->verify($rows[2]['payload'], $key));
        $this->assertSame(
            app(QrSigningService::class)->payloadString($rows[2]['payload']),
            $rows[2]['qr'],
        );
        $this->assertStringNotContainsString('PRIVATE KEY', $history->getContent());

        $this->withToken($token)
            ->postJson("/api/v1/admin/qr-codes/{$second->json('data.id')}/revoke")
            ->assertOk();

        $this->assertDatabaseHas('checkpoint_qr_codes', [
            'id' => $second->json('data.id'),
            'status' => 'revoked',
        ]);

        $this->assertDatabaseHas('checkpoints', [
            'id' => $checkpoint->id,
            'qr_version' => 2,
        ]);

        $this->assertDatabaseHas('audit_logs', [
            'action' => 'qr.issued',
            'actor_user_id' => $supervisor->id,
        ]);
    }

    public function test_qr_public_keys_endpoint_never_exposes_private_key(): void
    {
        [, $token] = $this->supervisorWithToken();

        $response = $this->withToken($token)
            ->getJson('/api/v1/checkpoints/qr-keys')
            ->assertOk()
            ->assertJsonPath('data.0.key_id', 'test-key');

        $this->assertStringContainsString('BEGIN PUBLIC KEY', $response->json('data.0.public_key'));
        $this->assertStringNotContainsString('PRIVATE KEY', $response->getContent());
    }

    public function test_guard_cannot_issue_qr_codes(): void
    {
        [, $token] = $this->guardWithToken();
        $checkpoint = $this->checkpoint();

        $this->withToken($token)
            ->postJson("/api/v1/admin/checkpoints/{$checkpoint->id}/qr-codes")
            ->assertStatus(403);
    }

    public function test_active_qr_endpoint_lists_only_active_codes_with_payload(): void
    {
        [, $token] = $this->supervisorWithToken();
        $first = $this->checkpoint('CP-001', 'Lobby');
        $second = $this->checkpoint('CP-002', 'Gudang');

        $issued = $this->withToken($token)
            ->postJson("/api/v1/admin/checkpoints/{$first->id}/qr-codes", ['validity_days' => 30])
            ->assertCreated();
        $revoked = $this->withToken($token)
            ->postJson("/api/v1/admin/checkpoints/{$second->id}/qr-codes", ['validity_days' => 30])
            ->assertCreated();
        $this->withToken($token)
            ->postJson("/api/v1/admin/qr-codes/{$revoked->json('data.id')}/revoke")
            ->assertOk();

        $response = $this->withToken($token)
            ->getJson('/api/v1/admin/qr-codes/active')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.checkpoint_code', 'CP-001')
            ->assertJsonPath('data.0.checkpoint_name', 'Lobby')
            ->assertJsonPath('data.0.version', 1);

        $entry = $response->json('data.0');
        // jsonb tidak menjaga urutan kunci, jadi bandingkan payload terdekode
        // dan buktikan string hasil cetak ulang tetap terverifikasi.
        $decoded = json_decode($entry['qr'], true);
        $this->assertEquals($issued->json('data.payload'), $decoded);
        $this->assertSame('test-key', $decoded['key_id']);
        $this->assertTrue(
            app(QrSigningService::class)->verify($decoded, QrSigningKey::where('key_id', 'test-key')->firstOrFail()),
        );
        $this->assertStringNotContainsString('PRIVATE KEY', $response->getContent());
    }

    public function test_guard_cannot_list_active_qr_codes(): void
    {
        [, $token] = $this->guardWithToken();

        $this->withToken($token)
            ->getJson('/api/v1/admin/qr-codes/active')
            ->assertStatus(403);
    }

    private function checkpoint(string $code = 'CP-001', string $name = 'Lobby'): Checkpoint
    {
        $building = Building::create([
            'code' => 'BLD-'.$code,
            'name' => 'Gedung '.$name,
        ]);

        $zone = Zone::create([
            'building_id' => $building->id,
            'code' => 'Z-'.$code,
            'name' => 'Lantai 1',
        ]);

        return Checkpoint::create([
            'zone_id' => $zone->id,
            'code' => $code,
            'name' => $name,
            'requires_photo' => true,
        ]);
    }
}
