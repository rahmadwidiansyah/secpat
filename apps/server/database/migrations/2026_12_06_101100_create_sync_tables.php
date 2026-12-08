<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('sync_receipts', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('device_id')->constrained('devices')->restrictOnDelete();
            $table->uuid('client_event_uuid');
            $table->unsignedBigInteger('local_sequence')->nullable();
            $table->string('entity_type', 60)->nullable();
            $table->string('result_code', 20);
            $table->char('payload_sha256', 64);
            $table->timestampTz('received_at');
            $table->timestampsTz();

            $table->unique(['device_id', 'client_event_uuid']);
            $table->unique(['device_id', 'local_sequence']);
        });

        DB::statement("ALTER TABLE sync_receipts ADD CONSTRAINT sync_receipts_result_check CHECK (result_code IN ('accepted', 'duplicate', 'rejected'))");

        Schema::create('sync_changes', function (Blueprint $table) {
            $table->bigIncrements('cursor');
            $table->string('entity_type', 60);
            $table->uuid('entity_id');
            $table->string('change_type', 20)->default('upsert');
            $table->jsonb('payload')->nullable();
            $table->timestampTz('created_at');

            $table->index('created_at');
        });

        DB::statement("ALTER TABLE sync_changes ADD CONSTRAINT sync_changes_change_type_check CHECK (change_type IN ('upsert', 'delete'))");

        Schema::create('device_sync_cursors', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('device_id')->unique()->constrained('devices')->cascadeOnDelete();
            $table->unsignedBigInteger('last_pull_cursor')->default(0);
            $table->timestampTz('last_successful_sync_at')->nullable();
            $table->timestampsTz();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('device_sync_cursors');
        Schema::dropIfExists('sync_changes');
        Schema::dropIfExists('sync_receipts');
    }
};
