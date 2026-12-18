<?php

namespace Database\Seeders;

use App\Models\Building;
use App\Models\Checkpoint;
use App\Models\User;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

/**
 * Resets the demo operational data to the TVRI compound and creates one
 * published route, schedule, and assignment for guard01.
 *
 * Destructive: patrol history, incidents, duties, QR codes, checkpoints, and
 * old demo buildings are removed. Users, devices, settings, and audit logs
 * are kept. Run only on the demo installation.
 */
class TvriOperationalDemoSeeder extends Seeder
{
    private const CLEAR_ORDER = [
        'incident_action_media',
        'incident_actions',
        'incident_attachments',
        'incident_documents',
        'incident_assignments',
        'incident_recipients',
        'incidents',
        'face_verifications',
        'patrol_checklist_results',
        'patrol_event_media',
        'patrol_events',
        'patrol_session_checkpoints',
        'patrol_sessions',
        'duty_sessions',
        'assignment_routes',
        'schedule_assignments',
        'patrol_schedules',
        'shift_routes',
        'patrol_route_checkpoints',
        'patrol_routes',
        'checkpoint_qr_codes',
        'checkpoint_checklist_items',
        'checkpoints',
        'zones',
        'media_assets',
        'sync_changes',
    ];

    /** Order matches the design route: gate first, then the compound. */
    private const ROUTE = [
        'CP-POS-UTAMA',
        'CP-MUSHOLA',
        'CP-GPO-LOBBY',
        'CP-KANTIN',
        'CP-STD-LOBBY',
        'CP-MUSEUM',
        'CP-GOR-INDOOR',
        'CP-TENIS',
    ];

    public function run(): void
    {
        DB::transaction(function () {
            foreach (self::CLEAR_ORDER as $table) {
                DB::table($table)->delete();
            }

            $oldBuildingIds = DB::table('buildings')
                ->whereIn('code', ['BLD-UTAMA', 'BLD-PARKIR'])
                ->pluck('id');

            $oldFloorIds = DB::table('building_floors')
                ->whereIn('building_id', $oldBuildingIds)
                ->pluck('id');

            DB::table('building_rooms')->whereIn('floor_id', $oldFloorIds)->delete();
            DB::table('building_floors')->whereIn('building_id', $oldBuildingIds)->delete();
            DB::table('buildings')->whereIn('id', $oldBuildingIds)->delete();

            DB::table('device_sync_cursors')->update(['last_pull_cursor' => 0]);

            $this->call(TvriSiteSeeder::class);

            $this->createRouteAndSchedule();
        });
    }

    private function createRouteAndSchedule(): void
    {
        $supervisor = User::query()->where('role', 'supervisor')->orderBy('username')->first();
        $guard = User::query()->where('username', 'guard01')->first();
        $shiftId = DB::table('shifts')->where('code', 'SH-PAGI')->value('id')
            ?? DB::table('shifts')->orderBy('code')->value('id');

        if ($supervisor === null || $guard === null || $shiftId === null) {
            throw new \RuntimeException(
                'Seeder butuh supervisor, guard01, dan satu shift. Jalankan seeder akun terlebih dahulu.',
            );
        }

        $routeId = (string) Str::uuid();
        $now = now();
        DB::table('patrol_routes')->insert([
            'id' => $routeId,
            'code' => 'R-TVRI-PAGI',
            'name' => 'Rute Patroli TVRI',
            'description' => 'Rute keliling kompleks TVRI dari gerbang utama.',
            'sequence_mode' => 'fixed',
            'version' => 1,
            'estimated_duration_minutes' => 45,
            'selfie_min' => 1,
            'selfie_max' => 2,
            'is_active' => true,
            'created_by_user_id' => $supervisor->id,
            'created_at' => $now,
            'updated_at' => $now,
        ]);

        $checkpoints = Checkpoint::query()->whereIn('code', self::ROUTE)->get()->keyBy('code');
        $sequence = 1;
        foreach (self::ROUTE as $code) {
            $checkpoint = $checkpoints->get($code);
            if ($checkpoint === null) {
                continue;
            }
            DB::table('patrol_route_checkpoints')->insert([
                'id' => (string) Str::uuid(),
                'route_id' => $routeId,
                'checkpoint_id' => $checkpoint->id,
                'sequence_order' => $sequence++,
                'is_required' => true,
                'photo_required' => $checkpoint->requires_photo,
                'minimum_dwell_seconds' => 0,
                'created_at' => $now,
                'updated_at' => $now,
            ]);
        }

        $startsAt = $now->copy()->subMinutes(10);
        $endsAt = $now->copy()->addHours(8);
        $scheduleId = (string) Str::uuid();
        DB::table('patrol_schedules')->insert([
            'id' => $scheduleId,
            'shift_id' => $shiftId,
            'created_by_user_id' => $supervisor->id,
            'duty_date' => $startsAt->toDateString(),
            'starts_at' => $startsAt,
            'ends_at' => $endsAt,
            'early_start_minutes' => 30,
            'late_grace_minutes' => 120,
            'status' => 'published',
            'notes' => 'Jadwal demo TVRI untuk guard01.',
            'created_at' => $now,
            'updated_at' => $now,
        ]);

        $assignmentId = (string) Str::uuid();
        DB::table('schedule_assignments')->insert([
            'id' => $assignmentId,
            'schedule_id' => $scheduleId,
            'guard_user_id' => $guard->id,
            'window_start_at' => $startsAt->copy()->subMinutes(30),
            'window_end_at' => $endsAt->copy()->addMinutes(120),
            'status' => 'assigned',
            'created_at' => $now,
            'updated_at' => $now,
        ]);

        DB::table('assignment_routes')->insert([
            'id' => (string) Str::uuid(),
            'assignment_id' => $assignmentId,
            'route_id' => $routeId,
            'expected_patrol_count' => 1,
            'sort_order' => 0,
            'created_at' => $now,
            'updated_at' => $now,
        ]);

        DB::table('shift_routes')->insert([
            'id' => (string) Str::uuid(),
            'shift_id' => $shiftId,
            'route_id' => $routeId,
            'expected_patrol_count' => 1,
            'sort_order' => 0,
            'created_at' => $now,
            'updated_at' => $now,
        ]);
    }
}
