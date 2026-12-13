<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

return new class extends Migration
{
    public function up(): void
    {
        DB::statement('DROP INDEX IF EXISTS devices_one_active_per_user');
    }

    public function down(): void
    {
        $hasDuplicates = DB::table('devices')
            ->select('user_id')
            ->where('status', 'active')
            ->groupBy('user_id')
            ->havingRaw('count(*) > 1')
            ->exists();

        if (! $hasDuplicates) {
            DB::statement(
                "CREATE UNIQUE INDEX devices_one_active_per_user ON devices (user_id) WHERE status = 'active'",
            );
        }
    }
};
