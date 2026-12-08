<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('document_sequences', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->string('sequence_key', 60)->unique();
            $table->string('period_key', 20);
            $table->unsignedBigInteger('last_number')->default(0);
            $table->timestampTz('updated_at');
        });

        Schema::create('incident_documents', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignUuid('incident_id')->constrained('incidents')->restrictOnDelete();
            $table->foreignUuid('generated_by_user_id')->constrained('users')->restrictOnDelete();
            $table->foreignUuid('media_asset_id')->nullable()->constrained('media_assets')->restrictOnDelete();
            $table->uuid('supersedes_document_id')->nullable();
            $table->string('document_number', 60)->unique();
            $table->unsignedInteger('version')->default(1);
            $table->jsonb('content_snapshot')->nullable();
            $table->char('sha256', 64)->nullable();
            $table->string('status', 20)->default('generated');
            $table->timestampTz('generated_at');
            $table->timestampsTz();

            $table->unique(['incident_id', 'version']);
        });

        Schema::table('incident_documents', function (Blueprint $table) {
            $table->foreign('supersedes_document_id')->references('id')->on('incident_documents')->restrictOnDelete();
        });

        DB::statement("ALTER TABLE incident_documents ADD CONSTRAINT incident_documents_status_check CHECK (status IN ('generated', 'published', 'superseded', 'voided'))");
    }

    public function down(): void
    {
        Schema::dropIfExists('incident_documents');
        Schema::dropIfExists('document_sequences');
    }
};
