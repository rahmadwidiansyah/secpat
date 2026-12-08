<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Jobs\GenerateIncidentPdfJob;
use App\Models\Incident;
use App\Models\IncidentDocument;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;
use Symfony\Component\HttpFoundation\Response;

class IncidentDocumentController extends Controller
{
    public function index(Incident $incident): JsonResponse
    {
        return response()->json([
            'data' => IncidentDocument::with('mediaAsset')
                ->where('incident_id', $incident->id)
                ->orderByDesc('version')
                ->get(),
        ]);
    }

    public function generate(Request $request, Incident $incident): JsonResponse
    {
        GenerateIncidentPdfJob::dispatchSync($incident->id, $request->user()->id);

        $document = IncidentDocument::where('incident_id', $incident->id)
            ->orderByDesc('version')
            ->firstOrFail();

        return response()->json(['data' => $document->load('mediaAsset')], 201);
    }

    public function download(IncidentDocument $document): Response
    {
        $media = $document->mediaAsset;

        abort_if($media === null || $media->storage_status !== 'stored', 404);

        $contents = Storage::disk($media->storage_disk ?: 'local')->get($media->storage_key);

        return response($contents, 200, [
            'Content-Type' => 'application/pdf',
            'Content-Disposition' => 'attachment; filename="'.$document->document_number.'.pdf"',
        ]);
    }
}
