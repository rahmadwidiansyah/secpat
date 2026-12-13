<?php

namespace Tests\Feature\Admin;

use App\Models\Building;
use App\Models\BuildingFloor;
use App\Models\BuildingRoom;
use App\Models\Checkpoint;
use App\Models\Zone;
use Database\Seeders\BuildingDirectoryDemoSeeder;
use Tests\Feature\ApiTestCase;

class BuildingDirectoryDemoSeederTest extends ApiTestCase
{
    public function test_seeder_is_idempotent_and_links_checkpoints(): void
    {
        $utama = Building::create(['code' => 'BLD-UTAMA', 'name' => 'Gedung Utama']);
        $zone = Zone::create([
            'building_id' => $utama->id,
            'code' => 'UTAMA-L1',
            'name' => 'Lantai 1',
        ]);
        Checkpoint::create([
            'zone_id' => $zone->id,
            'code' => 'CP-U1-LOBBY',
            'name' => 'Lobby Utama',
        ]);
        Building::create(['code' => 'BLD-PARKIR', 'name' => 'Gedung Parkir']);

        $this->seed(BuildingDirectoryDemoSeeder::class);
        $this->seed(BuildingDirectoryDemoSeeder::class);

        $this->assertSame(2, BuildingFloor::where('building_id', $utama->id)->count());
        $floor = BuildingFloor::where('building_id', $utama->id)->where('floor_code', 'L1')->first();
        $this->assertNotNull($floor);
        $this->assertSame(3, BuildingRoom::where('floor_id', $floor->id)->count());

        $lobby = BuildingRoom::where('floor_id', $floor->id)->where('room_code', 'R-LOBBY')->first();
        $this->assertNotNull($lobby);
        $this->assertSame(
            $lobby->id,
            Checkpoint::where('code', 'CP-U1-LOBBY')->first()?->room_id,
        );
        $this->assertCount(4, $lobby->boundary);
    }
}
