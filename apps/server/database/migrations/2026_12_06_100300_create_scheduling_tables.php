<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('shifts', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->string('code', 30)->unique();
            $table->string('name', 100);
            $table->time('starts_at');
            $table->time('ends_at');
            $table->boolean('crosses_midnight')->default(false);
            $table->boolean('is_active')->default(true);
            $table->timestampsTz();
        });

        Schema::create('patrol_schedules', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('shift_id')->constrained('shifts')->restrictOnDelete();
            $table->foreignUuid('created_by_user_id')->constrained('users')->restrictOnDelete();
            $table->date('duty_date');
            $table->timestampTz('starts_at');
            $table->timestampTz('ends_at');
            $table->unsignedInteger('early_start_minutes')->default(0);
            $table->unsignedInteger('late_grace_minutes')->default(0);
            $table->string('status', 20)->default('draft');
            $table->text('notes')->nullable();
            $table->timestampsTz();

            $table->index(['duty_date', 'status']);
        });

        DB::statement("ALTER TABLE patrol_schedules ADD CONSTRAINT patrol_schedules_status_check CHECK (status IN ('draft', 'published', 'cancelled', 'completed'))");
        DB::statement('ALTER TABLE patrol_schedules ADD CONSTRAINT patrol_schedules_window_check CHECK (ends_at > starts_at)');

        Schema::create('schedule_assignments', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('schedule_id')->constrained('patrol_schedules')->restrictOnDelete();
            $table->foreignUuid('guard_user_id')->constrained('users')->restrictOnDelete();
            $table->foreignUuid('route_id')->constrained('patrol_routes')->restrictOnDelete();
            $table->timestampTz('window_start_at');
            $table->timestampTz('window_end_at');
            $table->unsignedInteger('expected_patrol_count')->default(1);
            $table->string('status', 20)->default('assigned');
            $table->timestampsTz();

            $table->unique(['schedule_id', 'guard_user_id']);
            $table->index(['guard_user_id', 'window_start_at']);
        });

        DB::statement("ALTER TABLE schedule_assignments ADD CONSTRAINT schedule_assignments_status_check CHECK (status IN ('assigned', 'accepted', 'cancelled', 'completed'))");
        DB::statement('ALTER TABLE schedule_assignments ADD CONSTRAINT schedule_assignments_window_check CHECK (window_end_at > window_start_at)');
        DB::statement('ALTER TABLE schedule_assignments ADD CONSTRAINT schedule_assignments_expected_count_check CHECK (expected_patrol_count >= 1)');
        DB::statement(<<<'SQL'
            ALTER TABLE schedule_assignments
            ADD CONSTRAINT schedule_assignments_no_overlap
            EXCLUDE USING gist (
                guard_user_id WITH =,
                tstzrange(window_start_at, window_end_at, '[)') WITH &&
            ) WHERE (status <> 'cancelled')
        SQL);
    }

    public function down(): void
    {
        Schema::dropIfExists('schedule_assignments');
        Schema::dropIfExists('patrol_schedules');
        Schema::dropIfExists('shifts');
    }
};
