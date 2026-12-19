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
                        ['code' => 'LOBBY', 'name' => 'Lobby', 'type' => 'lobby', 'aliases' => ['Lobby GPO']],
                        ['code' => 'RAPAT', 'name' => 'Rapat GPO', 'type' => 'meeting', 'aliases' => ['Ruang Rapat', 'Rapat GPO']],
                        ['code' => 'SDM', 'name' => 'Ruang SDM', 'type' => 'office', 'aliases' => ['SDM']],
                        ['code' => 'TOILET', 'name' => 'Toilet', 'type' => 'toilet'],
                        ['code' => 'TANGGA', 'name' => 'Tangga Naik', 'type' => 'stairs'],
                    ],
                ],
                [
                    'code' => 'L2', 'number' => 2, 'name' => 'Lantai 2',
                    'rooms' => [
                        ['code' => 'TOILET', 'name' => 'Toilet', 'type' => 'toilet'],
                        ['code' => 'DAPUR', 'name' => 'Dapur', 'type' => 'kitchen'],
                        ['code' => 'KEUANGAN', 'name' => 'Keuangan', 'type' => 'office'],
                        ['code' => 'SEKRETARIAT', 'name' => 'Sekretariat', 'type' => 'office'],
                        ['code' => 'TU', 'name' => 'Tata Usaha', 'type' => 'office', 'aliases' => ['TU', 'Tata Usaha']],
                        ['code' => 'KEPSTA', 'name' => 'R. Kepsta', 'type' => 'office', 'aliases' => ['Ruang Kepala Stasiun', 'Ruang Kepsta', 'Kepsta', 'Kepala Stasiun']],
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
                        ['code' => 'LOBBY', 'name' => 'Lobby Studio', 'type' => 'lobby', 'aliases' => ['Lobby']],
                        ['code' => 'STUDIO-1', 'name' => 'Studio 1', 'type' => 'studio'],
                        ['code' => 'STUDIO-2', 'name' => 'Studio 2 (Berita)', 'type' => 'studio', 'aliases' => ['Studio 2']],
                        ['code' => 'BERITA', 'name' => 'Ruang Berita', 'type' => 'office', 'aliases' => ['Berita']],
                        ['code' => 'PROGRAM-PROMO', 'name' => 'Program dan Promo', 'type' => 'office'],
                        ['code' => 'KMB', 'name' => 'KMB', 'type' => 'office'],
                        ['code' => 'STL', 'name' => 'STL', 'type' => 'office'],
                        ['code' => 'VIP', 'name' => 'VIP', 'type' => 'office'],
                        ['code' => 'DRIVER', 'name' => 'Driver', 'type' => 'office'],
                        ['code' => 'MCR', 'name' => 'MCR', 'type' => 'studio'],
                        ['code' => 'TEKNIK-BAWAH', 'name' => 'Teknik Bawah', 'type' => 'office'],
                        ['code' => 'TOILET', 'name' => 'Toilet', 'type' => 'toilet'],
                        ['code' => 'TANGGA', 'name' => 'Tangga Naik', 'type' => 'stairs'],
                    ],
                ],
                [
                    'code' => 'L2', 'number' => 2, 'name' => 'Lantai 2',
                    'rooms' => [
                        ['code' => 'MASTER', 'name' => 'Master Control', 'type' => 'studio'],
                        ['code' => 'TEKNIK-ATAS', 'name' => 'Teknik Atas', 'type' => 'office'],
                        ['code' => 'BMN', 'name' => 'BMN', 'type' => 'office'],
                        ['code' => 'PU', 'name' => 'PU', 'type' => 'office'],
                        ['code' => 'KEPUSTAKAAN', 'name' => 'Kepustakaan', 'type' => 'archive'],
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
        'GEDUNG_3' => [
            'name' => 'Gedung 3',
            'sub' => 'Gedung Tambahan Barat Studio',
            'floors' => [[
                'code' => 'L1', 'number' => 1, 'name' => 'Lantai 1',
                'rooms' => [
                    ['code' => 'RUANG', 'name' => 'Ruang Utama', 'type' => 'office'],
                    ['code' => 'TOILET', 'name' => 'Toilet', 'type' => 'toilet'],
                ],
            ]],
        ],
        'PONDOK_INSPIRASI' => [
            'name' => 'Pondok Inspirasi',
            'sub' => 'Gazebo Taman Sisi Selatan',
            'floors' => [[
                'code' => 'L1', 'number' => 1, 'name' => 'Taman',
                'rooms' => [['code' => 'PONDOK', 'name' => 'Pondok Inspirasi', 'type' => 'lobby']],
            ]],
        ],
        'PANGGUNG' => [
            'name' => 'Panggung Acara',
            'sub' => 'Panggung Terbuka Kompleks',
            'floors' => [[
                'code' => 'L1', 'number' => 1, 'name' => 'Area Terbuka',
                'rooms' => [['code' => 'PANGGUNG', 'name' => 'Panggung Acara', 'type' => 'meeting']],
            ]],
        ],
        'PARKIR_GPO_SELATAN' => [
            'name' => 'Parkir Selatan GPO',
            'sub' => 'Area Parkir di Depan GPO',
            'floors' => [[
                'code' => 'L1', 'number' => 1, 'name' => 'Area Parkir',
                'rooms' => [['code' => 'PARKIR', 'name' => 'Area Parkir', 'type' => 'parking']],
            ]],
        ],
        'PARKIR_STUDIO_TIMUR' => [
            'name' => 'Parkir Timur Studio',
            'sub' => 'Area Parkir Sisi Timur Studio',
            'floors' => [[
                'code' => 'L1', 'number' => 1, 'name' => 'Area Parkir',
                'rooms' => [['code' => 'PARKIR', 'name' => 'Area Parkir', 'type' => 'parking']],
            ]],
        ],
        'PARKIR_STUDIO_UTARA' => [
            'name' => 'Parkir Utara Studio',
            'sub' => 'Area Parkir Sisi Utara Studio',
            'floors' => [[
                'code' => 'L1', 'number' => 1, 'name' => 'Area Parkir',
                'rooms' => [['code' => 'PARKIR', 'name' => 'Area Parkir', 'type' => 'parking']],
            ]],
        ],
        'PARKIR_MUSEUM' => [
            'name' => 'Parkir Museum',
            'sub' => 'Area Parkir Museum TVRI',
            'floors' => [[
                'code' => 'L1', 'number' => 1, 'name' => 'Area Parkir',
                'rooms' => [['code' => 'PARKIR', 'name' => 'Area Parkir', 'type' => 'parking']],
            ]],
        ],
        'PARKIR_KANTIN' => [
            'name' => 'Parkir Kantin',
            'sub' => 'Area Parkir Depan Kantin',
            'floors' => [[
                'code' => 'L1', 'number' => 1, 'name' => 'Area Parkir',
                'rooms' => [['code' => 'PARKIR', 'name' => 'Area Parkir', 'type' => 'parking']],
            ]],
        ],
    ];

    /** Footprints from the map design, in design units (~0.45 m each). */
    private const FOOTPRINTS = [
        'STUDIO' => [103.2, 129.2],
        'GPO' => [50.2, 87.1],
        'MUSEUM' => [70.4, 37.9],
        'BADMINTON' => [52.9, 62.2],
        'TENIS' => [49.3, 87.7],
        'GUDANG_1' => [33.6, 47.6],
        'GUDANG_2' => [24.8, 37.3],
        'KANTIN' => [21.5, 27.7],
        'POS_SATPAM' => [23.8, 27.4],
        'PARKIR_GERBANG' => [16.9, 30.7],
        'MUSHOLA' => [34, 34],
        'PARKIR_SELATAN' => [32.6, 14.5],
        'PARKIR_BARAT' => [29.8, 17.4],
        'PARKIR_BELAKANG_GPO' => [15.2, 66.6],
        'GEDUNG_3' => [25.3, 24.6],
        'PONDOK_INSPIRASI' => [18.5, 16.3],
        'PANGGUNG' => [32.6, 33],
        'PARKIR_GPO_SELATAN' => [36.8, 13],
        'PARKIR_STUDIO_TIMUR' => [31.8, 9.5],
        'PARKIR_STUDIO_UTARA' => [33.9, 8.8],
        'PARKIR_MUSEUM' => [31, 4.3],
        'PARKIR_KANTIN' => [20.2, 21.3],
    ];

    /** @var array<int, array{code:string, name:string, building:string, floor:string, room:string, lat:float, lng:float}> */
    private const CHECKPOINTS = [
        ['code' => 'CP-POS-UTAMA', 'name' => 'Pos Satpam & Gerbang', 'building' => 'POS_SATPAM', 'floor' => 'L1', 'room' => 'POS', 'lat' => -7.0398115, 'lng' => 110.4873814],
        ['code' => 'CP-MUSHOLA', 'name' => 'Area Mushola & Parkir', 'building' => 'MUSHOLA', 'floor' => 'L1', 'room' => 'SHOLAT', 'lat' => -7.0397422, 'lng' => 110.4871763],
        ['code' => 'CP-GPO-LOBBY', 'name' => 'Gedung GPO (TU & Kepsta)', 'building' => 'GPO', 'floor' => 'L1', 'room' => 'LOBBY', 'lat' => -7.0394885, 'lng' => 110.4870319],
        ['code' => 'CP-KANTIN', 'name' => 'Kantin & Parkir Barat', 'building' => 'KANTIN', 'floor' => 'L1', 'room' => 'MAKAN', 'lat' => -7.0391512, 'lng' => 110.4869079],
        ['code' => 'CP-STD-LOBBY', 'name' => 'Lobby Studio Utama', 'building' => 'STUDIO', 'floor' => 'L1', 'room' => 'LOBBY', 'lat' => -7.0390508, 'lng' => 110.4873422],
        ['code' => 'CP-MUSEUM', 'name' => 'Museum TVRI', 'building' => 'MUSEUM', 'floor' => 'L1', 'room' => 'GALERI', 'lat' => -7.0386695, 'lng' => 110.4874843],
        ['code' => 'CP-GOR-INDOOR', 'name' => 'Badminton Indoor', 'building' => 'BADMINTON', 'floor' => 'L1', 'room' => 'LAPANGAN', 'lat' => -7.0385662, 'lng' => 110.4877544],
        ['code' => 'CP-TENIS', 'name' => 'Lapangan Tenis Timur', 'building' => 'TENIS', 'floor' => 'L1', 'room' => 'LAPANGAN', 'lat' => -7.0390474, 'lng' => 110.4876362],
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
                                'parent_room_id' => null,
                                'name' => $roomData['name'],
                                'aliases' => array_values(array_unique(array_merge(
                                    [$roomData['name'], $roomData['code']],
                                    $roomData['aliases'] ?? [],
                                ))),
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

                    BuildingRoom::query()
                        ->where('floor_id', $floor->id)
                        ->whereNotIn('room_code', array_column($floorData['rooms'], 'code'))
                        ->update(['is_active' => false]);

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
