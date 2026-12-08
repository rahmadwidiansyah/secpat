<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('duty_sessions', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('assignment_id')->unique()->constrained('schedule_assignments')->restrictOnDelete();
            $table->foreignUuid('guard_user_id')->constrained('users')->restrictOnDelete();
            $table->foreignUuid('device_id')->constrained('devices')->restrictOnDelete();
            $table->timestampTz('check_in_device_at')->nullable();
            $table->timestampTz('check_in_server_at')->nullable();
            $table->timestampTz('check_out_device_at')->nullable();
            $table->timestampTz('check_out_server_at')->nullable();
            $table->string('status', 20)->default('active');
            $table->jsonb('start_location')->nullable();
            $table->timestampsTz();

            $table->index(['guard_user_id', 'status']);
        });

        DB::statement("ALTER TABLE duty_sessions ADD CONSTRAINT duty_sessions_status_check CHECK (status IN ('active', 'completed', 'exception'))");
        DB::statement('CREATE UNIQUE INDEX duty_sessions_one_active_per_guard ON duty_sessions (guard_user_id) WHERE status = \'active\'');

        Schema::create('patrol_sessions', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('duty_session_id')->constrained('duty_sessions')->restrictOnDelete();
            $table->foreignUuid('guard_user_id')->constrained('users')->restrictOnDelete();
            $table->foreignUuid('assignment_id')->nullable()->constrained('schedule_assignments')->restrictOnDelete();
            $table->foreignUuid('route_id')->constrained('patrol_routes')->restrictOnDelete();
            $table->unsignedInteger('route_version_snapshot');
            $table->unsignedInteger('run_number')->default(1);
            $table->string('sequence_mode_snapshot', 20);
            $table->jsonb('route_snapshot')->nullable();
            $table->timestampTz('started_at_device')->nullable();
            $table->timestampTz('started_at_server')->nullable();
            $table->timestampTz('completed_at_device')->nullable();
            $table->timestampTz('completed_at_server')->nullable();
            $table->string('status', 24)->default('in_progress');
            $table->jsonb('completion_summary')->nullable();
            $table->timestampsTz();

            $table->unique(['duty_session_id', 'run_number']);
            $table->index(['guard_user_id', 'started_at_server']);
        });

        DB::statement("ALTER TABLE patrol_sessions ADD CONSTRAINT patrol_sessions_status_check CHECK (status IN ('in_progress', 'completed', 'incomplete', 'cancelled'))");
        DB::statement("ALTER TABLE patrol_sessions ADD CONSTRAINT patrol_sessions_sequence_mode_check CHECK (sequence_mode_snapshot IN ('fixed', 'flexible'))");
        DB::statement('CREATE UNIQUE INDEX patrol_sessions_one_in_progress ON patrol_sessions (duty_session_id) WHERE status = \'in_progress\'');

        Schema::create('patrol_session_checkpoints', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('patrol_session_id')->constrained('patrol_sessions')->cascadeOnDelete();
            $table->foreignUuid('checkpoint_id')->constrained('checkpoints')->restrictOnDelete();
            $table->foreignUuid('source_route_checkpoint_id')->nullable()->constrained('patrol_route_checkpoints')->nullOnDelete();
            $table->string('checkpoint_code_snapshot', 40);
            $table->string('checkpoint_name_snapshot', 150);
            $table->string('zone_name_snapshot', 120)->nullable();
            $table->string('building_name_snapshot', 120)->nullable();
            $table->unsignedInteger('planned_order')->nullable();
            $table->boolean('is_required')->default(true);
            $table->boolean('photo_required')->default(true);
            $table->unsignedInteger('minimum_dwell_seconds')->default(0);
            $table->string('status', 20)->default('pending');
            $table->timestampTz('visited_at_device')->nullable();
            $table->unsignedInteger('visit_count')->default(0);
            $table->timestampsTz();

            $table->unique(['patrol_session_id', 'checkpoint_id']);
        });

        DB::statement("ALTER TABLE patrol_session_checkpoints ADD CONSTRAINT patrol_session_checkpoints_status_check CHECK (status IN ('pending', 'visited', 'skipped', 'exception'))");
    }

    public function down(): void
    {
        Schema::dropIfExists('patrol_session_checkpoints');
        Schema::dropIfExists('patrol_sessions');
        Schema::dropIfExists('duty_sessions');
    }
};
