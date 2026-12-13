<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('building_floors', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('building_id')->constrained('buildings')->restrictOnDelete();
            $table->string('floor_code', 30);
            $table->integer('floor_number');
            $table->string('name', 120);
            $table->decimal('elevation_m', 8, 2)->nullable();
            $table->decimal('floor_height_m', 8, 2)->nullable();
            $table->text('description')->nullable();
            $table->string('verification_status', 20)->default('draft');
            $table->boolean('is_active')->default(true);
            $table->timestampsTz();

            $table->unique(['building_id', 'floor_code']);
            $table->unique(['building_id', 'floor_number']);
            $table->index(['building_id', 'is_active']);
        });

        DB::statement(
            "ALTER TABLE building_floors ADD CONSTRAINT building_floors_verification_status_check CHECK (verification_status IN ('draft', 'needs_verification', 'verified'))",
        );

        Schema::create('building_rooms', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('floor_id')->constrained('building_floors')->restrictOnDelete();
            $table->string('room_code', 40);
            $table->string('name', 150);
            $table->jsonb('aliases')->default('[]');
            $table->string('room_type', 40)->nullable();
            $table->text('function_description')->nullable();
            $table->decimal('length_m', 8, 2)->nullable();
            $table->decimal('width_m', 8, 2)->nullable();
            $table->decimal('height_m', 8, 2)->nullable();
            $table->decimal('area_m2', 10, 2)->nullable();
            $table->boolean('is_restricted')->default(false);
            $table->string('verification_status', 20)->default('draft');
            $table->boolean('is_active')->default(true);
            $table->timestampsTz();

            $table->unique(['floor_id', 'room_code']);
            $table->index(['floor_id', 'is_active']);
        });

        DB::statement(
            "ALTER TABLE building_rooms ADD CONSTRAINT building_rooms_verification_status_check CHECK (verification_status IN ('draft', 'needs_verification', 'verified'))",
        );
        DB::statement(
            'ALTER TABLE building_rooms ADD CONSTRAINT building_rooms_dimensions_check CHECK (length_m IS NULL OR length_m > 0)',
        );
        DB::statement(
            'ALTER TABLE building_rooms ADD CONSTRAINT building_rooms_area_check CHECK (area_m2 IS NULL OR area_m2 > 0)',
        );
    }

    public function down(): void
    {
        Schema::dropIfExists('building_rooms');
        Schema::dropIfExists('building_floors');
    }
};
