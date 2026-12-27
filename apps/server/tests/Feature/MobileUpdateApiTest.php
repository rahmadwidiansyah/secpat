<?php

namespace Tests\Feature;

use Illuminate\Http\Client\ConnectionException;
use Illuminate\Http\Client\Factory;
use Illuminate\Http\Client\Request;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;
use Tests\TestCase;

class MobileUpdateApiTest extends TestCase
{
    private const REPO = 'rahmadwidiansyah/secpat';

    private const SIGNER = 'fab8f65ae37b16d23506d34e897baddde1d03ae43f51283026189caa08264168';

    private const SHA256 = 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';

    protected function setUp(): void
    {
        parent::setUp();

        Cache::flush();
        $this->resetHttpFake();
        config([
            'mobile_update.github.repository' => self::REPO,
            'mobile_update.github.attempts' => 2,
            'mobile_update.github.retry_delay_ms' => 0,
            'mobile_update.github.connect_timeout_seconds' => 1,
            'mobile_update.github.timeout_seconds' => 2,
        ]);
    }

    public function test_endpoint_returns_normalized_payload_without_authentication(): void
    {
        $this->fakeGithub([
            $this->release('v0.2.2'), // lower primary tag loses to newer legacy tag
            $this->release('vnot-semver'),
            $this->release('mobile-v0.2.3'),
            $this->release('mobile-v0.2.2'),
            $this->release('mobile-v9.0.0', ['draft' => true]),
            $this->release('mobile-v8.0.0', ['prerelease' => true]),
            $this->release('mobile-vnot-semver'),
        ], [
            'mobile-v0.2.3' => $this->manifest(),
        ]);

        $this->getJson('/api/v1/mobile/update/android?channel=stable')
            ->assertOk()
            ->assertHeader('X-Update-Cache', 'miss')
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.app_id', 'com.tvri.security')
            ->assertJsonPath('data.platform', 'android')
            ->assertJsonPath('data.channel', 'stable')
            ->assertJsonPath('data.version', '0.2.3')
            ->assertJsonPath('data.version_code', 2003)
            ->assertJsonPath('data.minimum_supported_version_code', 0)
            ->assertJsonPath('data.mandatory_update', false)
            ->assertJsonPath('data.apk_asset', 'tvri-security-android-universal.apk')
            ->assertJsonPath(
                'data.download_url',
                'https://github.com/'.self::REPO.'/releases/download/mobile-v0.2.3/tvri-security-android-universal.apk',
            )
            ->assertJsonPath('data.sha256', self::SHA256)
            ->assertJsonPath('data.file_size', 123456)
            ->assertJsonPath('data.signer_cert_sha256', self::SIGNER)
            ->assertJsonPath('data.published_at', '2026-12-24T10:00:00Z')
            ->assertJsonPath('data.release_notes', 'Perbaikan updater.')
            ->assertJsonPath(
                'data.release_url',
                'https://github.com/'.self::REPO.'/releases/tag/mobile-v0.2.3',
            );

        Http::assertSentCount(2);
        Http::assertSent(fn (Request $request): bool => $request->url() === 'https://api.github.com/repos/'.self::REPO.'/releases?per_page=30');
        Http::assertSent(fn (Request $request): bool => $request->url() === 'https://github.com/'.self::REPO.'/releases/download/mobile-v0.2.3/update-manifest.json');
    }

    public function test_channel_defaults_to_stable(): void
    {
        $this->fakeGithub([$this->release('mobile-v0.2.3')], [
            'mobile-v0.2.3' => $this->manifest(),
        ]);

        $this->getJson('/api/v1/mobile/update/android')
            ->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.channel', 'stable');
    }

    public function test_mandatory_fields_are_forwarded(): void
    {
        $this->fakeGithub([$this->release('mobile-v0.3.0')], [
            'mobile-v0.3.0' => $this->manifest([
                'version' => '0.3.0',
                'version_code' => 3000,
                'minimum_supported_version_code' => 2002,
                'mandatory_update' => true,
            ], 'mobile-v0.3.0'),
        ]);

        $this->getJson('/api/v1/mobile/update/android?channel=stable')
            ->assertOk()
            ->assertJsonPath('data.version', '0.3.0')
            ->assertJsonPath('data.version_code', 3000)
            ->assertJsonPath('data.minimum_supported_version_code', 2002)
            ->assertJsonPath('data.mandatory_update', true);
    }

    public function test_rejects_unknown_channel_with_normalized_error(): void
    {
        $this->resetHttpFake();
        Http::fake();

        $this->getJson('/api/v1/mobile/update/android?channel=beta')
            ->assertStatus(422)
            ->assertExactJson([
                'success' => false,
                'error' => [
                    'code' => 'INVALID_CHANNEL',
                    'message' => 'Channel pembaruan tidak didukung.',
                ],
            ]);

        Http::assertNothingSent();
    }

    public function test_returns_404_when_no_mobile_release_tag_matches(): void
    {
        $this->fakeGithub([
            $this->release('vnext'),
            $this->release('v0.3'),
            $this->release('mobile-v0.2'),
            $this->release('mobile-vnext'),
            $this->release('mobile-v0.2.3', ['draft' => true]),
        ], []);

        $this->getJson('/api/v1/mobile/update/android?channel=stable')
            ->assertStatus(404)
            ->assertJsonPath('success', false)
            ->assertJsonPath('error.code', 'UPDATE_NOT_AVAILABLE');
    }

    public function test_unified_v_tag_takes_precedence_over_legacy_mobile_tag(): void
    {
        $this->fakeGithub([
            $this->release('mobile-v0.3.1'),
            $this->release('v0.4.0'),
        ], [
            'mobile-v0.3.1' => $this->manifest([], 'mobile-v0.3.1'),
            'v0.4.0' => $this->manifest([], 'v0.4.0'),
        ]);

        $this->getJson('/api/v1/mobile/update/android?channel=stable')
            ->assertOk()
            ->assertJsonPath('data.version', '0.4.0')
            ->assertJsonPath('data.version_code', 4000)
            ->assertJsonPath(
                'data.download_url',
                'https://github.com/'.self::REPO.'/releases/download/v0.4.0/tvri-security-android-universal.apk',
            )
            ->assertJsonPath('data.release_url', 'https://github.com/'.self::REPO.'/releases/tag/v0.4.0');
    }

    public function test_invalid_unified_v_manifest_falls_back_to_legacy_mobile_release(): void
    {
        $this->fakeGithub([
            $this->release('v0.4.0'),
            $this->release('mobile-v0.3.1'),
        ], [
            'v0.4.0' => $this->manifest(['version' => '9.9.9'], 'v0.4.0'),
            'mobile-v0.3.1' => $this->manifest([], 'mobile-v0.3.1'),
        ]);

        $this->getJson('/api/v1/mobile/update/android?channel=stable')
            ->assertOk()
            ->assertJsonPath('data.version', '0.3.1')
            ->assertJsonPath('data.version_code', 3001)
            ->assertJsonPath(
                'data.download_url',
                'https://github.com/'.self::REPO.'/releases/download/mobile-v0.3.1/tvri-security-android-universal.apk',
            );
    }

    public function test_missing_unified_v_manifest_falls_back_to_legacy_mobile_release(): void
    {
        $this->fakeGithub([
            $this->release('v0.4.0'),
            $this->release('mobile-v0.3.1'),
        ], [
            'mobile-v0.3.1' => $this->manifest([], 'mobile-v0.3.1'),
        ]);

        $this->getJson('/api/v1/mobile/update/android?channel=stable')
            ->assertOk()
            ->assertJsonPath('data.version', '0.3.1')
            ->assertJsonPath('data.version_code', 3001);
    }

    public function test_skips_release_with_invalid_manifest_and_uses_next_valid_release(): void
    {
        $this->fakeGithub([
            $this->release('mobile-v0.2.4'),
            $this->release('mobile-v0.2.3'),
        ], [
            'mobile-v0.2.4' => $this->manifest(['version' => '9.9.9'], 'mobile-v0.2.4'),
            'mobile-v0.2.3' => $this->manifest(),
        ]);

        $this->getJson('/api/v1/mobile/update/android?channel=stable')
            ->assertOk()
            ->assertJsonPath('data.version', '0.2.3')
            ->assertJsonPath('data.version_code', 2003);
    }

    public function test_skips_release_whose_manifest_download_fails(): void
    {
        $newest = $this->release('mobile-v0.2.4');
        $valid = $this->release('mobile-v0.2.3');
        $this->resetHttpFake();
        Http::fake(function (Request $request) use ($newest, $valid) {
            if (str_contains($request->url(), 'mobile-v0.2.4/update-manifest.json')) {
                return Http::response(['message' => 'Not Found'], 404);
            }

            if (str_starts_with($request->url(), 'https://api.github.com/repos/'.self::REPO.'/releases')) {
                return Http::response([$newest, $valid], 200);
            }

            if (str_contains($request->url(), 'mobile-v0.2.3/update-manifest.json')) {
                return Http::response($this->manifest(), 200);
            }

            return Http::response(['message' => 'Not Found'], 404);
        });

        $this->getJson('/api/v1/mobile/update/android?channel=stable')
            ->assertOk()
            ->assertJsonPath('data.version', '0.2.3')
            ->assertJsonPath('data.version_code', 2003);
    }

    public function test_invalid_manifest_fields_are_all_rejected(): void
    {
        $invalidManifests = [
            'schema_version' => $this->manifest(['schema_version' => 2]),
            'app_id' => $this->manifest(['app_id' => 'com.example.fake']),
            'platform' => $this->manifest(['platform' => 'ios']),
            'channel' => $this->manifest(['channel' => 'beta']),
            'version mismatch' => $this->manifest(['version' => '0.2.4']),
            'version_code mismatch' => $this->manifest(['version_code' => 999999]),
            'version_code string' => $this->manifest(['version_code' => '2003']),
            'minimum > version_code' => $this->manifest(['minimum_supported_version_code' => 2004]),
            'mandatory not bool' => $this->manifest(['mandatory_update' => 'yes']),
            'apk asset name' => $this->manifest(['apk_asset' => 'other.apk']),
            'download_url foreign host' => $this->manifest([
                'download_url' => 'https://evil.example/releases/tvri-security-android-universal.apk',
            ]),
            'sha256 invalid' => $this->manifest(['sha256' => 'abc123']),
            'file_size mismatch' => $this->manifest(['file_size' => 999]),
            'signer mismatch' => $this->manifest([
                'signer_cert_sha256' => str_repeat('b', 64),
            ]),
        ];

        foreach ($invalidManifests as $case => $manifest) {
            Cache::flush();
            $this->fakeGithub([$this->release('mobile-v0.2.3')], [
                'mobile-v0.2.3' => $manifest,
            ]);

            $this->getJson('/api/v1/mobile/update/android?channel=stable')
                ->assertStatus(503, "Case '{$case}' should be rejected")
                ->assertJsonPath('success', false)
                ->assertJsonPath('error.code', 'UPDATE_SOURCE_UNAVAILABLE');
        }
    }

    public function test_missing_manifest_asset_or_checksums_asset_is_rejected(): void
    {
        // Missing manifest asset on the only release.
        $release = $this->release('mobile-v0.2.3');
        $release['assets'] = array_values(array_filter(
            $release['assets'],
            fn (array $asset): bool => $asset['name'] !== 'update-manifest.json',
        ));
        $this->fakeGithub([$release], []);

        $this->getJson('/api/v1/mobile/update/android?channel=stable')
            ->assertStatus(503);

        // Missing checksums asset on the only release.
        Cache::flush();
        $release = $this->release('mobile-v0.2.3');
        $release['assets'] = array_values(array_filter(
            $release['assets'],
            fn (array $asset): bool => $asset['name'] !== 'SHA256SUMS.txt',
        ));
        $this->fakeGithub([$release], [
            'mobile-v0.2.3' => $this->manifest(),
        ]);

        $this->getJson('/api/v1/mobile/update/android?channel=stable')
            ->assertStatus(503);
    }

    public function test_success_is_cached_for_fifteen_minutes_then_serves_stale_on_github_failure(): void
    {
        $this->fakeGithub([$this->release('mobile-v0.2.3')], [
            'mobile-v0.2.3' => $this->manifest(),
        ]);

        $this->getJson('/api/v1/mobile/update/android?channel=stable')
            ->assertOk()
            ->assertHeader('X-Update-Cache', 'miss');
        Http::assertSentCount(2);

        // Within 15 minutes: served from cache, no GitHub call.
        $this->travel(14)->minutes();
        $this->getJson('/api/v1/mobile/update/android?channel=stable')
            ->assertOk()
            ->assertHeader('X-Update-Cache', 'hit')
            ->assertJsonPath('data.version', '0.2.3');
        Http::assertSentCount(2);

        // After TTL expires and GitHub is down: stale last-known-good is served.
        $this->travel(2)->minutes();
        $this->resetHttpFake();
        Http::fake([
            '*' => Http::response(['message' => 'Server Error'], 500),
        ]);

        $this->getJson('/api/v1/mobile/update/android?channel=stable')
            ->assertOk()
            ->assertHeader('X-Update-Cache', 'stale')
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.version', '0.2.3')
            ->assertJsonPath('data.sha256', self::SHA256);
    }

    public function test_stale_fallback_handles_timeout_rate_limit_and_server_error(): void
    {
        $this->fakeGithub([$this->release('mobile-v0.2.3')], [
            'mobile-v0.2.3' => $this->manifest(),
        ]);
        $this->getJson('/api/v1/mobile/update/android?channel=stable')->assertOk();

        $failures = [
            'timeout' => fn () => throw new ConnectionException('cURL error 28: timed out'),
            'rate limit 429' => fn () => Http::response(
                ['message' => 'API rate limit exceeded'],
                429,
                ['X-RateLimit-Remaining' => '0'],
            ),
            'forbidden 403' => fn () => Http::response(
                ['message' => 'API rate limit exceeded'],
                403,
                ['X-RateLimit-Remaining' => '0'],
            ),
            'server error 500' => fn () => Http::response(['message' => 'boom'], 500),
        ];

        foreach ($failures as $case => $handler) {
            $this->travel(16)->minutes();
            $this->resetHttpFake();
            Http::fake(['*' => $handler]);

            $this->getJson('/api/v1/mobile/update/android?channel=stable')
                ->assertOk("Stale fallback should work for {$case}")
                ->assertHeader('X-Update-Cache', 'stale')
                ->assertJsonPath('data.version', '0.2.3');
        }
    }

    public function test_source_failure_without_stale_returns_503(): void
    {
        $this->resetHttpFake();
        Http::fake([
            '*' => Http::response(['message' => 'API rate limit exceeded'], 429),
        ]);

        $this->getJson('/api/v1/mobile/update/android?channel=stable')
            ->assertStatus(503)
            ->assertJsonPath('success', false)
            ->assertJsonPath('error.code', 'UPDATE_SOURCE_UNAVAILABLE')
            ->assertJsonPath(
                'error.message',
                'Sumber pembaruan sedang tidak tersedia. Coba lagi nanti.',
            );
    }

    public function test_invalid_github_json_response_returns_503(): void
    {
        $this->resetHttpFake();
        Http::fake([
            'https://api.github.com/*' => Http::response('not-json', 200, ['Content-Type' => 'text/plain']),
        ]);

        $this->getJson('/api/v1/mobile/update/android?channel=stable')
            ->assertStatus(503)
            ->assertJsonPath('error.code', 'UPDATE_SOURCE_UNAVAILABLE');
    }

    /**
     * @param  array<int, array<string, mixed>>  $releases
     * @param  array<string, array<string, mixed>|string>  $manifests
     */
    private function fakeGithub(array $releases, array $manifests): void
    {
        $this->resetHttpFake();
        Http::fake(function (Request $request) use ($releases, $manifests) {
            $url = $request->url();

            if (str_starts_with($url, 'https://api.github.com/repos/'.self::REPO.'/releases')) {
                return Http::response($releases, 200, ['Content-Type' => 'application/json']);
            }

            foreach ($manifests as $tag => $manifest) {
                $manifestUrl = 'https://github.com/'.self::REPO.'/releases/download/'.$tag.'/update-manifest.json';
                if ($url === $manifestUrl) {
                    if (is_string($manifest)) {
                        return Http::response($manifest, 200, ['Content-Type' => 'text/plain']);
                    }

                    return Http::response($manifest, 200, ['Content-Type' => 'application/json']);
                }
            }

            return Http::response(['message' => 'Not Found'], 404);
        });
    }

    /**
     * @param  array<string, mixed>  $overrides
     * @return array<string, mixed>
     */
    private function resetHttpFake(): void
    {
        Http::swap(new Factory);
    }

    private function release(string $tag, array $overrides = []): array
    {
        $apkName = 'tvri-security-android-universal.apk';
        $downloadBase = 'https://github.com/'.self::REPO.'/releases/download/'.$tag.'/';

        return array_merge([
            'tag_name' => $tag,
            'target_commitish' => 'main',
            'draft' => false,
            'prerelease' => false,
            'name' => 'TVRI Security '.$tag,
            'body' => 'Perbaikan updater.',
            'html_url' => 'https://github.com/'.self::REPO.'/releases/tag/'.$tag,
            'published_at' => '2026-12-24T10:00:00Z',
            'assets' => [
                [
                    'name' => $apkName,
                    'browser_download_url' => $downloadBase.$apkName,
                    'size' => 123456,
                    'state' => 'uploaded',
                    'content_type' => 'application/vnd.android.package-archive',
                ],
                [
                    'name' => 'update-manifest.json',
                    'browser_download_url' => $downloadBase.'update-manifest.json',
                    'size' => 612,
                    'state' => 'uploaded',
                    'content_type' => 'application/json',
                ],
                [
                    'name' => 'SHA256SUMS.txt',
                    'browser_download_url' => $downloadBase.'SHA256SUMS.txt',
                    'size' => 180,
                    'state' => 'uploaded',
                    'content_type' => 'text/plain',
                ],
            ],
        ], $overrides, [
            // Keep tag consistent when overrides only change metadata.
            'tag_name' => $tag,
        ]);
    }

    /**
     * @param  array<string, mixed>  $overrides
     * @return array<string, mixed>
     */
    private function manifest(array $overrides = [], string $tag = 'mobile-v0.2.3'): array
    {
        $version = preg_replace('/^(?:mobile-v|v)/', '', $tag);
        $parts = array_map('intval', explode('.', (string) $version));
        $versionCode = $parts[0] * 1000000 + $parts[1] * 1000 + $parts[2];

        return array_merge([
            'schema_version' => 1,
            'app_id' => 'com.tvri.security',
            'platform' => 'android',
            'channel' => 'stable',
            'version' => $version,
            'version_code' => $versionCode,
            'minimum_supported_version_code' => 0,
            'mandatory_update' => false,
            'apk_asset' => 'tvri-security-android-universal.apk',
            'download_url' => 'https://github.com/'.self::REPO.'/releases/download/'.$tag.'/tvri-security-android-universal.apk',
            'sha256' => self::SHA256,
            'file_size' => 123456,
            'signer_cert_sha256' => self::SIGNER,
        ], $overrides);
    }
}
