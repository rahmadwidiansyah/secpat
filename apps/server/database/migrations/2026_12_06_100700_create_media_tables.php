<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('media_assets', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('uploaded_by_user_id')->constrained('users')->restrictOnDelete();
            $table->foreignUuid('device_id')->nullable()->constrained('devices')->restrictOnDelete();
            $table->string('storage_disk', 40);
            $table->text('storage_key');
            $table->string('original_filename', 255);
            $table->string('mime_type', 100);
            $table->unsignedBigInteger('size_bytes');
            $table->char('sha256', 64);
            $table->string('source', 30)->default('camera');
            $table->unsignedInteger('width')->nullable();
            $table->unsignedInteger('height')->nullable();
            $table->decimal('latitude', 10, 7)->nullable();
            $table->decimal('longitude', 10, 7)->nullable();
            $table->decimal('gps_accuracy_m', 8, 2)->nullable();
            $table->timestampTz('captured_at_device')->nullable();
            $table->timestampTz('received_at_server')->nullable();
            $table->string('storage_status', 20)->default('pending');
            $table->timestampsTz();

            $table->index('sha256');
        });

        DB::statement("ALTER TABLE media_assets ADD CONSTRAINT media_assets_storage_status_check CHECK (storage_status IN ('pending', 'stored', 'quarantined', 'deleted'))");
        DB::statement('ALTER TABLE media_assets ADD CONSTRAINT media_assets_size_check CHECK (size_bytes > 0)');

        Schema::create('patrol_event_media', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('patrol_event_id')->constrained('patrol_events')->cascadeOnDelete();
            $table->foreignUuid('media_asset_id')->constrained('media_assets')->restrictOnDelete();
            $table->string('media_role', 30)->default('checkpoint_photo');
            $table->text('caption')->nullable();
            $table->timestampsTz();

            $table->unique(['patrol_event_id', 'media_asset_id']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('patrol_event_media');
        Schema::dropIfExists('media_assets');
    }
};
