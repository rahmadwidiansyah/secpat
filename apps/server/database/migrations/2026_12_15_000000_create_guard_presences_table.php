<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        // Presence is its own state: on duty (online) is not a duty session
        // check-in and not a patrol round.
        Schema::create('guard_presences', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('user_id')->unique()->constrained('users')->cascadeOnDelete();
            $table->foreignUuid('device_id')->nullable()->constrained('devices')->nullOnDelete();
            $table->string('status', 20)->default('offline');
            $table->decimal('latitude', 10, 7)->nullable();
            $table->decimal('longitude', 10, 7)->nullable();
            $table->timestampTz('last_seen_at')->nullable();
            $table->timestampsTz();
        });

        DB::statement("ALTER TABLE guard_presences ADD CONSTRAINT guard_presences_status_check CHECK (status IN ('online', 'offline'))");
    }

    public function down(): void
    {
        Schema::dropIfExists('guard_presences');
    }
};
