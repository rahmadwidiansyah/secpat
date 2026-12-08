<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('checkpoint_checklist_items', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('checkpoint_id')->constrained('checkpoints')->cascadeOnDelete();
            $table->string('item_key', 60);
            $table->string('label', 180);
            $table->text('description')->nullable();
            $table->boolean('is_required')->default(true);
            $table->unsignedInteger('sort_order')->default(0);
            $table->boolean('is_active')->default(true);
            $table->timestampsTz();

            $table->unique(['checkpoint_id', 'item_key']);
        });

        Schema::create('patrol_checklist_results', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('session_checkpoint_id')->constrained('patrol_session_checkpoints')->cascadeOnDelete();
            $table->foreignUuid('checklist_item_id')->nullable()->constrained('checkpoint_checklist_items')->nullOnDelete();
            $table->string('item_key_snapshot', 60);
            $table->string('label_snapshot', 180);
            $table->string('result', 20);
            $table->text('note')->nullable();
            $table->timestampTz('checked_at_device')->nullable();
            $table->timestampsTz();

            $table->unique(['session_checkpoint_id', 'checklist_item_id']);
        });

        DB::statement("ALTER TABLE patrol_checklist_results ADD CONSTRAINT patrol_checklist_results_result_check CHECK (result IN ('pass', 'fail', 'not_applicable'))");
    }

    public function down(): void
    {
        Schema::dropIfExists('patrol_checklist_results');
        Schema::dropIfExists('checkpoint_checklist_items');
    }
};
