<?php

namespace Tests\Feature\Admin;

use App\Mail\OperationsReportMail;
use Illuminate\Support\Facades\Mail;
use Tests\Feature\Mobile\MobileTestCase;

class SendOperationsReportTest extends MobileTestCase
{
    public function test_sends_weekly_operations_csv_to_configured_recipients(): void
    {
        Mail::fake();
        config(['reports.operations.recipients' => ['supervisor@example.com']]);

        $this->artisan('reports:send-operations', [
            '--from' => '2026-12-01',
            '--to' => '2026-12-07',
        ])->assertSuccessful();

        Mail::assertSent(OperationsReportMail::class, fn (OperationsReportMail $mail) => $mail->hasTo('supervisor@example.com')
            && str_contains($mail->csv, 'section,period,guard'));
    }

    public function test_skips_without_recipients(): void
    {
        Mail::fake();
        config(['reports.operations.recipients' => []]);

        $this->artisan('reports:send-operations')->assertSuccessful();

        Mail::assertNothingSent();
    }
}
