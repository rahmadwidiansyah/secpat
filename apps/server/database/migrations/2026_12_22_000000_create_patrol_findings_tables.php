<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('patrol_findings', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->uuid('client_finding_uuid')->unique();
            $table->foreignUuid('patrol_session_id')->constrained('patrol_sessions')->restrictOnDelete();
            $table->foreignUuid('duty_session_id')->nullable()->constrained('duty_sessions')->restrictOnDelete();
            $table->foreignUuid('session_checkpoint_id')->nullable()->constrained('patrol_session_checkpoints')->restrictOnDelete();
            $table->foreignUuid('checkpoint_id')->nullable()->constrained('checkpoints')->restrictOnDelete();
            $table->foreignUuid('patrol_checklist_result_id')->nullable()->constrained('patrol_checklist_results')->nullOnDelete();
            $table->foreignUuid('guard_user_id')->constrained('users')->restrictOnDelete();
            $table->foreignUuid('device_id')->nullable()->constrained('devices')->restrictOnDelete();
            $table->foreignUuid('incident_id')->nullable()->unique()->constrained('incidents')->nullOnDelete();
            $table->string('source', 20)->default('manual');
            $table->string('checklist_item_key', 60)->nullable();
            $table->text('note');
            $table->string('urgency', 20);
            $table->string('handling_status', 20)->default('open');
            $table->text('resolution_note')->nullable();
            $table->timestampTz('resolved_at')->nullable();
            $table->timestampTz('occurred_at_device')->nullable();
            $table->decimal('latitude', 10, 7)->nullable();
            $table->decimal('longitude', 10, 7)->nullable();
            $table->decimal('gps_accuracy_m', 8, 2)->nullable();
            $table->timestampsTz();

            $table->index(['patrol_session_id', 'created_at']);
            $table->index(['guard_user_id', 'created_at']);
            $table->index('patrol_checklist_result_id');
        });

        DB::statement("ALTER TABLE patrol_findings ADD CONSTRAINT patrol_findings_source_check CHECK (source IN ('manual', 'checklist'))");
        DB::statement("ALTER TABLE patrol_findings ADD CONSTRAINT patrol_findings_urgency_check CHECK (urgency IN ('low', 'medium', 'high', 'urgent'))");
        DB::statement("ALTER TABLE patrol_findings ADD CONSTRAINT patrol_findings_handling_status_check CHECK (handling_status IN ('open', 'resolved'))");
        DB::statement(
            'ALTER TABLE patrol_findings ADD CONSTRAINT patrol_findings_resolution_check CHECK ((handling_status = \'resolved\' AND resolution_note IS NOT NULL AND resolved_at IS NOT NULL) OR (handling_status = \'open\' AND resolution_note IS NULL AND resolved_at IS NULL))',
        );

        Schema::create('patrol_finding_media', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('patrol_finding_id')->constrained('patrol_findings')->cascadeOnDelete();
            $table->foreignUuid('media_asset_id')->constrained('media_assets')->restrictOnDelete();
            $table->string('media_role', 30)->default('finding_photo');
            $table->text('caption')->nullable();
            $table->timestampsTz();

            $table->unique(['patrol_finding_id', 'media_asset_id']);
            $table->index('media_asset_id');
        });

        DB::statement("ALTER TABLE patrol_finding_media ADD CONSTRAINT patrol_finding_media_role_check CHECK (media_role IN ('finding_photo', 'finding_resolution_photo'))");
    }

    public function down(): void
    {
        Schema::dropIfExists('patrol_finding_media');
        Schema::dropIfExists('patrol_findings');
    }
};
