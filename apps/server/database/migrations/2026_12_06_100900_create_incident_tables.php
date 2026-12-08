<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('incident_categories', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->string('code', 50)->unique();
            $table->string('name', 120);
            $table->text('description')->nullable();
            $table->boolean('is_active')->default(true);
            $table->timestampsTz();
        });

        Schema::create('incident_priorities', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->string('code', 30)->unique();
            $table->string('name', 60);
            $table->unsignedInteger('severity_order')->default(0);
            $table->boolean('broadcast_to_on_duty')->default(false);
            $table->boolean('requires_acknowledgement')->default(false);
            $table->boolean('is_active')->default(true);
            $table->timestampsTz();
        });

        Schema::create('incidents', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->string('report_number', 60)->nullable()->unique();
            $table->foreignUuid('reporter_user_id')->constrained('users')->restrictOnDelete();
            $table->foreignUuid('duty_session_id')->nullable()->constrained('duty_sessions')->restrictOnDelete();
            $table->foreignUuid('patrol_session_id')->nullable()->constrained('patrol_sessions')->restrictOnDelete();
            $table->foreignUuid('category_id')->nullable()->constrained('incident_categories')->restrictOnDelete();
            $table->foreignUuid('priority_id')->nullable()->constrained('incident_priorities')->restrictOnDelete();
            $table->foreignUuid('building_id')->nullable()->constrained('buildings')->restrictOnDelete();
            $table->foreignUuid('zone_id')->nullable()->constrained('zones')->restrictOnDelete();
            $table->foreignUuid('checkpoint_id')->nullable()->constrained('checkpoints')->restrictOnDelete();
            $table->string('title', 180);
            $table->text('description');
            $table->string('status', 24)->default('submitted');
            $table->timestampTz('occurred_at_device')->nullable();
            $table->timestampTz('reported_at_device')->nullable();
            $table->timestampTz('received_at_server')->nullable();
            $table->decimal('latitude', 10, 7)->nullable();
            $table->decimal('longitude', 10, 7)->nullable();
            $table->decimal('gps_accuracy_m', 8, 2)->nullable();
            $table->timestampTz('resolved_at')->nullable();
            $table->timestampTz('closed_at')->nullable();
            $table->timestampsTz();

            $table->index(['status', 'priority_id', 'received_at_server']);
        });

        DB::statement("ALTER TABLE incidents ADD CONSTRAINT incidents_status_check CHECK (status IN ('submitted', 'verified', 'in_progress', 'resolved', 'closed', 'rejected'))");

        Schema::create('incident_attachments', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('incident_id')->constrained('incidents')->cascadeOnDelete();
            $table->foreignUuid('media_asset_id')->constrained('media_assets')->restrictOnDelete();
            $table->string('attachment_type', 30)->default('incident_photo');
            $table->text('caption')->nullable();
            $table->timestampsTz();

            $table->unique(['incident_id', 'media_asset_id']);
        });

        Schema::create('incident_recipients', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('incident_id')->constrained('incidents')->cascadeOnDelete();
            $table->foreignUuid('user_id')->constrained('users')->restrictOnDelete();
            $table->foreignUuid('duty_session_id')->nullable()->constrained('duty_sessions')->restrictOnDelete();
            $table->foreignUuid('device_id')->nullable()->constrained('devices')->restrictOnDelete();
            $table->string('notification_status', 20)->default('queued');
            $table->string('provider_message_id', 120)->nullable();
            $table->timestampTz('queued_at');
            $table->timestampTz('sent_at')->nullable();
            $table->timestampTz('acknowledged_at')->nullable();
            $table->text('acknowledgement_note')->nullable();
            $table->timestampsTz();

            $table->unique(['incident_id', 'user_id']);
            $table->index(['user_id', 'acknowledged_at']);
        });

        DB::statement("ALTER TABLE incident_recipients ADD CONSTRAINT incident_recipients_notification_status_check CHECK (notification_status IN ('queued', 'sent', 'failed'))");

        Schema::create('incident_assignments', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('incident_id')->constrained('incidents')->cascadeOnDelete();
            $table->foreignUuid('assigned_to_user_id')->constrained('users')->restrictOnDelete();
            $table->foreignUuid('assigned_by_user_id')->constrained('users')->restrictOnDelete();
            $table->string('status', 20)->default('assigned');
            $table->timestampTz('assigned_at');
            $table->timestampTz('completed_at')->nullable();
            $table->timestampsTz();
        });

        DB::statement("ALTER TABLE incident_assignments ADD CONSTRAINT incident_assignments_status_check CHECK (status IN ('assigned', 'accepted', 'in_progress', 'completed', 'cancelled'))");

        Schema::create('incident_actions', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('incident_id')->constrained('incidents')->restrictOnDelete();
            $table->foreignUuid('actor_user_id')->constrained('users')->restrictOnDelete();
            $table->string('action_type', 40);
            $table->text('note')->nullable();
            $table->jsonb('metadata')->nullable();
            $table->timestampTz('created_at');
        });

        Schema::create('incident_action_media', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('incident_action_id')->constrained('incident_actions')->cascadeOnDelete();
            $table->foreignUuid('media_asset_id')->constrained('media_assets')->restrictOnDelete();
            $table->string('media_role', 30)->default('resolution_photo');
            $table->timestampsTz();

            $table->unique(['incident_action_id', 'media_asset_id']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('incident_action_media');
        Schema::dropIfExists('incident_actions');
        Schema::dropIfExists('incident_assignments');
        Schema::dropIfExists('incident_recipients');
        Schema::dropIfExists('incident_attachments');
        Schema::dropIfExists('incidents');
        Schema::dropIfExists('incident_priorities');
        Schema::dropIfExists('incident_categories');
    }
};
