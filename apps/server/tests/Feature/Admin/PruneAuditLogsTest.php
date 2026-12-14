<?php

namespace Tests\Feature\Admin;

use App\Models\AuditLog;
use Tests\Feature\Mobile\MobileTestCase;

class PruneAuditLogsTest extends MobileTestCase
{
    public function test_prune_deletes_only_logs_older_than_retention(): void
    {
        $old = AuditLog::create(['action' => 'test.old', 'created_at' => now()->subDays(400)]);
        $recent = AuditLog::create(['action' => 'test.recent', 'created_at' => now()->subDays(10)]);

        $this->artisan('audit:prune', ['--days' => 365])->assertSuccessful();

        $this->assertModelMissing($old);
        $this->assertModelExists($recent);
    }

    public function test_dry_run_deletes_nothing(): void
    {
        $old = AuditLog::create(['action' => 'test.old', 'created_at' => now()->subDays(400)]);

        $this->artisan('audit:prune', ['--days' => 365, '--dry-run' => true])->assertSuccessful();

        $this->assertModelExists($old);
    }
}
