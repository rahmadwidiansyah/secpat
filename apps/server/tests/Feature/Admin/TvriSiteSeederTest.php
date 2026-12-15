<?php

namespace Tests\Feature\Admin;

use App\Models\Building;
use App\Models\BuildingFloor;
use App\Models\BuildingRoom;
use App\Models\Checkpoint;
use App\Models\Zone;
use Database\Seeders\TvriSiteSeeder;
use Tests\Feature\ApiTestCase;

class TvriSiteSeederTest extends ApiTestCase
{
    public function test_seeder_builds_the_tvri_directory_and_retires_demo_data(): void
    {
        $old = Building::create(['code' => 'BLD-UTAMA', 'name' => 'Gedung Utama']);
        $oldZone = Zone::create([
            'building_id' => $old->id,
            'code' => 'UTAMA-L1',
            'name' => 'Lantai 1',
        ]);
        $oldCheckpoint = Checkpoint::create([
            'zone_id' => $oldZone->id,
            'code' => 'CP-U1-LOBBY',
            'name' => 'Lobby Utama',
        ]);

        $this->seed(TvriSiteSeeder::class);
        $this->seed(TvriSiteSeeder::class);

        $this->assertSame(22, Building::where('code', 'like', 'TVRI-%')->where('is_active', true)->count());
        $this->assertSame(24, BuildingFloor::whereHas('building', fn ($q) => $q->where('code', 'like', 'TVRI-%'))->count());
        $this->assertSame(61, BuildingRoom::whereHas('floor.building', fn ($q) => $q->where('code', 'like', 'TVRI-%'))->count());
        $this->assertSame(8, Checkpoint::where('is_active', true)->count());

        $gpo = Building::where('code', 'TVRI-GPO')->firstOrFail();
        $this->assertSame(2, $gpo->floors()->count());
        $floorTwo = $gpo->floors()->where('floor_code', 'L2')->firstOrFail();
        $this->assertSame(7, $floorTwo->rooms()->count());

        $tu = BuildingRoom::where('floor_id', $floorTwo->id)->where('room_code', 'TU')->firstOrFail();
        $kasubag = BuildingRoom::where('floor_id', $floorTwo->id)->where('room_code', 'KASUBAG-TU')->firstOrFail();
        $this->assertSame($tu->id, $kasubag->parent_room_id);

        $studio = Building::where('code', 'TVRI-STUDIO')->firstOrFail();
        $this->assertSame(2, $studio->floors()->count());
        $museum = Building::where('code', 'TVRI-MUSEUM')->firstOrFail();
        $this->assertSame(1, $museum->floors()->count());

        $this->assertFalse($old->fresh()->is_active);
        $this->assertFalse($oldCheckpoint->fresh()->is_active);
        $this->assertSame('TVRI-POS_SATPAM', Checkpoint::where('code', 'CP-POS-UTAMA')->firstOrFail()->zone->building->code);
    }
}
