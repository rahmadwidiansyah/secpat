<?php

namespace Tests\Feature\Admin;

use App\Models\Building;
use App\Models\Checkpoint;
use App\Models\PatrolRoute;
use App\Models\Zone;
use Tests\Feature\ApiTestCase;

class CheckpointManagementTest extends ApiTestCase
{
    public function test_checkpoint_crud_preserves_scan_settings_and_checklist(): void
    {
        [, $token] = $this->supervisorWithToken();
        $building = Building::create(['code' => 'BLD-CHECK', 'name' => 'Gedung Check']);
        $zone = Zone::create(['building_id' => $building->id, 'code' => 'ZONE-CHECK', 'name' => 'Lantai 1']);
        $created = $this->withToken($token)->postJson('/api/v1/admin/checkpoints', [
            'zone_id' => $zone->id, 'code' => 'CP-CHECK', 'name' => 'Pintu Check',
            'gps_required' => true, 'requires_photo' => true, 'selfie_eligible' => true,
            'checklist_items' => [['item_key' => 'door_locked', 'label' => 'Pintu terkunci', 'description' => 'Pastikan terkunci', 'is_required' => true, 'sort_order' => 0, 'is_active' => true]],
        ])->assertCreated()->assertJsonPath('data.requires_photo', true)->assertJsonPath('data.checklist_items.0.item_key', 'door_locked');
        $id = $created->json('data.id');

        $this->withToken($token)->getJson("/api/v1/admin/checkpoints/{$id}")
            ->assertOk()->assertJsonPath('data.checklist_items.0.label', 'Pintu terkunci');

        $this->withToken($token)->patchJson("/api/v1/admin/checkpoints/{$id}", [
            'zone_id' => $zone->id, 'code' => 'CP-CHECK', 'name' => 'Pintu Check revisi',
            'gps_required' => true, 'requires_photo' => false, 'selfie_eligible' => true,
            'checklist_items' => [['item_key' => 'window_closed', 'label' => 'Jendela tertutup', 'description' => null, 'is_required' => false, 'sort_order' => 0, 'is_active' => true]],
        ])->assertOk()->assertJsonPath('data.requires_photo', false)->assertJsonPath('data.checklist_items.0.item_key', 'window_closed');
    }

    public function test_route_builder_saves_ordered_checkpoint_fields_and_edit_bumps_version(): void
    {
        [$supervisor, $token] = $this->supervisorWithToken();
        $building = Building::create(['code' => 'BLD-ROUTE', 'name' => 'Gedung Route']);
        $zone = Zone::create(['building_id' => $building->id, 'code' => 'ZONE-ROUTE', 'name' => 'Lantai 2']);
        $first = Checkpoint::create(['zone_id' => $zone->id, 'code' => 'CP-ROUTE-1', 'name' => 'Lobi']);
        $second = Checkpoint::create(['zone_id' => $zone->id, 'code' => 'CP-ROUTE-2', 'name' => 'Pos']);

        $created = $this->withToken($token)->postJson('/api/v1/admin/routes', [
            'code' => 'R-CHECK', 'name' => 'Rute Check', 'description' => 'Rute test', 'sequence_mode' => 'fixed',
            'estimated_duration_minutes' => 45, 'selfie_min' => 1, 'selfie_max' => 2, 'is_active' => true,
            'checkpoints' => [
                ['checkpoint_id' => $first->id, 'sequence_order' => 1, 'is_required' => true, 'photo_required' => true, 'minimum_dwell_seconds' => 10, 'notes' => 'Lobi'],
                ['checkpoint_id' => $second->id, 'sequence_order' => 2, 'is_required' => false, 'photo_required' => false, 'minimum_dwell_seconds' => 20, 'notes' => 'Pos'],
            ],
        ])->assertCreated()->assertJsonPath('data.version', 1)->assertJsonPath('data.checkpoints.1.sequence_order', 2)->assertJsonPath('data.checkpoints.1.notes', 'Pos');
        $id = $created->json('data.id');

        $this->withToken($token)->getJson("/api/v1/admin/routes/{$id}")->assertOk()->assertJsonPath('data.checkpoints.0.checkpoint_id', $first->id);

        $this->withToken($token)->patchJson("/api/v1/admin/routes/{$id}", [
            'code' => 'R-CHECK', 'name' => 'Rute revisi', 'sequence_mode' => 'flexible',
            'checkpoints' => [['checkpoint_id' => $second->id, 'sequence_order' => 1, 'is_required' => true, 'minimum_dwell_seconds' => 5]],
        ])->assertOk()->assertJsonPath('data.version', 2)->assertJsonPath('data.checkpoints.0.checkpoint_id', $second->id);

        $this->assertDatabaseHas('patrol_routes', ['id' => $id, 'created_by_user_id' => $supervisor->id]);
    }
}
