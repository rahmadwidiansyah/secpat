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
        $this->assertSame(68, BuildingRoom::whereHas('floor.building', fn ($q) => $q->where('code', 'like', 'TVRI-%'))->count());
        $this->assertSame(8, Checkpoint::where('is_active', true)->count());

        $gpo = Building::where('code', 'TVRI-GPO')->firstOrFail();
        $this->assertSame(2, $gpo->floors()->count());
        $floorOne = $gpo->floors()->where('floor_code', 'L1')->firstOrFail();
        $floorTwo = $gpo->floors()->where('floor_code', 'L2')->firstOrFail();
        $this->assertSame(5, $floorOne->rooms()->count());
        $this->assertSame(7, $floorTwo->rooms()->count());

        $rapat = BuildingRoom::where('floor_id', $floorOne->id)->where('room_code', 'RAPAT')->firstOrFail();
        $this->assertSame('Rapat GPO', $rapat->name);
        $this->assertContains('Ruang Rapat', $rapat->aliases);
        $sdm = BuildingRoom::where('floor_id', $floorOne->id)->where('room_code', 'SDM')->firstOrFail();
        $this->assertSame('Ruang SDM', $sdm->name);
        $lobbyGpo = BuildingRoom::where('floor_id', $floorOne->id)->where('room_code', 'LOBBY')->firstOrFail();
        $this->assertSame('Lobby', $lobbyGpo->name);

        $tu = BuildingRoom::where('floor_id', $floorTwo->id)->where('room_code', 'TU')->firstOrFail();
        $kasubag = BuildingRoom::where('floor_id', $floorTwo->id)->where('room_code', 'KASUBAG-TU')->firstOrFail();
        $this->assertSame($tu->id, $kasubag->parent_room_id);
        $keuangan = BuildingRoom::where('floor_id', $floorTwo->id)->where('room_code', 'KEUANGAN')->firstOrFail();
        $this->assertSame('Keuangan', $keuangan->name);
        $kepsta = BuildingRoom::where('floor_id', $floorTwo->id)->where('room_code', 'KEPSTA')->firstOrFail();
        $this->assertSame('R. Kepsta', $kepsta->name);

        $studio = Building::where('code', 'TVRI-STUDIO')->firstOrFail();
        $this->assertSame(2, $studio->floors()->count());
        $studioOne = $studio->floors()->where('floor_code', 'L1')->firstOrFail();
        $studioTwo = $studio->floors()->where('floor_code', 'L2')->firstOrFail();
        $this->assertSame(13, $studioOne->rooms()->count());
        $this->assertSame(8, $studioTwo->rooms()->count());
        $this->assertSame(
            ['BMN', 'DRIVER', 'KEPUSTAKAAN', 'KMB', 'LOBBY', 'MASTER', 'MCR', 'PROGRAM-PROMO', 'PU', 'STL', 'STUDIO-1', 'STUDIO-2', 'TEKNIK-ATAS', 'TEKNIK-BAWAH', 'VIP'],
            BuildingRoom::whereHas('floor.building', fn ($q) => $q->where('code', 'TVRI-STUDIO'))
                ->whereIn('name', ['BMN', 'Driver', 'Kepustakaan', 'KMB', 'Lobby Studio', 'Master Control', 'MCR', 'Program dan Promo', 'PU', 'STL', 'Studio 1', 'Studio 2 (Berita)', 'Teknik Atas', 'Teknik Bawah', 'VIP'])
                ->orderBy('room_code')
                ->pluck('room_code')
                ->all(),
        );
        $studioTwoRoom = BuildingRoom::where('floor_id', $studioOne->id)->where('room_code', 'STUDIO-2')->firstOrFail();
        $this->assertSame('Studio 2 (Berita)', $studioTwoRoom->name);
        $this->assertContains('Studio 2', $studioTwoRoom->aliases);
        $this->assertSame('Ruang Berita', BuildingRoom::where('floor_id', $studioOne->id)->where('room_code', 'BERITA')->firstOrFail()->name);

        $museum = Building::where('code', 'TVRI-MUSEUM')->firstOrFail();
        $this->assertSame(1, $museum->floors()->count());

        $this->assertFalse($old->fresh()->is_active);
        $this->assertFalse($oldCheckpoint->fresh()->is_active);
        $this->assertSame('TVRI-POS_SATPAM', Checkpoint::where('code', 'CP-POS-UTAMA')->firstOrFail()->zone->building->code);
    }

    public function test_seeder_deactivates_rooms_removed_from_master_data(): void
    {
        $this->seed(TvriSiteSeeder::class);

        $gpo = Building::where('code', 'TVRI-GPO')->firstOrFail();
        $floorOne = $gpo->floors()->where('floor_code', 'L1')->firstOrFail();
        $stale = BuildingRoom::create([
            'floor_id' => $floorOne->id,
            'room_code' => 'RUANG-LAMA',
            'name' => 'Ruang Lama',
            'room_type' => 'office',
            'verification_status' => 'draft',
        ]);

        $this->seed(TvriSiteSeeder::class);

        $this->assertFalse($stale->fresh()->is_active);
        $this->assertSame(
            68,
            BuildingRoom::where('is_active', true)
                ->whereHas('floor.building', fn ($q) => $q->where('code', 'like', 'TVRI-%'))
                ->count(),
        );
    }
}
