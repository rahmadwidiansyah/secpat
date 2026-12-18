<?php

namespace App\Mail;

use Illuminate\Bus\Queueable;
use Illuminate\Mail\Attachment;
use Illuminate\Mail\Mailable;
use Illuminate\Mail\Mailables\Content;
use Illuminate\Mail\Mailables\Envelope;
use Illuminate\Queue\SerializesModels;

class OperationsReportMail extends Mailable
{
    use Queueable, SerializesModels;

    public function __construct(
        public readonly string $csv,
        public readonly string $periodFrom,
        public readonly string $periodTo,
    ) {}

    public function envelope(): Envelope
    {
        return new Envelope(subject: "Laporan Operasi TVRI Security {$this->periodFrom}–{$this->periodTo}");
    }

    public function content(): Content
    {
        return new Content(
            view: 'emails.operations-report',
            with: ['periodFrom' => $this->periodFrom, 'periodTo' => $this->periodTo],
        );
    }

    public function attachments(): array
    {
        return [
            Attachment::fromData(fn () => $this->csv, "operations-{$this->periodFrom}-{$this->periodTo}.csv")
                ->withMime('text/csv'),
        ];
    }
}
