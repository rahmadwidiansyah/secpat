<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('guards', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('user_id')->unique()->constrained('users')->restrictOnDelete();
            $table->string('employee_number', 50)->unique();
            $table->date('hired_at')->nullable();
            $table->text('notes')->nullable();
            $table->timestampsTz();
        });

        Schema::create('devices', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('user_id')->constrained('users')->restrictOnDelete();
            $table->uuid('device_uuid')->unique();
            $table->string('device_name', 120);
            $table->string('platform', 20)->default('android');
            $table->string('manufacturer', 80)->nullable();
            $table->string('model', 80)->nullable();
            $table->string('app_version', 40)->nullable();
            $table->text('public_key')->nullable();
            $table->string('key_fingerprint', 100)->nullable();
            $table->string('status', 20)->default('pending');
            $table->text('fcm_token')->nullable();
            $table->timestampTz('last_seen_at')->nullable();
            $table->timestampTz('registered_at');
            $table->timestampTz('revoked_at')->nullable();
            $table->text('revocation_reason')->nullable();
            $table->timestampsTz();

            $table->index(['user_id', 'revoked_at']);
        });

        DB::statement("ALTER TABLE devices ADD CONSTRAINT devices_status_check CHECK (status IN ('pending', 'active', 'revoked'))");
        DB::statement('CREATE UNIQUE INDEX devices_one_active_per_user ON devices (user_id) WHERE status = \'active\'');

        Schema::create('device_sessions', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('device_id')->constrained('devices')->restrictOnDelete();
            $table->foreignUuid('user_id')->constrained('users')->restrictOnDelete();
            $table->uuid('lease_id')->unique();
            $table->timestampTz('issued_at');
            $table->timestampTz('expires_at');
            $table->timestampTz('revoked_at')->nullable();
            $table->jsonb('scope')->nullable();
            $table->timestampsTz();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('device_sessions');
        Schema::dropIfExists('devices');
        Schema::dropIfExists('guards');
    }
};
