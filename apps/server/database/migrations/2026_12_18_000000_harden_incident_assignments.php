<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

return new class extends Migration
{
    public function up(): void
    {
        DB::statement(<<<'SQL'
            CREATE UNIQUE INDEX incident_assignments_active_user_unique
            ON incident_assignments (incident_id, assigned_to_user_id)
            WHERE status <> 'cancelled'
        SQL);
    }

    public function down(): void
    {
        DB::statement('DROP INDEX IF EXISTS incident_assignments_active_user_unique');
    }
};
