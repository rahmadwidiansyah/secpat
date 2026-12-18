<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

return new class extends Migration
{
    public function up(): void
    {
        $duplicates = DB::table('incident_assignments')
            ->select('incident_id', 'assigned_to_user_id', DB::raw('COUNT(*) AS total'))
            ->where('status', '!=', 'cancelled')
            ->groupBy('incident_id', 'assigned_to_user_id')
            ->havingRaw('COUNT(*) > 1')
            ->get();

        if ($duplicates->isNotEmpty()) {
            throw new RuntimeException(
                'Duplikat assignment aktif ditemukan. Perbaiki data sebelum migrasi: '
                .$duplicates->toJson(),
            );
        }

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
