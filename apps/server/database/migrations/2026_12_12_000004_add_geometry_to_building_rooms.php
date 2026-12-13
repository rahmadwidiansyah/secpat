<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('building_rooms', function (Blueprint $table) {
            $table->jsonb('boundary')->nullable();
            $table->decimal('center_x', 10, 2)->nullable();
            $table->decimal('center_y', 10, 2)->nullable();
        });

        DB::statement(
            "ALTER TABLE building_rooms ADD CONSTRAINT building_rooms_boundary_check CHECK (boundary IS NULL OR jsonb_typeof(boundary) = 'array')",
        );
    }

    public function down(): void
    {
        Schema::table('building_rooms', function (Blueprint $table) {
            $table->dropColumn(['boundary', 'center_x', 'center_y']);
        });
    }
};
