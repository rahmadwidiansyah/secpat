<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('face_verifications', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('guard_user_id')->constrained('users')->restrictOnDelete();
            $table->foreignUuid('device_id')->constrained('devices')->restrictOnDelete();
            $table->foreignUuid('duty_session_id')->nullable()->constrained('duty_sessions')->restrictOnDelete();
            $table->foreignUuid('patrol_session_id')->nullable()->constrained('patrol_sessions')->restrictOnDelete();
            $table->foreignUuid('patrol_event_id')->nullable()->constrained('patrol_events')->restrictOnDelete();
            $table->string('purpose', 30);
            $table->string('result', 20);
            $table->string('liveness_result', 20)->nullable();
            $table->string('model_version', 80)->nullable();
            $table->string('threshold_profile', 40)->nullable();
            $table->decimal('similarity_score', 5, 4)->nullable();
            $table->timestampTz('performed_at_device')->nullable();
            $table->timestampTz('received_at_server')->nullable();
            $table->string('review_status', 20)->default('not_required');
            $table->text('review_note')->nullable();
            $table->timestampsTz();
        });

        DB::statement("ALTER TABLE face_verifications ADD CONSTRAINT face_verifications_result_check CHECK (result IN ('passed', 'failed', 'manual_review', 'unavailable'))");
        DB::statement("ALTER TABLE face_verifications ADD CONSTRAINT face_verifications_liveness_check CHECK (liveness_result IS NULL OR liveness_result IN ('passed', 'failed', 'inconclusive', 'not_checked'))");
        DB::statement("ALTER TABLE face_verifications ADD CONSTRAINT face_verifications_review_status_check CHECK (review_status IN ('not_required', 'pending', 'reviewed'))");
    }

    public function down(): void
    {
        Schema::dropIfExists('face_verifications');
    }
};
