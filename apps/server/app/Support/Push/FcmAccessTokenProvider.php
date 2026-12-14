<?php

namespace App\Support\Push;

use Illuminate\Support\Facades\Http;

/**
 * Mints FCM OAuth access tokens from a Firebase service account and caches
 * them until shortly before expiry.
 */
class FcmAccessTokenProvider
{
    private ?string $cachedToken = null;

    private ?int $expiresAt = null;

    public function token(): string
    {
        if ($this->cachedToken !== null && $this->expiresAt !== null && $this->expiresAt > time() + 60) {
            return $this->cachedToken;
        }

        $path = (string) config('push.fcm.service_account_path');

        if ($path === '' || ! is_file($path)) {
            throw new PushDeliveryException(500, 'FCM_CREDENTIALS_MISSING');
        }

        $account = json_decode((string) file_get_contents($path), true);

        if (! is_array($account) || empty($account['client_email']) || empty($account['private_key'])) {
            throw new PushDeliveryException(500, 'FCM_CREDENTIALS_INVALID');
        }

        $now = time();
        $header = $this->base64Url((string) json_encode(['alg' => 'RS256', 'typ' => 'JWT']));
        $claims = $this->base64Url((string) json_encode([
            'iss' => $account['client_email'],
            'scope' => 'https://www.googleapis.com/auth/firebase.messaging',
            'aud' => 'https://oauth2.googleapis.com/token',
            'iat' => $now,
            'exp' => $now + 3600,
        ]));
        $unsigned = $header.'.'.$claims;

        if (! openssl_sign($unsigned, $signature, $account['private_key'], OPENSSL_ALGO_SHA256)) {
            throw new PushDeliveryException(500, 'FCM_SIGNATURE_FAILED');
        }

        $response = Http::asForm()->post('https://oauth2.googleapis.com/token', [
            'grant_type' => 'urn:ietf:params:oauth:grant-type:jwt-bearer',
            'assertion' => $unsigned.'.'.$this->base64Url($signature),
        ]);

        if ($response->failed()) {
            throw new PushDeliveryException($response->status(), 'OAUTH_TOKEN_FAILED');
        }

        $this->cachedToken = (string) $response->json('access_token');
        $this->expiresAt = $now + (int) $response->json('expires_in', 3600);

        if ($this->cachedToken === '') {
            throw new PushDeliveryException(500, 'OAUTH_TOKEN_EMPTY');
        }

        return $this->cachedToken;
    }

    private function base64Url(string $value): string
    {
        return rtrim(strtr(base64_encode($value), '+/', '-_'), '=');
    }
}
