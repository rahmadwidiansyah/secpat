<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('checkpoints', function (Blueprint $table) {
            $table->foreignUuid('room_id')->nullable()->constrained('building_rooms')->restrictOnDelete();
        });

        Schema::table('incidents', function (Blueprint $table) {
            $table->foreignUuid('room_id')->nullable()->constrained('building_rooms')->restrictOnDelete();
        });

        Schema::table('patrol_session_checkpoints', function (Blueprint $table) {
            $table->string('floor_name_snapshot', 120)->nullable();
            $table->string('room_name_snapshot', 150)->nullable();
        });
    }

    public function down(): void
    {
        Schema::table('patrol_session_checkpoints', function (Blueprint $table) {
            $table->dropColumn(['floor_name_snapshot', 'room_name_snapshot']);
        });

        Schema::table('incidents', function (Blueprint $table) {
            $table->dropConstrainedForeignId('room_id');
        });

        Schema::table('checkpoints', function (Blueprint $table) {
            $table->dropConstrainedForeignId('room_id');
        });
    }
};
