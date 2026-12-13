<?php

namespace Database\Seeders;

use App\Models\Building;
use App\Models\BuildingFloor;
use App\Models\BuildingRoom;
use App\Models\Checkpoint;
use Illuminate\Database\Seeder;

/**
 * Idempotent demo directory for the two seeded buildings. Coordinates are a
 * simple local grid in metres, not surveyed positions.
 */
class BuildingDirectoryDemoSeeder extends Seeder
{
    public function run(): void
    {
        $utama = Building::query()->where('code', 'BLD-UTAMA')->first();
        if ($utama !== null) {
            $l1 = $this->floor($utama, 'L1', 1, 'Lantai 1', 0, 3.6);
            $this->room($l1, 'R-LOBBY', 'Lobby Utama', 'lobby', [[0, 0], [20, 0], [20, 12], [0, 12]]);
            $this->room($l1, 'R-SECURITY', 'Ruang Keamanan', 'office', [[20, 0], [32, 0], [32, 12], [20, 12]]);
            $this->room($l1, 'R-CORRIDOR-1', 'Koridor Lantai 1', 'corridor', [[0, 12], [32, 12], [32, 16], [0, 16]]);
            $this->linkCheckpoint('CP-U1-LOBBY', 'R-LOBBY');
            $this->linkCheckpoint('CP-U1-PINTU', 'R-SECURITY');

            $l2 = $this->floor($utama, 'L2', 2, 'Lantai 2', 3.6, 3.6);
            $this->room($l2, 'R-MEETING', 'Ruang Rapat', 'meeting', [[0, 0], [14, 0], [14, 10], [0, 10]]);
            $this->room($l2, 'R-MONITOR', 'Ruang Monitoring', 'office', [[14, 0], [28, 0], [28, 10], [14, 10]]);
            $this->room($l2, 'R-CORRIDOR-2', 'Koridor Lantai 2', 'corridor', [[0, 10], [28, 10], [28, 14], [0, 14]]);
            $this->linkCheckpoint('CP-U2-LIFT', 'R-CORRIDOR-2');
            $this->linkCheckpoint('CP-U2-ATAP', 'R-MONITOR');
        }

        $parkir = Building::query()->where('code', 'BLD-PARKIR')->first();
        if ($parkir !== null) {
            $p1 = $this->floor($parkir, 'P1', 1, 'Lantai Parkir 1', 0, 3);
            $this->room($p1, 'R-GATE', 'Gerbang Parkir', 'gate', [[0, 0], [10, 0], [10, 8], [0, 8]]);
            $this->room($p1, 'R-RAMP', 'Ramp Masuk', 'corridor', [[10, 0], [22, 0], [22, 8], [10, 8]]);
            $this->room($p1, 'R-PARK-1', 'Area Parkir 1', 'parking', [[0, 8], [40, 8], [40, 30], [0, 30]]);
            $this->linkCheckpoint('CP-P1-GERBANG', 'R-GATE');
            $this->linkCheckpoint('CP-P1-RAMP', 'R-RAMP');

            $b1 = $this->floor($parkir, 'B1', -1, 'Basement', -3, 3);
            $this->room($b1, 'R-POS', 'Pos Parkir', 'pos', [[0, 0], [8, 0], [8, 6], [0, 6]]);
            $this->room($b1, 'R-BASEMENT', 'Area Parkir Basement', 'parking', [[8, 0], [44, 0], [44, 24], [8, 24]]);
            $this->linkCheckpoint('CP-P2-POS', 'R-POS');
            $this->linkCheckpoint('CP-P2-BASEMENT', 'R-BASEMENT');
        }
    }

    private function floor(
        Building $building,
        string $code,
        int $number,
        string $name,
        float $elevation,
        float $height,
    ): BuildingFloor {
        return BuildingFloor::query()->updateOrCreate(
            ['building_id' => $building->id, 'floor_code' => $code],
            [
                'floor_number' => $number,
                'name' => $name,
                'elevation_m' => $elevation,
                'floor_height_m' => $height,
                'description' => 'Data demo direktori gedung.',
                'verification_status' => 'verified',
                'is_active' => true,
            ],
        );
    }

    /**
     * @param  list<list<int|float>>  $points
     */
    private function room(
        BuildingFloor $floor,
        string $code,
        string $name,
        string $type,
        array $points,
    ): BuildingRoom {
        $boundary = array_map(fn (array $p) => ['x' => $p[0], 'y' => $p[1]], $points);
        $centerX = array_sum(array_column($boundary, 'x')) / count($boundary);
        $centerY = array_sum(array_column($boundary, 'y')) / count($boundary);

        return BuildingRoom::query()->updateOrCreate(
            ['floor_id' => $floor->id, 'room_code' => $code],
            [
                'name' => $name,
                'aliases' => [$name, $code],
                'room_type' => $type,
                'function_description' => 'Data demo untuk denah lantai.',
                'boundary' => $boundary,
                'center_x' => $centerX,
                'center_y' => $centerY,
                'verification_status' => 'verified',
                'is_active' => true,
            ],
        );
    }

    private function linkCheckpoint(string $checkpointCode, string $roomCode): void
    {
        $checkpoint = Checkpoint::query()->where('code', $checkpointCode)->first();
        if ($checkpoint === null) {
            return;
        }

        $room = BuildingRoom::query()
            ->where('room_code', $roomCode)
            ->whereHas('floor.building', function ($query) use ($checkpoint) {
                $query->where('id', $checkpoint->zone?->building_id);
            })
            ->first();

        if ($room !== null) {
            $checkpoint->forceFill(['room_id' => $room->id])->save();
        }
    }
}
