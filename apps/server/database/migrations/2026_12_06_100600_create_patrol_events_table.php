<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('patrol_events', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('patrol_session_id')->nullable()->constrained('patrol_sessions')->restrictOnDelete();
            $table->foreignUuid('duty_session_id')->nullable()->constrained('duty_sessions')->restrictOnDelete();
            $table->foreignUuid('session_checkpoint_id')->nullable()->constrained('patrol_session_checkpoints')->restrictOnDelete();
            $table->foreignUuid('checkpoint_id')->nullable()->constrained('checkpoints')->restrictOnDelete();
            $table->foreignUuid('actor_user_id')->constrained('users')->restrictOnDelete();
            $table->foreignUuid('device_id')->nullable()->constrained('devices')->restrictOnDelete();
            $table->unsignedBigInteger('local_sequence')->nullable();
            $table->string('event_type', 60);
            $table->string('validation_status', 30)->default('pending_server_validation');
            $table->string('validation_reason', 180)->nullable();
            $table->unsignedInteger('schema_version')->default(1);
            $table->timestampTz('occurred_at_device')->nullable();
            $table->timestampTz('received_at_server');
            $table->decimal('latitude', 10, 7)->nullable();
            $table->decimal('longitude', 10, 7)->nullable();
            $table->decimal('gps_accuracy_m', 8, 2)->nullable();
            $table->jsonb('payload')->nullable();
            $table->char('payload_hash', 64)->nullable();
            $table->timestampsTz();

            $table->index(['patrol_session_id', 'occurred_at_device']);
            $table->index(['actor_user_id', 'received_at_server']);
            $table->index(['event_type', 'received_at_server']);
        });

        DB::statement("ALTER TABLE patrol_events ADD CONSTRAINT patrol_events_validation_status_check CHECK (validation_status IN ('valid', 'warning', 'rejected', 'pending_server_validation'))");
        DB::statement('CREATE UNIQUE INDEX patrol_events_device_sequence_unique ON patrol_events (device_id, local_sequence) WHERE device_id IS NOT NULL AND local_sequence IS NOT NULL');
    }

    public function down(): void
    {
        Schema::dropIfExists('patrol_events');
    }
};
