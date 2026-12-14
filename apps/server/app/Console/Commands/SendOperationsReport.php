<?php

namespace App\Console\Commands;

use App\Mail\OperationsReportMail;
use App\Services\Admin\OperationsReportService;
use Illuminate\Console\Command;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\Mail;

class SendOperationsReport extends Command
{
    protected $signature = 'reports:send-operations {--from=} {--to=}';

    protected $description = 'Kirim laporan operasi berkala lewat email';

    public function handle(OperationsReportService $reports): int
    {
        $recipients = array_values(array_filter((array) config('reports.operations.recipients')));

        if ($recipients === []) {
            $this->warn('Tidak ada penerima laporan (REPORTS_OPERATIONS_RECIPIENTS kosong).');

            return self::SUCCESS;
        }

        $to = Carbon::parse($this->option('to') ?? now()->toDateString());
        $from = Carbon::parse($this->option('from') ?? $to->copy()->subDays(6));

        $report = $reports->build([
            'from' => $from->toDateString(),
            'to' => $to->toDateString(),
            'group_by' => config('reports.operations.group_by', 'day'),
        ]);

        Mail::to($recipients)->send(new OperationsReportMail(
            $reports->toCsv($report),
            $from->toDateString(),
            $to->toDateString(),
        ));

        $this->info('Laporan operasi dikirim ke '.count($recipients).' penerima.');

        return self::SUCCESS;
    }
}
