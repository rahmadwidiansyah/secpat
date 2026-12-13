<?php

namespace Database\Seeders;

use App\Models\Building;
use App\Models\BuildingFloor;
use App\Models\BuildingRoom;
use App\Models\Checkpoint;
use App\Models\Zone;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;

/**
 * Rebuilds the master data around the map design (TVRI Jateng compound).
 *
 * The two old demo buildings are deactivated instead of hard-deleted: they are
 * referenced by patrol history, incidents, and duty sessions. Their checkpoints
 * are deactivated so the mobile bootstrap only sends the TVRI set.
 *
 * Idempotent: every row is upserted by a stable natural key.
 */
class TvriSiteSeeder extends Seeder
{
    /** @var array<string, array{name:string, sub:string, floors:array}> */
    private const SITE = [
        'GPO' => [
            'name' => 'Gedung GPO',
            'sub' => 'Kantor TU, Keuangan, Kepsta, SDM, Sekre & Ruang Rapat',
            'floors' => [
                [
                    'code' => 'L1', 'number' => 1, 'name' => 'Lantai 1',
                    'rooms' => [
                        ['code' => 'LOBBY', 'name' => 'Lobby', 'type' => 'lobby'],
                        ['code' => 'RAPAT', 'name' => 'Ruang Rapat', 'type' => 'meeting'],
                        ['code' => 'SDM', 'name' => 'Ruang SDM', 'type' => 'office'],
                        ['code' => 'TOILET', 'name' => 'Toilet', 'type' => 'toilet'],
                        ['code' => 'TANGGA', 'name' => 'Tangga Naik', 'type' => 'stairs'],
                        ['code' => 'RUANG-1', 'name' => 'Ruang Belum Bernama 1', 'type' => 'office', 'status' => 'draft'],
                        ['code' => 'RUANG-2', 'name' => 'Ruang Belum Bernama 2', 'type' => 'office', 'status' => 'draft'],
                    ],
                ],
                [
                    'code' => 'L2', 'number' => 2, 'name' => 'Lantai 2',
                    'rooms' => [
                        ['code' => 'TOILET', 'name' => 'Toilet', 'type' => 'toilet'],
                        ['code' => 'DAPUR', 'name' => 'Dapur', 'type' => 'kitchen'],
                        ['code' => 'KEUANGAN', 'name' => 'Keuangan', 'type' => 'office'],
                        ['code' => 'SEKRETARIAT', 'name' => 'Sekretariat', 'type' => 'office'],
                        ['code' => 'TU', 'name' => 'Tata Usaha', 'type' => 'office'],
                        ['code' => 'KEPSTA', 'name' => 'Ruang Kepala Stasiun', 'type' => 'office'],
                        ['code' => 'KASUBAG-TU', 'name' => 'Ruang Kepala Sub Bagian Tata Usaha', 'type' => 'office', 'parent' => 'TU'],
                    ],
                ],
            ],
        ],
        'STUDIO' => [
            'name' => 'Gedung Studio Utama',
            'sub' => 'Studio Siaran, Berita, Teknik & Master Control',
            'floors' => [
                [
                    'code' => 'L1', 'number' => 1, 'name' => 'Lantai 1',
                    'rooms' => [
                        ['code' => 'LOBBY', 'name' => 'Lobby Studio', 'type' => 'lobby'],
                        ['code' => 'STUDIO-1', 'name' => 'Studio 1', 'type' => 'studio'],
                        ['code' => 'STUDIO-2', 'name' => 'Studio 2', 'type' => 'studio'],
                        ['code' => 'MCR', 'name' => 'MCR', 'type' => 'studio'],
                        ['code' => 'BERITA', 'name' => 'Ruang Berita', 'type' => 'office'],
                        ['code' => 'TOILET', 'name' => 'Toilet', 'type' => 'toilet'],
                        ['code' => 'TANGGA', 'name' => 'Tangga Naik', 'type' => 'stairs'],
                    ],
                ],
                [
                    'code' => 'L2', 'number' => 2, 'name' => 'Lantai 2',
                    'rooms' => [
                        ['code' => 'MASTER', 'name' => 'Master Control', 'type' => 'studio'],
                        ['code' => 'TEKNIK', 'name' => 'Ruang Teknik', 'type' => 'office'],
                        ['code' => 'ARSIP', 'name' => 'Ruang Arsip', 'type' => 'archive'],
                        ['code' => 'TOILET', 'name' => 'Toilet', 'type' => 'toilet'],
                        ['code' => 'KORIDOR', 'name' => 'Koridor', 'type' => 'corridor'],
                    ],
                ],
            ],
        ],
        'MUSEUM' => [
            'name' => 'Museum TVRI',
            'sub' => 'Galeri & Arsip Penyiaran (Belakang Studio)',
            'floors' => [[
                'code' => 'L1', 'number' => 1, 'name' => 'Lantai 1',
                'rooms' => [
                    ['code' => 'GALERI', 'name' => 'Galeri Museum', 'type' => 'museum'],
                    ['code' => 'ARSIP', 'name' => 'Ruang Arsip', 'type' => 'archive'],
                    ['code' => 'TOILET', 'name' => 'Toilet', 'type' => 'toilet'],
                ],
            ]],
        ],
        'BADMINTON' => [
            'name' => 'Lapangan Badminton Indoor',
            'sub' => 'GOR Indoor Kompleks Timur Laut',
            'floors' => [[
                'code' => 'L1', 'number' => 1, 'name' => 'Lantai 1',
                'rooms' => [
                    ['code' => 'LAPANGAN', 'name' => 'Lapangan Badminton', 'type' => 'sport'],
                    ['code' => 'GANTI', 'name' => 'Ruang Ganti', 'type' => 'locker'],
                    ['code' => 'TOILET', 'name' => 'Toilet', 'type' => 'toilet'],
                ],
            ]],
        ],
        'TENIS' => [
            'name' => 'Lapangan Tenis',
            'sub' => 'Lapangan Olahraga Outdoor (Sebelah Studio)',
            'floors' => [[
                'code' => 'L1', 'number' => 1, 'name' => 'Lapangan',
                'rooms' => [
                    ['code' => 'LAPANGAN', 'name' => 'Lapangan Tenis', 'type' => 'sport'],
                    ['code' => 'GANTI', 'name' => 'Ruang Ganti', 'type' => 'locker'],
                ],
            ]],
        ],
        'GUDANG_1' => [
            'name' => 'Bangunan Utara 1',
            'sub' => 'Area Utilitas & Gudang Utara',
            'floors' => [[
                'code' => 'L1', 'number' => 1, 'name' => 'Lantai 1',
                'rooms' => [
                    ['code' => 'GUDANG', 'name' => 'Gudang Utama', 'type' => 'warehouse'],
                    ['code' => 'UTILITAS', 'name' => 'Ruang Utilitas', 'type' => 'utility'],
                ],
            ]],
        ],
        'GUDANG_2' => [
            'name' => 'Bangunan Utara 2',
            'sub' => 'Area Pendukung Utara',
            'floors' => [[
                'code' => 'L1', 'number' => 1, 'name' => 'Lantai 1',
                'rooms' => [
                    ['code' => 'ARSIP', 'name' => 'Gudang Arsip', 'type' => 'archive'],
                ],
            ]],
        ],
        'KANTIN' => [
            'name' => 'Kantin TVRI',
            'sub' => 'Kantin Pegawai (Sisi Barat Luar Jalan)',
            'floors' => [[
                'code' => 'L1', 'number' => 1, 'name' => 'Lantai 1',
                'rooms' => [
                    ['code' => 'MAKAN', 'name' => 'Area Makan', 'type' => 'canteen'],
                    ['code' => 'DAPUR', 'name' => 'Dapur Kantin', 'type' => 'kitchen'],
                    ['code' => 'KASIR', 'name' => 'Kasir', 'type' => 'office'],
                    ['code' => 'TOILET', 'name' => 'Toilet', 'type' => 'toilet'],
                ],
            ]],
        ],
        'POS_SATPAM' => [
            'name' => 'Pos Satpam Utama',
            'sub' => 'Pos Penjagaan di Sisi Kiri Gerbang Masuk Selatan',
            'floors' => [[
                'code' => 'L1', 'number' => 1, 'name' => 'Lantai 1',
                'rooms' => [
                    ['code' => 'POS', 'name' => 'Pos Jaga', 'type' => 'guard'],
                    ['code' => 'ISTIRAHAT', 'name' => 'Ruang Istirahat', 'type' => 'rest'],
                    ['code' => 'TOILET', 'name' => 'Toilet', 'type' => 'toilet'],
                ],
            ]],
        ],
        'PARKIR_GERBANG' => [
            'name' => 'Parkir Kecil Gerbang',
            'sub' => 'Area Parkir Kecil Sisi Kiri Pos Satpam',
            'floors' => [[
                'code' => 'L1', 'number' => 1, 'name' => 'Area Parkir',
                'rooms' => [
                    ['code' => 'PARKIR', 'name' => 'Area Parkir', 'type' => 'parking'],
                    ['code' => 'POS', 'name' => 'Pos Parkir', 'type' => 'guard'],
                ],
            ]],
        ],
        'MUSHOLA' => [
            'name' => 'Mushola',
            'sub' => 'Mushola Kompleks (Sebelah Kiri Parkir Kecil)',
            'floors' => [[
                'code' => 'L1', 'number' => 1, 'name' => 'Lantai 1',
                'rooms' => [
                    ['code' => 'SHOLAT', 'name' => 'Area Sholat', 'type' => 'worship'],
                    ['code' => 'WUDHU', 'name' => 'Tempat Wudhu', 'type' => 'worship'],
                    ['code' => 'TOILET', 'name' => 'Toilet', 'type' => 'toilet'],
                ],
            ]],
        ],
        'PARKIR_SELATAN' => [
            'name' => 'Parkir Selatan GPO',
            'sub' => 'Area Parkir Sebelah Kiri Mushola',
            'floors' => [[
                'code' => 'L1', 'number' => 1, 'name' => 'Area Parkir',
                'rooms' => [['code' => 'PARKIR', 'name' => 'Area Parkir', 'type' => 'parking']],
            ]],
        ],
        'PARKIR_BARAT' => [
            'name' => 'Parkir Samping Studio',
            'sub' => 'Area Parkir Barat Studio (Dekat Tower Pemancar)',
            'floors' => [[
                'code' => 'L1', 'number' => 1, 'name' => 'Area Parkir',
                'rooms' => [['code' => 'PARKIR', 'name' => 'Area Parkir', 'type' => 'parking']],
            ]],
        ],
        'PARKIR_BELAKANG_GPO' => [
            'name' => 'Parkir Belakang GPO',
            'sub' => 'Area Parkir Sisi Barat Luar Jalan GPO',
            'floors' => [[
                'code' => 'L1', 'number' => 1, 'name' => 'Area Parkir',
                'rooms' => [['code' => 'PARKIR', 'name' => 'Area Parkir', 'type' => 'parking']],
            ]],
        ],
    ];

    /** Footprints from the map design, in design units (~0.45 m each). */
    private const FOOTPRINTS = [
        'STUDIO' => [124, 104],
        'GPO' => [28, 94],
        'MUSEUM' => [92, 44],
        'BADMINTON' => [62, 56],
        'TENIS' => [52, 94],
        'GUDANG_1' => [38, 48],
        'GUDANG_2' => [36, 42],
        'KANTIN' => [24, 58],
        'POS_SATPAM' => [22, 22],
        'PARKIR_GERBANG' => [20, 28],
        'MUSHOLA' => [44, 42],
        'PARKIR_SELATAN' => [46, 38],
        'PARKIR_BARAT' => [36, 24],
        'PARKIR_BELAKANG_GPO' => [24, 88],
    ];

    /** @var array<int, array{code:string, name:string, building:string, floor:string, room:string, lat:float, lng:float}> */
    private const CHECKPOINTS = [
        ['code' => 'CP-POS-UTAMA', 'name' => 'Pos Satpam & Gerbang', 'building' => 'POS_SATPAM', 'floor' => 'L1', 'room' => 'POS', 'lat' => -7.03985, 'lng' => 110.48742],
        ['code' => 'CP-MUSHOLA', 'name' => 'Area Mushola & Parkir', 'building' => 'MUSHOLA', 'floor' => 'L1', 'room' => 'SHOLAT', 'lat' => -7.03978, 'lng' => 110.48718],
        ['code' => 'CP-GPO-LOBBY', 'name' => 'Gedung GPO (TU & Kepsta)', 'building' => 'GPO', 'floor' => 'L1', 'room' => 'LOBBY', 'lat' => -7.0395213, 'lng' => 110.4870336],
        ['code' => 'CP-KANTIN', 'name' => 'Kantin & Parkir Barat', 'building' => 'KANTIN', 'floor' => 'L1', 'room' => 'MAKAN', 'lat' => -7.03908, 'lng' => 110.48681],
        ['code' => 'CP-STD-LOBBY', 'name' => 'Lobby Studio Utama', 'building' => 'STUDIO', 'floor' => 'L1', 'room' => 'LOBBY', 'lat' => -7.0392021, 'lng' => 110.4873878],
        ['code' => 'CP-MUSEUM', 'name' => 'Museum TVRI', 'building' => 'MUSEUM', 'floor' => 'L1', 'room' => 'GALERI', 'lat' => -7.03855, 'lng' => 110.48748],
        ['code' => 'CP-GOR-INDOOR', 'name' => 'Badminton Indoor', 'building' => 'BADMINTON', 'floor' => 'L1', 'room' => 'LAPANGAN', 'lat' => -7.038482, 'lng' => 110.487823],
        ['code' => 'CP-TENIS', 'name' => 'Lapangan Tenis Timur', 'building' => 'TENIS', 'floor' => 'L1', 'room' => 'LAPANGAN', 'lat' => -7.03901, 'lng' => 110.48782],
    ];

    public function run(): void
    {
        DB::transaction(function () {
            $this->retireOldDemoData();

            foreach (self::SITE as $key => $data) {
                $building = Building::updateOrCreate(
                    ['code' => 'TVRI-'.$key],
                    [
                        'name' => $data['name'],
                        'description' => $data['sub'],
                        'is_active' => true,
                    ],
                );

                foreach ($data['floors'] as $floorData) {
                    $floor = BuildingFloor::updateOrCreate(
                        ['building_id' => $building->id, 'floor_code' => $floorData['code']],
                        [
                            'floor_number' => $floorData['number'],
                            'name' => $floorData['name'],
                            'elevation_m' => ($floorData['number'] - 1) * 3.6,
                            'floor_height_m' => 3.6,
                            'description' => 'Data master dari desain peta kompleks.',
                            'verification_status' => 'draft',
                            'is_active' => true,
                        ],
                    );

                    Zone::updateOrCreate(
                        ['building_id' => $building->id, 'code' => 'Z-'.$key.'-'.$floorData['code']],
                        [
                            'name' => $data['name'].' · '.$floorData['name'],
                            'floor_label' => $floorData['name'],
                            'description' => 'Zona operasional untuk lantai ini.',
                            'is_active' => true,
                        ],
                    );

                    $footprint = self::FOOTPRINTS[$key] ?? [40, 30];
                    $roomCount = count($floorData['rooms']);
                    foreach ($floorData['rooms'] as $index => $roomData) {
                        $geometry = $this->geometryFor($index, $roomData['type'], $roomCount, $footprint);
                        BuildingRoom::updateOrCreate(
                            ['floor_id' => $floor->id, 'room_code' => $roomData['code']],
                            [
                                'name' => $roomData['name'],
                                'aliases' => [$roomData['name'], $roomData['code']],
                                'room_type' => $roomData['type'],
                                'function_description' => 'Data master dari desain peta kompleks.',
                                'length_m' => $geometry['w'],
                                'width_m' => $geometry['h'],
                                'area_m2' => $geometry['w'] * $geometry['h'],
                                'boundary' => $geometry['boundary'],
                                'center_x' => $geometry['cx'],
                                'center_y' => $geometry['cy'],
                                'verification_status' => $roomData['status'] ?? 'draft',
                                'is_active' => true,
                            ],
                        );
                    }

                    foreach ($floorData['rooms'] as $roomData) {
                        $parentCode = $roomData['parent'] ?? null;
                        if ($parentCode === null) {
                            continue;
                        }
                        $room = BuildingRoom::where('floor_id', $floor->id)
                            ->where('room_code', $roomData['code'])
                            ->first();
                        $parent = BuildingRoom::where('floor_id', $floor->id)
                            ->where('room_code', $parentCode)
                            ->first();
                        if ($room !== null && $parent !== null) {
                            $room->forceFill(['parent_room_id' => $parent->id])->save();
                        }
                    }
                }
            }

            foreach (self::CHECKPOINTS as $cp) {
                $building = Building::where('code', 'TVRI-'.$cp['building'])->first();
                $floor = $building?->floors()->where('floor_code', $cp['floor'])->first();
                $zone = $building === null
                    ? null
                    : Zone::where('building_id', $building->id)
                        ->where('code', 'Z-'.$cp['building'].'-'.$cp['floor'])
                        ->first();
                $room = $floor === null
                    ? null
                    : BuildingRoom::where('floor_id', $floor->id)
                        ->where('room_code', $cp['room'])
                        ->first();

                Checkpoint::updateOrCreate(
                    ['code' => $cp['code']],
                    [
                        'zone_id' => $zone?->id,
                        'room_id' => $room?->id,
                        'name' => $cp['name'],
                        'latitude' => $cp['lat'],
                        'longitude' => $cp['lng'],
                        'is_active' => true,
                    ],
                );
            }
        });
    }

    private function retireOldDemoData(): void
    {
        $oldBuildings = Building::whereIn('code', ['BLD-UTAMA', 'BLD-PARKIR'])->get();

        foreach ($oldBuildings as $building) {
            $zoneIds = Zone::where('building_id', $building->id)->pluck('id');
            Checkpoint::whereIn('zone_id', $zoneIds)->update([
                'is_active' => false,
                'room_id' => null,
            ]);
            Zone::whereIn('id', $zoneIds)->update(['is_active' => false]);
            $building->forceFill(['is_active' => false])->save();
        }
    }

    /**
     * @return array{boundary: list<array{x:float,y:float}>, cx:float, cy:float, w:float, h:float}
     */
    private function geometryFor(int $index, string $type, int $roomCount, array $footprint): array
    {
        // One layout unit is ~0.45 m in the map design.
        $buildingW = $footprint[0] * 0.45;
        $buildingD = $footprint[1] * 0.45;

        $columns = max(1, min(3, (int) ceil(sqrt(max(1, $roomCount)))));
        $rows = max(1, (int) ceil($roomCount / $columns));
        $cellW = $buildingW / $columns;
        $cellH = $buildingD / $rows;
        $w = max(2.0, $cellW - 0.8);
        $h = max(2.0, $cellH - 0.8);

        $col = $index % $columns;
        $row = intdiv($index, $columns);
        $x = $col * $cellW + 0.4;
        $y = $buildingD - ($row + 1) * $cellH + 0.4;

        return [
            'boundary' => [
                ['x' => $x, 'y' => $y],
                ['x' => $x + $w, 'y' => $y],
                ['x' => $x + $w, 'y' => $y + $h],
                ['x' => $x, 'y' => $y + $h],
            ],
            'cx' => $x + $w / 2,
            'cy' => $y + $h / 2,
            'w' => $w,
            'h' => $h,
        ];
    }
}
