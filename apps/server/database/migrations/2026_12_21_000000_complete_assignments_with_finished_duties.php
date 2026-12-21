<?php

use Carbon\CarbonImmutable;
use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

return new class extends Migration
{
    /**
     * One assignment is one duty: assignments whose duty session already
     * finished are completed so the guard's device stops offering a task that
     * the start endpoint refuses with ASSIGNMENT_ALREADY_COMPLETED.
     */
    public function up(): void
    {
        $assignmentIds = DB::table('schedule_assignments as a')
            ->join('duty_sessions as d', 'd.assignment_id', '=', 'a.id')
            ->whereIn('a.status', ['assigned', 'accepted'])
            ->where('d.status', 'completed')
            ->distinct()
            ->pluck('a.id');

        if ($assignmentIds->isEmpty()) {
            return;
        }

        DB::table('schedule_assignments')
            ->whereIn('id', $assignmentIds)
            ->update(['status' => 'completed', 'updated_at' => now()]);

        // Devices project assignments from the change feed; without these rows
        // they would keep the stale assigned status until the next bootstrap.
        $now = now();
        foreach (DB::table('schedule_assignments')->whereIn('id', $assignmentIds)->get() as $assignment) {
            DB::table('sync_changes')->insert([
                'entity_type' => 'assignment',
                'entity_id' => $assignment->id,
                'change_type' => 'upsert',
                'payload' => json_encode([
                    'id' => $assignment->id,
                    'schedule_id' => $assignment->schedule_id,
                    'guard_user_id' => $assignment->guard_user_id,
                    'window_start_at' => CarbonImmutable::parse($assignment->window_start_at)->toIso8601ZuluString(),
                    'window_end_at' => CarbonImmutable::parse($assignment->window_end_at)->toIso8601ZuluString(),
                    'status' => 'completed',
                ], JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE),
                'created_at' => $now,
            ]);
        }
    }

    public function down(): void
    {
        // Forward-only data repair: the finished duty history proves these
        // assignments are complete, so there is nothing safe to revert.
    }
};
