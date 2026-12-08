<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('buildings', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->string('code', 30)->unique();
            $table->string('name', 120);
            $table->text('description')->nullable();
            $table->boolean('is_active')->default(true);
            $table->timestampsTz();
        });

        Schema::create('zones', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('building_id')->constrained('buildings')->restrictOnDelete();
            $table->string('code', 30);
            $table->string('name', 120);
            $table->string('floor_label', 40)->nullable();
            $table->text('description')->nullable();
            $table->boolean('is_active')->default(true);
            $table->timestampsTz();

            $table->unique(['building_id', 'code']);
        });

        Schema::create('checkpoints', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('zone_id')->constrained('zones')->restrictOnDelete();
            $table->string('code', 40)->unique();
            $table->string('name', 150);
            $table->text('location_description')->nullable();
            $table->decimal('latitude', 10, 7)->nullable();
            $table->decimal('longitude', 10, 7)->nullable();
            $table->decimal('gps_radius_m', 8, 2)->nullable();
            $table->boolean('gps_required')->default(false);
            $table->boolean('requires_photo')->default(true);
            $table->boolean('selfie_eligible')->default(true);
            $table->jsonb('checklist_schema')->nullable();
            $table->unsignedInteger('qr_version')->default(1);
            $table->boolean('is_active')->default(true);
            $table->timestampsTz();

            $table->index(['zone_id', 'is_active']);
        });

        DB::statement('ALTER TABLE checkpoints ADD CONSTRAINT checkpoints_latitude_check CHECK (latitude IS NULL OR (latitude BETWEEN -90 AND 90))');
        DB::statement('ALTER TABLE checkpoints ADD CONSTRAINT checkpoints_longitude_check CHECK (longitude IS NULL OR (longitude BETWEEN -180 AND 180))');
        DB::statement('ALTER TABLE checkpoints ADD CONSTRAINT checkpoints_coordinate_pair_check CHECK ((latitude IS NULL AND longitude IS NULL) OR (latitude IS NOT NULL AND longitude IS NOT NULL))');

        Schema::create('qr_signing_keys', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->string('key_id', 40)->unique();
            $table->string('algorithm', 30)->default('Ed25519');
            $table->text('public_key');
            $table->timestampTz('valid_from');
            $table->timestampTz('valid_until')->nullable();
            $table->timestampTz('revoked_at')->nullable();
            $table->timestampsTz();
        });

        Schema::create('checkpoint_qr_codes', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('checkpoint_id')->constrained('checkpoints')->restrictOnDelete();
            $table->foreignUuid('issued_by_user_id')->constrained('users')->restrictOnDelete();
            $table->uuid('public_id')->unique();
            $table->string('key_id', 40);
            $table->unsignedInteger('version');
            $table->string('status', 20)->default('active');
            $table->timestampTz('activated_at');
            $table->timestampTz('expires_at')->nullable();
            $table->timestampTz('grace_until')->nullable();
            $table->timestampTz('revoked_at')->nullable();
            $table->jsonb('payload')->nullable();
            $table->timestampsTz();

            $table->unique(['checkpoint_id', 'version']);
            $table->foreign('key_id')->references('key_id')->on('qr_signing_keys')->restrictOnDelete();
        });

        DB::statement("ALTER TABLE checkpoint_qr_codes ADD CONSTRAINT checkpoint_qr_codes_status_check CHECK (status IN ('active', 'superseded', 'revoked'))");
    }

    public function down(): void
    {
        Schema::dropIfExists('checkpoint_qr_codes');
        Schema::dropIfExists('qr_signing_keys');
        Schema::dropIfExists('checkpoints');
        Schema::dropIfExists('zones');
        Schema::dropIfExists('buildings');
    }
};
