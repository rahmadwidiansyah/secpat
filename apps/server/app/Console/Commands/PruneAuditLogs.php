<?php

namespace App\Console\Commands;

use App\Models\AuditLog;
use Illuminate\Console\Command;

class PruneAuditLogs extends Command
{
    protected $signature = 'audit:prune {--days= : Override retention days} {--dry-run : Count only}';

    protected $description = 'Hapus audit log yang melewati masa retensi';

    public function handle(): int
    {
        $days = (int) ($this->option('days') ?? config('audit.retention_days'));
        $cutoff = now()->subDays($days);
        $query = AuditLog::query()->where('created_at', '<', $cutoff);

        if ($this->option('dry-run')) {
            $this->info($query->count()." baris audit log lebih tua dari {$days} hari akan dihapus.");

            return self::SUCCESS;
        }

        $deleted = 0;
        do {
            // Batch agar tabel besar tidak dikunci dalam satu transaksi panjang.
            $batch = $query->clone()->limit(1000)->delete();
            $deleted += $batch;
        } while ($batch === 1000);

        $this->info("{$deleted} baris audit log dihapus.");

        return self::SUCCESS;
    }
}
