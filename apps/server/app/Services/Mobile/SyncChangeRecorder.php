<?php

namespace App\Services\Mobile;

use Illuminate\Support\Facades\DB;

class SyncChangeRecorder
{
    /**
     * Append a change to the monotonic pull feed.
     *
     * @param  array<string, mixed>  $payload
     */
    public function record(
        string $entityType,
        string $entityId,
        array $payload,
        string $changeType = 'upsert',
    ): int {
        return (int) DB::table('sync_changes')->insertGetId([
            'entity_type' => $entityType,
            'entity_id' => $entityId,
            'change_type' => $changeType,
            'payload' => json_encode($payload, JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE),
            'created_at' => now(),
        ], 'cursor');
    }
}
