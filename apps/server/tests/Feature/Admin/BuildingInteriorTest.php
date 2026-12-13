<?php

namespace Tests\Feature\Admin;

use App\Models\Building;
use App\Models\Zone;
use Tests\Feature\ApiTestCase;

class BuildingInteriorTest extends ApiTestCase
{
    /** @return array{0: Building, 1: string} */
    private function buildingWithToken(): array
    {
        [, $token] = $this->supervisorWithToken();
        $building = Building::create([
            'code' => 'GPO',
            'name' => 'Gedung GPO',
        ]);

        return [$building, $token];
    }

    public function test_supervisor_manages_floors_and_rooms(): void
    {
        [$building, $token] = $this->buildingWithToken();

        $floorId = $this->withToken($token)
            ->postJson("/api/v1/admin/buildings/{$building->id}/floors", [
                'floor_code' => 'L1',
                'floor_number' => 1,
                'name' => 'Lantai 1',
                'elevation_m' => 0,
                'floor_height_m' => 3.5,
                'verification_status' => 'draft',
            ])
            ->assertCreated()
            ->assertJsonPath('data.floor_code', 'L1')
            ->json('data.id');

        $roomId = $this->withToken($token)
            ->postJson("/api/v1/admin/floors/{$floorId}/rooms", [
                'room_code' => 'TU',
                'name' => 'Ruang Tata Usaha',
                'aliases' => ['TU', 'Tata Usaha'],
                'room_type' => 'office',
                'area_m2' => 24.5,
            ])
            ->assertCreated()
            ->assertJsonPath('data.name', 'Ruang Tata Usaha')
            ->assertJsonPath('data.aliases.0', 'TU')
            ->json('data.id');

        $this->withToken($token)
            ->getJson("/api/v1/admin/buildings/{$building->id}/floors")
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.rooms_count', 1);

        $this->withToken($token)
            ->getJson("/api/v1/admin/floors/{$floorId}")
            ->assertOk()
            ->assertJsonPath('data.floor_code', 'L1')
            ->assertJsonPath('data.building.code', 'GPO');

        $this->withToken($token)
            ->getJson("/api/v1/admin/floors/{$floorId}/rooms")
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.room_code', 'TU')
            ->assertJsonPath('data.0.checkpoints_count', 0);

        $this->withToken($token)
            ->getJson("/api/v1/admin/rooms?building_id={$building->id}")
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.floor.building.code', 'GPO');

        $this->withToken($token)
            ->patchJson("/api/v1/admin/rooms/{$roomId}", [
                'name' => 'Ruang TU Baru',
                'verification_status' => 'verified',
            ])
            ->assertOk()
            ->assertJsonPath('data.name', 'Ruang TU Baru')
            ->assertJsonPath('data.verification_status', 'verified');

        $this->withToken($token)
            ->patchJson("/api/v1/admin/floors/{$floorId}", ['name' => 'Lantai Satu'])
            ->assertOk()
            ->assertJsonPath('data.name', 'Lantai Satu');

        $this->withToken($token)
            ->deleteJson("/api/v1/admin/rooms/{$roomId}")
            ->assertOk();

        $this->withToken($token)
            ->deleteJson("/api/v1/admin/floors/{$floorId}")
            ->assertOk();
    }

    public function test_guard_cannot_manage_interior(): void
    {
        [$building] = $this->buildingWithToken();
        [, $guardToken] = $this->guardWithToken();

        $this->withToken($guardToken)
            ->postJson("/api/v1/admin/buildings/{$building->id}/floors", [
                'floor_code' => 'L1',
                'floor_number' => 1,
                'name' => 'Lantai 1',
            ])
            ->assertForbidden();

        $this->withToken($guardToken)
            ->getJson("/api/v1/admin/buildings/{$building->id}/floors")
            ->assertForbidden();
    }

    public function test_floor_and_room_codes_are_unique_in_their_scope(): void
    {
        [$building, $token] = $this->buildingWithToken();

        $payload = [
            'floor_code' => 'L1',
            'floor_number' => 1,
            'name' => 'Lantai 1',
        ];

        $floorId = $this->withToken($token)
            ->postJson("/api/v1/admin/buildings/{$building->id}/floors", $payload)
            ->assertCreated()
            ->json('data.id');

        $this->withToken($token)
            ->postJson("/api/v1/admin/buildings/{$building->id}/floors", $payload)
            ->assertStatus(422)
            ->assertJsonValidationErrors(['floor_code', 'floor_number']);

        $room = [
            'room_code' => 'R1',
            'name' => 'Ruang 1',
        ];

        $this->withToken($token)
            ->postJson("/api/v1/admin/floors/{$floorId}/rooms", $room)
            ->assertCreated();

        $this->withToken($token)
            ->postJson("/api/v1/admin/floors/{$floorId}/rooms", $room)
            ->assertStatus(422)
            ->assertJsonValidationErrors(['room_code']);
    }

    public function test_floor_with_rooms_cannot_be_deleted(): void
    {
        [$building, $token] = $this->buildingWithToken();

        $floorId = $this->withToken($token)
            ->postJson("/api/v1/admin/buildings/{$building->id}/floors", [
                'floor_code' => 'L1',
                'floor_number' => 1,
                'name' => 'Lantai 1',
            ])
            ->json('data.id');

        $this->withToken($token)
            ->postJson("/api/v1/admin/floors/{$floorId}/rooms", [
                'room_code' => 'R1',
                'name' => 'Ruang 1',
            ])
            ->assertCreated();

        $this->withToken($token)
            ->deleteJson("/api/v1/admin/floors/{$floorId}")
            ->assertStatus(422)
            ->assertJsonPath('code', 'RESOURCE_IN_USE');
    }

    public function test_room_boundary_and_center_can_be_saved(): void
    {
        [$building, $token] = $this->buildingWithToken();

        $floorId = $this->withToken($token)
            ->postJson("/api/v1/admin/buildings/{$building->id}/floors", [
                'floor_code' => 'L1',
                'floor_number' => 1,
                'name' => 'Lantai 1',
            ])
            ->json('data.id');

        $roomId = $this->withToken($token)
            ->postJson("/api/v1/admin/floors/{$floorId}/rooms", [
                'room_code' => 'TU',
                'name' => 'Tata Usaha',
            ])
            ->json('data.id');

        $boundary = [
            ['x' => 0, 'y' => 0],
            ['x' => 10, 'y' => 0],
            ['x' => 10, 'y' => 5],
            ['x' => 0, 'y' => 5],
        ];

        $this->withToken($token)
            ->patchJson("/api/v1/admin/rooms/{$roomId}", [
                'boundary' => $boundary,
                'center_x' => 5,
                'center_y' => 2.5,
            ])
            ->assertOk()
            ->assertJsonPath('data.boundary.0.x', 0)
            ->assertJsonPath('data.center_x', '5.00')
            ->assertJsonPath('data.center_y', '2.50');

        $this->withToken($token)
            ->getJson("/api/v1/admin/floors/{$floorId}")
            ->assertOk()
            ->assertJsonPath('data.floor_code', 'L1')
            ->assertJsonPath('data.building.code', 'GPO');

        $this->withToken($token)
            ->getJson("/api/v1/admin/floors/{$floorId}/rooms")
            ->assertOk()
            ->assertJsonCount(4, 'data.0.boundary');
    }

    public function test_room_boundary_needs_three_points(): void
    {
        [$building, $token] = $this->buildingWithToken();

        $floorId = $this->withToken($token)
            ->postJson("/api/v1/admin/buildings/{$building->id}/floors", [
                'floor_code' => 'L1',
                'floor_number' => 1,
                'name' => 'Lantai 1',
            ])
            ->json('data.id');

        $roomId = $this->withToken($token)
            ->postJson("/api/v1/admin/floors/{$floorId}/rooms", [
                'room_code' => 'TU',
                'name' => 'Tata Usaha',
            ])
            ->json('data.id');

        $this->withToken($token)
            ->patchJson("/api/v1/admin/rooms/{$roomId}", [
                'boundary' => [
                    ['x' => 0, 'y' => 0],
                    ['x' => 1, 'y' => 1],
                ],
            ])
            ->assertStatus(422)
            ->assertJsonValidationErrors(['boundary']);
    }

    public function test_checkpoint_can_reference_a_room_and_blocks_room_delete(): void
    {
        [$building, $token] = $this->buildingWithToken();
        $zone = Zone::create([
            'building_id' => $building->id,
            'code' => 'Z1',
            'name' => 'Zona 1',
        ]);

        $floorId = $this->withToken($token)
            ->postJson("/api/v1/admin/buildings/{$building->id}/floors", [
                'floor_code' => 'L1',
                'floor_number' => 1,
                'name' => 'Lantai 1',
            ])
            ->json('data.id');

        $roomId = $this->withToken($token)
            ->postJson("/api/v1/admin/floors/{$floorId}/rooms", [
                'room_code' => 'TU',
                'name' => 'Tata Usaha',
            ])
            ->json('data.id');

        $checkpointId = $this->withToken($token)
            ->postJson('/api/v1/admin/checkpoints', [
                'zone_id' => $zone->id,
                'room_id' => $roomId,
                'code' => 'CP-TU',
                'name' => 'Checkpoint TU',
            ])
            ->assertCreated()
            ->assertJsonPath('data.room_id', $roomId)
            ->json('data.id');

        $this->withToken($token)
            ->getJson("/api/v1/admin/checkpoints/{$checkpointId}")
            ->assertOk()
            ->assertJsonPath('data.room.id', $roomId)
            ->assertJsonPath('data.room.floor.name', 'Lantai 1');

        $this->withToken($token)
            ->deleteJson("/api/v1/admin/rooms/{$roomId}")
            ->assertStatus(422)
            ->assertJsonPath('code', 'RESOURCE_IN_USE');
    }

    public function test_invalid_verification_status_is_rejected(): void
    {
        [$building, $token] = $this->buildingWithToken();

        $this->withToken($token)
            ->postJson("/api/v1/admin/buildings/{$building->id}/floors", [
                'floor_code' => 'L1',
                'floor_number' => 1,
                'name' => 'Lantai 1',
                'verification_status' => 'ngawur',
            ])
            ->assertStatus(422)
            ->assertJsonValidationErrors(['verification_status']);
    }
}
