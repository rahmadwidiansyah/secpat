<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('building_rooms', function (Blueprint $table) {
            $table->foreignUuid('parent_room_id')
                ->nullable()
                ->constrained('building_rooms')
                ->nullOnDelete();
        });
    }

    public function down(): void
    {
        Schema::table('building_rooms', function (Blueprint $table) {
            $table->dropConstrainedForeignId('parent_room_id');
        });
    }
};
