<?php

namespace App\Services;

use App\Models\Checkpoint;
use App\Models\QrSigningKey;
use Carbon\CarbonInterface;
use Illuminate\Support\Facades\File;
use RuntimeException;

class QrSigningService
{
    public const JSON_FLAGS = JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE;

    public function currentKey(): QrSigningKey
    {
        $configuredKeyId = config('qr.key_id');

        $query = QrSigningKey::query()
            ->whereNull('revoked_at')
            ->where('valid_from', '<=', now())
            ->where(function ($query) {
                $query->whereNull('valid_until')->orWhere('valid_until', '>', now());
            });

        if ($configuredKeyId) {
            $key = (clone $query)->where('key_id', $configuredKeyId)->latest('valid_from')->first();

            if ($key !== null) {
                return $key;
            }
        }

        $key = $query->latest('valid_from')->first();

        if ($key === null) {
            throw new RuntimeException('QR_SIGNING_KEY_MISSING: run "php artisan qr:generate-key" first.');
        }

        return $key;
    }

    /**
     * Build the QR payload and sign the canonical JSON representation.
     *
     * @return array<string, mixed>
     */
    public function buildPayload(
        Checkpoint $checkpoint,
        ?CarbonInterface $notAfter = null,
    ): array {
        $key = $this->currentKey();

        $checkpoint->loadMissing('zone.building');

        $payload = [
            'v' => (int) config('qr.payload_version', 2),
            'site_id' => $checkpoint->zone?->building?->code,
            'checkpoint_id' => $checkpoint->id,
            'checkpoint_code' => $checkpoint->code,
            'key_id' => $key->key_id,
        ];

        if ($notAfter !== null) {
            $payload['not_after'] = $notAfter->toIso8601ZuluString();
        }

        $payload['signature'] = $this->sign(
            array_diff_key($payload, ['signature' => true]),
            $key,
        );

        return $payload;
    }

    /**
     * @param  array<string, mixed>  $payload
     */
    public function sign(array $payload, QrSigningKey $key): string
    {
        $privateKey = $this->loadPrivateKey();

        $signed = openssl_sign(
            $this->canonicalJson($payload),
            $signature,
            $privateKey,
            0,
        );

        if (! $signed) {
            throw new RuntimeException('QR_SIGN_FAILED: '.openssl_error_string());
        }

        return base64_encode($signature);
    }

    /**
     * @param  array<string, mixed>  $payload
     */
    public function verify(array $payload, QrSigningKey $key): bool
    {
        if (! isset($payload['signature'])) {
            return false;
        }

        $signature = base64_decode((string) $payload['signature'], true);

        if ($signature === false) {
            return false;
        }

        $publicKey = openssl_pkey_get_public($key->public_key);

        if ($publicKey === false) {
            return false;
        }

        return openssl_verify(
            $this->canonicalJson(array_diff_key($payload, ['signature' => true])),
            $signature,
            $publicKey,
            0,
        ) === 1;
    }

    /**
     * @param  array<string, mixed>  $payload
     */
    public function canonicalJson(array $payload): string
    {
        ksort($payload);

        return json_encode($payload, self::JSON_FLAGS | JSON_THROW_ON_ERROR);
    }

    public function payloadString(array $payload): string
    {
        return json_encode($payload, self::JSON_FLAGS | JSON_THROW_ON_ERROR);
    }

    /**
     * @return array{key_id: string, private_key_path: string, public_key: string}
     */
    public function generateKeyPair(string $keyId): array
    {
        $path = (string) config('qr.private_key_path');
        $directory = dirname($path);

        if (! File::isDirectory($directory)) {
            File::makeDirectory($directory, 0700, true);
        }

        $key = openssl_pkey_new(['private_key_type' => OPENSSL_KEYTYPE_ED25519]);

        if ($key === false) {
            throw new RuntimeException('QR_KEY_GENERATE_FAILED: '.openssl_error_string());
        }

        if (! openssl_pkey_export($key, $privatePem)) {
            throw new RuntimeException('QR_KEY_EXPORT_FAILED: '.openssl_error_string());
        }

        $details = openssl_pkey_get_details($key);

        if ($details === false || ! isset($details['key'])) {
            throw new RuntimeException('QR_KEY_DETAILS_FAILED');
        }

        File::put($path, $privatePem);
        @chmod($path, 0600);

        QrSigningKey::query()->updateOrCreate(
            ['key_id' => $keyId],
            [
                'algorithm' => 'Ed25519',
                'public_key' => $details['key'],
                'valid_from' => now(),
                'valid_until' => null,
                'revoked_at' => null,
            ],
        );

        $this->writePublicKeySet();

        return [
            'key_id' => $keyId,
            'private_key_path' => $path,
            'public_key' => $details['key'],
        ];
    }

    public function writePublicKeySet(): string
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
            ])
            ->values()
            ->all();

        $path = (string) config('qr.public_key_set_path');
        File::ensureDirectoryExists(dirname($path));
        File::put($path, json_encode([
            'generated_at' => now()->toIso8601ZuluString(),
            'keys' => $keys,
        ], self::JSON_FLAGS | JSON_PRETTY_PRINT));

        return $path;
    }

    private function loadPrivateKey(): \OpenSSLAsymmetricKey
    {
        $path = (string) config('qr.private_key_path');

        if (! File::exists($path)) {
            throw new RuntimeException('QR_SIGNING_KEY_MISSING: '.$path);
        }

        $key = openssl_pkey_get_private(File::get($path));

        if ($key === false) {
            throw new RuntimeException('QR_SIGNING_KEY_INVALID: '.openssl_error_string());
        }

        return $key;
    }
}
