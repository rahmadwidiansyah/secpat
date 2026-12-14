<?php

namespace Tests\Unit\Support\Push;

use App\Support\Push\FcmAccessTokenProvider;
use Illuminate\Support\Facades\Http;
use Tests\TestCase;

class FcmAccessTokenProviderTest extends TestCase
{
    private ?string $credentialsPath = null;

    protected function tearDown(): void
    {
        if ($this->credentialsPath !== null && is_file($this->credentialsPath)) {
            unlink($this->credentialsPath);
        }

        parent::tearDown();
    }

    public function test_mints_and_caches_an_oauth_token_from_the_service_account(): void
    {
        $key = openssl_pkey_new(['private_key_bits' => 2048, 'private_key_type' => OPENSSL_KEYTYPE_RSA]);
        openssl_pkey_export($key, $privateKey);
        $this->credentialsPath = tempnam(sys_get_temp_dir(), 'fcm');
        file_put_contents($this->credentialsPath, json_encode([
            'client_email' => 'svc@secpat.iam.gserviceaccount.com',
            'private_key' => $privateKey,
        ]));

        config(['push.fcm.service_account_path' => $this->credentialsPath]);
        Http::fake([
            'oauth2.googleapis.com/*' => Http::response([
                'access_token' => 'ya29.test',
                'expires_in' => 3600,
            ]),
        ]);

        $provider = new FcmAccessTokenProvider();

        $this->assertSame('ya29.test', $provider->token());
        // Token di-cache: panggilan kedua tidak boleh meminta token baru.
        $this->assertSame('ya29.test', $provider->token());

        Http::assertSentCount(1);
        Http::assertSent(function ($request) {
            $assertion = (string) ($request['assertion'] ?? '');
            $claims = json_decode(base64_decode(strtr(explode('.', $assertion)[1], '-_', '+/')), true);

            return $request['grant_type'] === 'urn:ietf:params:oauth:grant-type:jwt-bearer'
                && $claims['iss'] === 'svc@secpat.iam.gserviceaccount.com'
                && $claims['scope'] === 'https://www.googleapis.com/auth/firebase.messaging';
        });
    }
}
