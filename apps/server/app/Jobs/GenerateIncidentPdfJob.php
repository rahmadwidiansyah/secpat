<?php

namespace App\Jobs;

use App\Models\Incident;
use App\Models\IncidentDocument;
use App\Models\MediaAsset;
use Dompdf\Dompdf;
use Dompdf\Options;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Queue\Queueable;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;

class GenerateIncidentPdfJob implements ShouldQueue
{
    use Queueable;

    public function __construct(public readonly string $incidentId, public readonly string $generatedByUserId) {}

    public function handle(): void
    {
        $incident = Incident::query()
            ->with(['category', 'priority', 'reporter', 'recipients.user', 'assignments.assignedTo', 'actions.actor', 'attachments'])
            ->findOrFail($this->incidentId);

        $document = DB::transaction(function () use ($incident) {
            $latest = IncidentDocument::where('incident_id', $incident->id)
                ->whereIn('status', ['generated', 'published'])
                ->orderByDesc('version')
                ->lockForUpdate()
                ->first();

            $version = (int) ($latest?->version ?? 0) + 1;
            $documentNumber = sprintf('DOC-INS/%s/%03d', str_replace('/', '-', $incident->report_number), $version);

            $snapshot = [
                'report_number' => $incident->report_number,
                'title' => $incident->title,
                'description' => $incident->description,
                'status' => $incident->status,
                'priority' => $incident->priority?->code,
                'category' => $incident->category?->name,
                'received_at_server' => $incident->received_at_server?->toIso8601String(),
                'recipients' => $incident->recipients->map(fn ($recipient) => [
                    'user_id' => $recipient->user_id,
                    'name' => $recipient->user?->name,
                    'acknowledged_at' => $recipient->acknowledged_at?->toIso8601String(),
                ])->values()->all(),
                'assignments' => $incident->assignments->map(fn ($assignment) => [
                    'assigned_to' => $assignment->assignedTo?->name,
                    'status' => $assignment->status,
                ])->values()->all(),
                'actions' => $incident->actions->map(fn ($action) => [
                    'action_type' => $action->action_type,
                    'note' => $action->note,
                    'actor' => $action->actor?->name,
                    'created_at' => $action->created_at?->toIso8601String(),
                ])->values()->all(),
            ];

            $html = view('incidents.pdf', [
                'incident' => $incident,
                'snapshot' => $snapshot,
                'documentNumber' => $documentNumber,
                'version' => $version,
            ])->render();

            $options = new Options;
            $options->set('isRemoteEnabled', false);
            $options->set('defaultFont', 'DejaVu Sans');
            $dompdf = new Dompdf($options);
            $dompdf->loadHtml($html, 'UTF-8');
            $dompdf->setPaper('A4', 'portrait');
            $dompdf->render();
            $pdf = $dompdf->output();

            if ($latest !== null) {
                $latest->forceFill(['status' => 'superseded'])->save();
            }

            $documentId = (string) Str::uuid();
            $storageKey = 'documents/incidents/'.$documentId.'.pdf';
            Storage::disk('local')->put($storageKey, $pdf);

            $media = MediaAsset::create([
                'id' => $documentId,
                'uploaded_by_user_id' => $this->generatedByUserId,
                'storage_disk' => 'local',
                'storage_key' => $storageKey,
                'original_filename' => $documentNumber.'.pdf',
                'mime_type' => 'application/pdf',
                'size_bytes' => strlen($pdf),
                'sha256' => hash('sha256', $pdf),
                'source' => 'incident_pdf',
                'received_at_server' => now(),
                'storage_status' => 'stored',
            ]);

            return IncidentDocument::create([
                'id' => (string) Str::uuid(),
                'incident_id' => $incident->id,
                'generated_by_user_id' => $this->generatedByUserId,
                'media_asset_id' => $media->id,
                'supersedes_document_id' => $latest?->id,
                'document_number' => $documentNumber,
                'version' => $version,
                'content_snapshot' => $snapshot,
                'sha256' => $media->sha256,
                'status' => 'published',
                'generated_at' => now(),
            ]);
        });
    }
}
