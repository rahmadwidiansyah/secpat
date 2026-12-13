<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Services\Admin\OperationsReportService;
use Illuminate\Http\Request;
use Illuminate\Support\Carbon;
use Illuminate\Validation\Rule;
use Symfony\Component\HttpFoundation\Response;

class OperationsReportController extends Controller
{
    public function index(Request $request, OperationsReportService $reports): Response
    {
        $data = $request->validate([
            'from' => ['required', 'date'],
            'to' => ['required', 'date', 'after_or_equal:from'],
            'group_by' => ['nullable', Rule::in(['day', 'week', 'month'])],
            'building_id' => ['nullable', 'uuid'],
            'route_id' => ['nullable', 'uuid'],
            'guard_user_id' => ['nullable', 'uuid'],
            'format' => ['nullable', Rule::in(['json', 'csv'])],
        ]);

        $report = $reports->build($data);

        if (($data['format'] ?? 'json') === 'csv') {
            $from = Carbon::parse($data['from'])->format('Ymd');
            $to = Carbon::parse($data['to'])->format('Ymd');

            return response($reports->toCsv($report), 200, [
                'Content-Type' => 'text/csv; charset=UTF-8',
                'Content-Disposition' => "attachment; filename=\"operations-{$from}-{$to}.csv\"",
            ]);
        }

        return response()->json(['data' => $report]);
    }
}
