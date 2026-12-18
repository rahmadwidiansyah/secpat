<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Str;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('shift_routes', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('shift_id')->constrained('shifts')->restrictOnDelete();
            $table->foreignUuid('route_id')->constrained('patrol_routes')->restrictOnDelete();
            $table->unsignedInteger('expected_patrol_count')->default(1);
            $table->integer('sort_order')->default(0);
            $table->timestampsTz();

            $table->unique(['shift_id', 'route_id']);
        });
        DB::statement('ALTER TABLE shift_routes ADD CONSTRAINT shift_routes_expected_count_check CHECK (expected_patrol_count >= 1)');

        Schema::create('assignment_routes', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('assignment_id')->constrained('schedule_assignments')->cascadeOnDelete();
            $table->foreignUuid('route_id')->constrained('patrol_routes')->restrictOnDelete();
            $table->unsignedInteger('expected_patrol_count')->default(1);
            $table->integer('sort_order')->default(0);
            $table->timestampsTz();

            $table->unique(['assignment_id', 'route_id']);
        });
        DB::statement('ALTER TABLE assignment_routes ADD CONSTRAINT assignment_routes_expected_count_check CHECK (expected_patrol_count >= 1)');

        Schema::table('patrol_sessions', function (Blueprint $table) {
            $table->foreignUuid('assignment_route_id')->nullable()->constrained('assignment_routes')->restrictOnDelete();
        });

        // Backfill: every legacy single-route assignment becomes one route row.
        $now = now();
        $legacy = DB::table('schedule_assignments')
            ->select(['id', 'route_id', 'expected_patrol_count'])
            ->orderBy('id')
            ->get();

        foreach ($legacy as $row) {
            if ($row->route_id === null) {
                continue;
            }

            DB::table('assignment_routes')->insert([
                'id' => (string) Str::uuid(),
                'assignment_id' => $row->id,
                'route_id' => $row->route_id,
                'expected_patrol_count' => $row->expected_patrol_count ?? 1,
                'sort_order' => 0,
                'created_at' => $now,
                'updated_at' => $now,
            ]);
        }

        DB::statement(<<<'SQL'
            UPDATE patrol_sessions ps
            SET assignment_route_id = ar.id
            FROM assignment_routes ar
            WHERE ps.assignment_id = ar.assignment_id
              AND ps.route_id = ar.route_id
              AND ps.assignment_route_id IS NULL
        SQL);

        DB::statement('ALTER TABLE schedule_assignments DROP CONSTRAINT IF EXISTS schedule_assignments_schedule_id_guard_user_id_unique');
        DB::statement(<<<'SQL'
            CREATE UNIQUE INDEX schedule_assignments_active_guard_unique
            ON schedule_assignments (schedule_id, guard_user_id)
            WHERE status <> 'cancelled'
        SQL);

        DB::statement('ALTER TABLE patrol_sessions DROP CONSTRAINT IF EXISTS patrol_sessions_duty_session_id_run_number_unique');
        DB::statement(<<<'SQL'
            ALTER TABLE patrol_sessions
            ADD CONSTRAINT patrol_sessions_duty_route_run_unique
            UNIQUE (duty_session_id, route_id, run_number)
        SQL);

        DB::statement('ALTER TABLE schedule_assignments DROP CONSTRAINT IF EXISTS schedule_assignments_expected_count_check');
        Schema::table('schedule_assignments', function (Blueprint $table) {
            $table->dropColumn(['route_id', 'expected_patrol_count']);
        });
    }

    public function down(): void
    {
        Schema::table('schedule_assignments', function (Blueprint $table) {
            $table->foreignUuid('route_id')->nullable()->constrained('patrol_routes')->restrictOnDelete();
            $table->unsignedInteger('expected_patrol_count')->default(1);
        });

        DB::statement(<<<'SQL'
            UPDATE schedule_assignments sa
            SET route_id = ar.route_id,
                expected_patrol_count = ar.expected_patrol_count
            FROM (
                SELECT DISTINCT ON (assignment_id) assignment_id, route_id, expected_patrol_count
                FROM assignment_routes
                ORDER BY assignment_id, sort_order
            ) ar
            WHERE sa.id = ar.assignment_id
        SQL);

        DB::statement("ALTER TABLE schedule_assignments ALTER COLUMN route_id SET NOT NULL");
        DB::statement('ALTER TABLE schedule_assignments ADD CONSTRAINT schedule_assignments_expected_count_check CHECK (expected_patrol_count >= 1)');
        DB::statement('DROP INDEX IF EXISTS schedule_assignments_active_guard_unique');
        DB::statement('ALTER TABLE schedule_assignments ADD CONSTRAINT schedule_assignments_schedule_id_guard_user_id_unique UNIQUE (schedule_id, guard_user_id)');

        DB::statement('ALTER TABLE patrol_sessions DROP CONSTRAINT IF EXISTS patrol_sessions_duty_route_run_unique');
        DB::statement('ALTER TABLE patrol_sessions ADD CONSTRAINT patrol_sessions_duty_session_id_run_number_unique UNIQUE (duty_session_id, run_number)');

        Schema::table('patrol_sessions', function (Blueprint $table) {
            $table->dropConstrainedForeignId('assignment_route_id');
        });

        Schema::dropIfExists('assignment_routes');
        Schema::dropIfExists('shift_routes');
    }
};
