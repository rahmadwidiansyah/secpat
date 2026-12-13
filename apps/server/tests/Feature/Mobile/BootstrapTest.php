<?php

namespace Tests\Feature\Mobile;

use App\Models\Building;
use App\Models\BuildingFloor;
use App\Models\BuildingRoom;
use App\Models\CheckpointChecklistItem;

class BootstrapTest extends MobileTestCase
{
    public function test_guard_can_read_active_incident_priorities(): void
    {
        [, , $token] = $this->guardWithDevice();

        $response = $this->withToken($token)
            ->getJson('/api/v1/incident-priorities')
            ->assertOk();

        $this->assertNotEmpty($response->json('data'));
        $this->assertContains(
            'urgent',
            array_column($response->json('data'), 'code'),
        );
    }

    public function test_bootstrap_includes_the_building_directory(): void
    {
        [, , $token] = $this->guardWithDevice();
        $building = Building::create(['code' => 'GPO', 'name' => 'Gedung GPO']);
        $floor = BuildingFloor::create([
            'building_id' => $building->id,
            'floor_code' => 'L1',
            'floor_number' => 1,
            'name' => 'Lantai 1',
        ]);
        BuildingRoom::create([
            'floor_id' => $floor->id,
            'room_code' => 'TU',
            'name' => 'Tata Usaha',
        ]);

        $response = $this->withToken($token)
            ->getJson('/api/v1/bootstrap')
            ->assertOk();

        $this->assertSame($floor->id, $response->json('floors.0.id'));
        $this->assertSame('TU', $response->json('rooms.0.room_code'));
    }

    public function test_bootstrap_includes_only_active_checklist_items_per_checkpoint(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        ['checkpoints' => $checkpoints] = $this->publishedAssignment($guard);

        CheckpointChecklistItem::create([
            'checkpoint_id' => $checkpoints[0]->id,
            'item_key' => 'pintu',
            'label' => 'Kondisi pintu',
            'description' => 'Pastikan pintu terkunci.',
            'is_required' => true,
            'sort_order' => 2,
            'is_active' => true,
        ]);
        CheckpointChecklistItem::create([
            'checkpoint_id' => $checkpoints[0]->id,
            'item_key' => 'lampu',
            'label' => 'Lampu menyala',
            'is_required' => false,
            'sort_order' => 1,
            'is_active' => true,
        ]);
        CheckpointChecklistItem::create([
            'checkpoint_id' => $checkpoints[0]->id,
            'item_key' => 'lama',
            'label' => 'Item nonaktif',
            'is_required' => false,
            'sort_order' => 0,
            'is_active' => false,
        ]);

        $response = $this->withToken($token)
            ->getJson('/api/v1/bootstrap')
            ->assertOk();

        $checkpoint = collect($response->json('checkpoints'))
            ->firstWhere('id', $checkpoints[0]->id);

        $this->assertNotNull($checkpoint);
        $this->assertSame(
            ['lampu', 'pintu'],
            array_column($checkpoint['checklist_items'], 'item_key'),
        );
    }
}
