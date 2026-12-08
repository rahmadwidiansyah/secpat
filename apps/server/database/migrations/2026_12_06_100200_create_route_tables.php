<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('patrol_routes', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->string('code', 40)->unique();
            $table->string('name', 150);
            $table->text('description')->nullable();
            $table->string('sequence_mode', 20)->default('fixed');
            $table->unsignedInteger('version')->default(1);
            $table->unsignedInteger('estimated_duration_minutes')->nullable();
            $table->unsignedInteger('selfie_min')->default(0);
            $table->unsignedInteger('selfie_max')->default(1);
            $table->boolean('is_active')->default(true);
            $table->foreignUuid('created_by_user_id')->constrained('users')->restrictOnDelete();
            $table->timestampsTz();
        });

        DB::statement("ALTER TABLE patrol_routes ADD CONSTRAINT patrol_routes_sequence_mode_check CHECK (sequence_mode IN ('fixed', 'flexible'))");
        DB::statement('ALTER TABLE patrol_routes ADD CONSTRAINT patrol_routes_selfie_range_check CHECK (selfie_min <= selfie_max)');

        Schema::create('patrol_route_checkpoints', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('route_id')->constrained('patrol_routes')->restrictOnDelete();
            $table->foreignUuid('checkpoint_id')->constrained('checkpoints')->restrictOnDelete();
            $table->unsignedInteger('sequence_order');
            $table->boolean('is_required')->default(true);
            $table->boolean('photo_required')->nullable();
            $table->unsignedInteger('minimum_dwell_seconds')->default(0);
            $table->text('notes')->nullable();
            $table->timestampsTz();

            $table->unique(['route_id', 'checkpoint_id']);
            $table->unique(['route_id', 'sequence_order']);
        });

        DB::statement('ALTER TABLE patrol_route_checkpoints ADD CONSTRAINT patrol_route_checkpoints_sequence_check CHECK (sequence_order > 0)');
    }

    public function down(): void
    {
        Schema::dropIfExists('patrol_route_checkpoints');
        Schema::dropIfExists('patrol_routes');
    }
};
