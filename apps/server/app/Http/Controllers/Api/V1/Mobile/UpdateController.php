<?php

namespace App\Http\Controllers\Api\V1\Mobile;

use App\Exceptions\UpdateNotAvailableException;
use App\Exceptions\UpdateSourceUnavailableException;
use App\Http\Controllers\Controller;
use App\Services\Mobile\AndroidUpdateService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Log;

class UpdateController extends Controller
{
    public function android(Request $request, AndroidUpdateService $service): JsonResponse
    {
        $channel = $request->query('channel', config('mobile_update.default_channel', 'stable'));
        $allowedChannels = (array) config('mobile_update.allowed_channels', ['stable']);

        if (! is_string($channel) || ! in_array($channel, $allowedChannels, true)) {
            return $this->error('INVALID_CHANNEL', 'Channel pembaruan tidak didukung.', 422);
        }

        try {
            $result = $service->get($channel);
        } catch (UpdateNotAvailableException $e) {
            return $this->error('UPDATE_NOT_AVAILABLE', $e->getMessage(), 404);
        } catch (UpdateSourceUnavailableException $e) {
            Log::warning('Android update source unavailable', [
                'channel' => $channel,
                'error' => $e->getMessage(),
            ]);

            return $this->error(
                'UPDATE_SOURCE_UNAVAILABLE',
                'Sumber pembaruan sedang tidak tersedia. Coba lagi nanti.',
                503,
            );
        }

        return response()->json([
            'success' => true,
            'data' => $result['payload'],
        ], 200, [
            'X-Update-Cache' => $result['cache_status'],
        ]);
    }

    private function error(string $code, string $message, int $status): JsonResponse
    {
        return response()->json([
            'success' => false,
            'error' => [
                'code' => $code,
                'message' => $message,
            ],
        ], $status);
    }
}
