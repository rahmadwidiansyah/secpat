<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Models\Checkpoint;
use App\Models\CheckpointQrCode;
use App\Models\QrSigningKey;
use App\Services\QrSigningService;
use App\Support\AuditLogger;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

class QrCodeController extends Controller
{
    public function __construct(private readonly QrSigningService $signer) {}

    public function index(Checkpoint $checkpoint): JsonResponse
    {
        $qrCodes = $checkpoint->qrCodes()
            ->with('issuedBy:id,name,username')
            ->latest('version')
            ->get()
            ->map(fn (CheckpointQrCode $qr) => [
                ...$qr->toArray(),
                // Exact signed payload string so the UI can re-print old versions.
                'qr' => $this->signer->payloadString($qr->payload),
                'print' => [
                    'checkpoint_code' => $checkpoint->code,
                    'checkpoint_name' => $checkpoint->name,
                    'version' => $qr->version,
                ],
            ]);

        return response()->json(['data' => $qrCodes]);
    }

    public function active(): JsonResponse
    {
        $qrCodes = CheckpointQrCode::query()
            ->where('status', 'active')
            ->with('checkpoint:id,code,name')
            ->orderBy('checkpoint_id')
            ->orderByDesc('version')
            ->get()
            ->map(fn (CheckpointQrCode $qr) => [
                'id' => $qr->id,
                'checkpoint_id' => $qr->checkpoint_id,
                'checkpoint_code' => $qr->checkpoint?->code,
                'checkpoint_name' => $qr->checkpoint?->name,
                'version' => $qr->version,
                'key_id' => $qr->key_id,
                'status' => $qr->status,
                'activated_at' => $qr->activated_at?->toIso8601ZuluString(),
                'expires_at' => $qr->expires_at?->toIso8601ZuluString(),
                'grace_until' => $qr->grace_until?->toIso8601ZuluString(),
                'qr' => $this->signer->payloadString($qr->payload),
            ]);

        return response()->json(['data' => $qrCodes]);
    }

    public function issue(Request $request, Checkpoint $checkpoint): JsonResponse
    {
        abort_unless($checkpoint->is_active, 422, 'CHECKPOINT_INACTIVE');

        $data = $request->validate([
            'validity_days' => ['nullable', 'integer', 'min:1', 'max:3650'],
            'grace_days' => ['nullable', 'integer', 'min:0', 'max:365'],
        ]);

        $validityDays = array_key_exists('validity_days', $data)
            ? $data['validity_days']
            : config('qr.default_validity_days');
        $graceDays = array_key_exists('grace_days', $data)
            ? (int) $data['grace_days']
            : (int) config('qr.default_grace_days', 7);

        $qr = DB::transaction(function () use ($request, $checkpoint, $validityDays, $graceDays) {
            $locked = Checkpoint::query()->lockForUpdate()->findOrFail($checkpoint->id);

            $expiresAt = $validityDays !== null ? now()->addDays((int) $validityDays) : null;
            $graceUntil = $expiresAt?->copy()->addDays($graceDays);

            $locked->qrCodes()
                ->where('status', 'active')
                ->get()
                ->each(function (CheckpointQrCode $old) use ($graceDays) {
                    $oldGrace = now()->addDays($graceDays);
                    $old->forceFill([
                        'status' => 'superseded',
                        'grace_until' => $old->grace_until === null || $old->grace_until->lt($oldGrace)
                            ? $oldGrace
                            : $old->grace_until,
                    ])->save();
                });

            $nextVersion = (int) $locked->qrCodes()->max('version') + 1;
            $payload = $this->signer->buildPayload($locked, $graceUntil);

            $qr = CheckpointQrCode::create([
                'checkpoint_id' => $locked->id,
                'issued_by_user_id' => $request->user()->id,
                'public_id' => (string) Str::uuid(),
                'key_id' => $payload['key_id'],
                'version' => $nextVersion,
                'status' => 'active',
                'activated_at' => now(),
                'expires_at' => $expiresAt,
                'grace_until' => $graceUntil,
                'payload' => $payload,
            ]);

            $locked->forceFill(['qr_version' => $nextVersion])->save();

            return $qr;
        });

        AuditLogger::log('qr.issued', $qr, [], [
            'checkpoint_id' => $checkpoint->id,
            'version' => $qr->version,
            'expires_at' => $qr->expires_at?->toIso8601ZuluString(),
            'grace_until' => $qr->grace_until?->toIso8601ZuluString(),
        ]);

        return response()->json([
            'data' => $qr,
            'qr' => $this->signer->payloadString($qr->payload),
            'print' => [
                'checkpoint_code' => $checkpoint->code,
                'checkpoint_name' => $checkpoint->name,
                'version' => $qr->version,
            ],
        ], 201);
    }

    public function revoke(CheckpointQrCode $qrCode): JsonResponse
    {
        abort_if($qrCode->status === 'revoked', 422, 'QR_ALREADY_REVOKED');

        $before = ['status' => $qrCode->status];

        $qrCode->forceFill([
            'status' => 'revoked',
            'revoked_at' => now(),
        ])->save();

        AuditLogger::log('qr.revoked', $qrCode, $before, ['status' => 'revoked']);

        return response()->json(['message' => 'QR code revoked.']);
    }

    public function publicKeys(): JsonResponse
    {
        $keys = QrSigningKey::query()
            ->whereNull('revoked_at')
            ->orderByDesc('valid_from')
            ->get()
            ->map(fn (QrSigningKey $key) => [
                'key_id' => $key->key_id,
                'algorithm' => $key->algorithm,
                'public_key' => $key->public_key,
                'valid_from' => $key->valid_from?->toIso8601ZuluString(),
                'valid_until' => $key->valid_until?->toIso8601ZuluString(),
            ]);

        return response()->json(['data' => $keys]);
    }
}
