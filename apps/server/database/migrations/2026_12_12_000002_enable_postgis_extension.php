<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

return new class extends Migration
{
    public function up(): void
    {
        DB::statement('CREATE EXTENSION IF NOT EXISTS postgis');
    }

    public function down(): void
    {
        // Never drop PostGIS: geometry columns and spatial indexes may depend
        // on it. Removing it is an explicit infrastructure decision, not a
        // schema rollback.
    }
};
