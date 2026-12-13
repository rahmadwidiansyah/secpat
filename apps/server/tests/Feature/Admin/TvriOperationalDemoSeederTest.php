<?php

namespace Tests\Feature\Admin;

use App\Models\Building;
use App\Models\Checkpoint;
use App\Models\User;
use Database\Seeders\TvriOperationalDemoSeeder;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Tests\Feature\ApiTestCase;

class TvriOperationalDemoSeederTest extends ApiTestCase
{
    public function test_seeder_resets_operations_and_creates_a_guard01_schedule(): void
    {
        $this->supervisor();
        $this->guardUser(['username' => 'guard01']);
        DB::table('shifts')->insert([
            'id' => (string) Str::uuid(),
            'code' => 'SH-PAGI',
            'name' => 'Shift Pagi',
            'starts_at' => '08:00',
            'ends_at' => '16:00',
            'is_active' => true,
        ]);

        $this->seed(TvriOperationalDemoSeeder::class);
        $this->seed(TvriOperationalDemoSeeder::class);

        $this->assertSame(14, Building::where('code', 'like', 'TVRI-%')->where('is_active', true)->count());
        $this->assertSame(0, Building::whereIn('code', ['BLD-UTAMA', 'BLD-PARKIR'])->count());
        $this->assertSame(8, Checkpoint::count());
        $this->assertSame(1, DB::table('patrol_routes')->count());
        $this->assertSame(8, DB::table('patrol_route_checkpoints')->count());
        $this->assertSame(1, DB::table('patrol_schedules')->where('status', 'published')->count());

        $guard = User::where('username', 'guard01')->firstOrFail();
        $assignment = DB::table('schedule_assignments')->where('guard_user_id', $guard->id)->first();
        $this->assertNotNull($assignment);
        $this->assertSame('assigned', $assignment->status);

        $this->assertSame(0, DB::table('incidents')->count());
        $this->assertSame(0, DB::table('patrol_sessions')->count());
        $this->assertSame(0, DB::table('duty_sessions')->count());
    }
}
