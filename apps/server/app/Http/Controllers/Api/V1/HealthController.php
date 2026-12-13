<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use Throwable;

class HealthController extends Controller
{
    public function index(): JsonResponse
    {
        $checks = [
            'database' => $this->databaseOk(),
            'storage' => $this->storageOk(),
            'cache' => $this->cacheOk(),
        ];
        $healthy = ! in_array('fail', $checks, true);

        return response()->json([
            'status' => $healthy ? 'ok' : 'degraded',
            'checks' => $checks,
            'time' => now()->toIso8601ZuluString(),
        ], $healthy ? 200 : 503);
    }

    private function databaseOk(): string
    {
        try {
            DB::select('select 1');

            return 'ok';
        } catch (Throwable) {
            return 'fail';
        }
    }

    private function storageOk(): string
    {
        try {
            $disk = Storage::disk('local');
            $path = 'health/'.Str::uuid().'.txt';
            $disk->put($path, 'ok');
            $ok = $disk->get($path) === 'ok';
            $disk->delete($path);

            return $ok ? 'ok' : 'fail';
        } catch (Throwable) {
            return 'fail';
        }
    }

    private function cacheOk(): string
    {
        try {
            $key = 'health:'.Str::uuid();
            Cache::put($key, 'ok', 5);
            $ok = Cache::get($key) === 'ok';
            Cache::forget($key);

            return $ok ? 'ok' : 'fail';
        } catch (Throwable) {
            return 'fail';
        }
    }
}
