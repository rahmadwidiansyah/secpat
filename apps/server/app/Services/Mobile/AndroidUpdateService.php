<?php

namespace App\Services\Mobile;

use App\Exceptions\UpdateNotAvailableException;
use App\Exceptions\UpdateSourceUnavailableException;
use Illuminate\Http\Client\PendingRequest;
use Illuminate\Http\Client\Response;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;
use Throwable;

class AndroidUpdateService
{
    private const MAX_RELEASE_NOTES_LENGTH = 4000;

    /**
     * @return array{payload: array<string, mixed>, cache_status: string}
     */
    public function get(string $channel): array
    {
        $cacheKey = $this->cacheKey($channel);
        $staleKey = $this->staleCacheKey($channel);

        $cached = Cache::get($cacheKey);
        if (is_array($cached) && $this->isValidCacheEntry($cached, $channel)) {
            return ['payload' => $cached, 'cache_status' => 'hit'];
        }

        try {
            $payload = $this->fetchLatest($channel);
            Cache::put($cacheKey, $payload, (int) config('mobile_update.cache_ttl_seconds', 900));
            Cache::put($staleKey, $payload, (int) config('mobile_update.stale_ttl_seconds', 2592000));

            return ['payload' => $payload, 'cache_status' => 'miss'];
        } catch (UpdateNotAvailableException $e) {
            throw $e;
        } catch (Throwable $e) {
            $stale = Cache::get($staleKey);
            if (is_array($stale) && $this->isValidCacheEntry($stale, $channel)) {
                return ['payload' => $stale, 'cache_status' => 'stale'];
            }

            if ($e instanceof UpdateSourceUnavailableException) {
                throw $e;
            }

            throw new UpdateSourceUnavailableException('Sumber pembaruan sedang tidak tersedia.', previous: $e);
        }
    }

    /**
     * @return array<string, mixed>
     */
    private function fetchLatest(string $channel): array
    {
        $releases = $this->fetchReleases();
        $candidates = [];

        foreach ($releases as $release) {
            if (! is_array($release)) {
                continue;
            }
            if (($release['draft'] ?? false) !== false || ($release['prerelease'] ?? false) !== false) {
                continue;
            }

            $tagName = $release['tag_name'] ?? null;
            if (! is_string($tagName)) {
                continue;
            }

            $candidate = $this->parseTag($tagName);
            if ($candidate === null) {
                continue;
            }

            $candidate['release'] = $release;
            $candidates[] = $candidate;
        }

        if ($candidates === []) {
            throw new UpdateNotAvailableException;
        }

        usort($candidates, fn (array $a, array $b): int => $b['version_code'] <=> $a['version_code']);

        foreach ($candidates as $candidate) {
            $payload = $this->buildPayload($candidate, $channel);
            if ($payload !== null) {
                return $payload;
            }
        }

        throw new UpdateSourceUnavailableException('Manifest pembaruan dari rilis terbaru tidak valid.');
    }

    /**
     * @return array<int, mixed>
     */
    private function fetchReleases(): array
    {
        $repository = (string) config('mobile_update.github.repository');
        if (! preg_match('/^[A-Za-z0-9_.-]+\/[A-Za-z0-9_.-]+$/', $repository)) {
            throw new UpdateSourceUnavailableException('Konfigurasi repositori GitHub tidak valid.');
        }

        $url = $this->apiUrl('/repos/'.$repository.'/releases');
        $response = $this->sendWithRetry(
            fn (): Response => $this->githubRequest(true)->get($url, ['per_page' => 30]),
        );

        $releases = $response->json();
        if (! is_array($releases) || ! array_is_list($releases)) {
            throw new UpdateSourceUnavailableException('Respons daftar rilis GitHub tidak valid.');
        }

        return $releases;
    }

    /**
     * @param  array<string, mixed>  $candidate
     * @return array<string, mixed>|null
     */
    private function buildPayload(array $candidate, string $channel): ?array
    {
        $release = $candidate['release'];
        $tag = (string) $release['tag_name'];
        $assets = is_array($release['assets'] ?? null) ? $release['assets'] : [];
        $manifestName = (string) config('mobile_update.manifest_asset');
        $manifestAsset = $this->findAsset($assets, $manifestName);

        if ($manifestAsset === null) {
            return null;
        }

        $manifestUrl = $manifestAsset['browser_download_url'] ?? null;
        if (! is_string($manifestUrl) || ! $this->isExpectedAssetUrl($manifestUrl, $tag, $manifestName)) {
            return null;
        }

        // Manifest is a public release asset; asking GitHub API for it without
        // the API token also avoids leaking credentials across redirects.
        try {
            $response = $this->sendWithRetry(
                fn (): Response => $this->githubRequest(false)->get($manifestUrl),
            );
        } catch (Throwable) {
            // Satu rilis dengan manifest tidak dapat diunduh dianggap tidak
            // valid; kandidat rilis lebih lama yang valid masih dapat dipakai.
            return null;
        }

        $manifest = $response->json();
        if (! is_array($manifest)) {
            return null;
        }

        return $this->validateManifest($manifest, $release, $candidate, $channel);
    }

    /**
     * @param  array<string, mixed>  $manifest
     * @param  array<string, mixed>  $release
     * @param  array<string, mixed>  $candidate
     * @return array<string, mixed>|null
     */
    private function validateManifest(array $manifest, array $release, array $candidate, string $channel): ?array
    {
        $appId = (string) config('mobile_update.app_id');
        $expectedSigner = strtolower((string) config('mobile_update.signer_cert_sha256'));
        $apkAssetName = (string) config('mobile_update.apk_asset');
        $checksumsAssetName = (string) config('mobile_update.checksums_asset');

        $schemaVersion = $manifest['schema_version'] ?? null;
        $manifestAppId = $manifest['app_id'] ?? null;
        $platform = $manifest['platform'] ?? null;
        $manifestChannel = $manifest['channel'] ?? null;
        $version = $manifest['version'] ?? null;
        $versionCode = $manifest['version_code'] ?? null;
        $minimumSupported = $manifest['minimum_supported_version_code'] ?? null;
        $mandatory = $manifest['mandatory_update'] ?? null;
        $apkAsset = $manifest['apk_asset'] ?? null;
        $downloadUrl = $manifest['download_url'] ?? null;
        $sha256 = $manifest['sha256'] ?? null;
        $fileSize = $manifest['file_size'] ?? null;
        $signer = $manifest['signer_cert_sha256'] ?? null;

        if ($schemaVersion !== (int) config('mobile_update.manifest_schema_version', 1)
            || $manifestAppId !== $appId
            || $platform !== 'android'
            || $manifestChannel !== $channel
            || $version !== $candidate['version']
            || ! is_int($versionCode)
            || $versionCode !== $candidate['version_code']
            || ! is_int($minimumSupported)
            || $minimumSupported < 0
            || $minimumSupported > $versionCode
            || ! is_bool($mandatory)
            || $apkAsset !== $apkAssetName
            || ! is_string($downloadUrl)
            || ! is_string($sha256)
            || ! preg_match('/^[0-9a-fA-F]{64}$/', $sha256)
            || ! is_int($fileSize)
            || $fileSize <= 0
            || ! is_string($signer)
            || ! preg_match('/^[0-9a-fA-F]{64}$/', $signer)
            || $expectedSigner === ''
            || ! preg_match('/^[0-9a-f]{64}$/', $expectedSigner)
            || strtolower($signer) !== $expectedSigner) {
            return null;
        }

        $tag = (string) $release['tag_name'];
        if (! $this->isExpectedAssetUrl($downloadUrl, $tag, $apkAssetName)) {
            return null;
        }

        $assets = is_array($release['assets'] ?? null) ? $release['assets'] : [];
        $apkReleaseAsset = $this->findAsset($assets, $apkAssetName);
        if ($apkReleaseAsset === null
            || ($apkReleaseAsset['browser_download_url'] ?? null) !== $downloadUrl
            || ($apkReleaseAsset['size'] ?? null) !== $fileSize
            || (isset($apkReleaseAsset['state']) && $apkReleaseAsset['state'] !== 'uploaded')
            || $this->findAsset($assets, $checksumsAssetName) === null) {
            return null;
        }

        $publishedAt = $release['published_at'] ?? null;
        $releaseUrl = $release['html_url'] ?? null;
        $releaseNotes = is_string($release['body'] ?? null) ? $release['body'] : null;

        return [
            'app_id' => $appId,
            'platform' => 'android',
            'channel' => $channel,
            'version' => $version,
            'version_code' => $versionCode,
            'minimum_supported_version_code' => $minimumSupported,
            'mandatory_update' => $mandatory,
            'apk_asset' => $apkAsset,
            'download_url' => $downloadUrl,
            'sha256' => strtolower($sha256),
            'file_size' => $fileSize,
            'signer_cert_sha256' => strtolower($signer),
            'published_at' => is_string($publishedAt) ? $publishedAt : null,
            'release_notes' => $releaseNotes === null
                ? null
                : mb_substr($releaseNotes, 0, self::MAX_RELEASE_NOTES_LENGTH),
            'release_url' => is_string($releaseUrl) ? $releaseUrl : null,
        ];
    }

    /**
     * @param  array<int, mixed>  $assets
     * @return array<string, mixed>|null
     */
    private function findAsset(array $assets, string $name): ?array
    {
        foreach ($assets as $asset) {
            if (is_array($asset) && ($asset['name'] ?? null) === $name) {
                return $asset;
            }
        }

        return null;
    }

    /**
     * @return array{version: string, version_code: int}|null
     */
    private function parseTag(string $tag): ?array
    {
        $matches = null;
        foreach ($this->tagPrefixes() as $prefix) {
            $pattern = '/^'.preg_quote($prefix, '/').'(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$/';
            if (preg_match($pattern, $tag, $candidateMatches)) {
                $matches = $candidateMatches;
                break;
            }
        }

        if ($matches === null) {
            return null;
        }

        $major = (int) $matches[1];
        $minor = (int) $matches[2];
        $patch = (int) $matches[3];
        $minorMultiplier = (int) config('mobile_update.version_code.minor_multiplier', 1000);
        $patchMultiplier = (int) config('mobile_update.version_code.patch_multiplier', 1);

        if ($minor >= $minorMultiplier || $patch >= $minorMultiplier) {
            return null;
        }

        $versionCode = $major * (int) config('mobile_update.version_code.major_multiplier', 1000000)
            + $minor * $minorMultiplier
            + $patch * $patchMultiplier;
        $max = (int) config('mobile_update.version_code.max', 2100000000);

        if ($versionCode <= 0 || $versionCode > $max) {
            return null;
        }

        return [
            'version' => $major.'.'.$minor.'.'.$patch,
            'version_code' => $versionCode,
        ];
    }

    /**
     * @return array<int, string>
     */
    private function tagPrefixes(): array
    {
        $prefixes = [];
        $primary = config('mobile_update.tag_prefix');
        if (is_string($primary) && trim($primary) !== '') {
            $prefixes[] = trim($primary);
        }

        $legacy = config('mobile_update.legacy_tag_prefixes', []);
        if (is_array($legacy)) {
            foreach ($legacy as $prefix) {
                if (is_string($prefix) && trim($prefix) !== '') {
                    $prefixes[] = trim($prefix);
                }
            }
        }

        return array_values(array_unique($prefixes));
    }

    private function isExpectedAssetUrl(string $url, string $tag, string $assetName): bool
    {
        $repository = (string) config('mobile_update.github.repository');
        $expected = 'https://github.com/'.$repository.'/releases/download/'.$tag.'/'.$assetName;

        return hash_equals($expected, $url);
    }

    private function githubRequest(bool $withToken): PendingRequest
    {
        $request = Http::acceptJson()
            ->withHeaders([
                'User-Agent' => 'tvri-security-update-api',
                'X-GitHub-Api-Version' => '2022-11-28',
            ])
            ->connectTimeout(max(1, (int) config('mobile_update.github.connect_timeout_seconds', 3)))
            ->timeout(max(1, (int) config('mobile_update.github.timeout_seconds', 6)));

        $token = config('mobile_update.github.token');
        if ($withToken && is_string($token) && $token !== '') {
            $request = $request->withToken($token);
        }

        return $request;
    }

    /**
     * @param  callable(): Response  $send
     */
    private function sendWithRetry(callable $send): Response
    {
        $attempts = max(1, (int) config('mobile_update.github.attempts', 2));
        $delayMs = max(0, (int) config('mobile_update.github.retry_delay_ms', 200));
        $lastException = null;

        for ($attempt = 1; $attempt <= $attempts; $attempt++) {
            try {
                $response = $send();

                if ($response->successful()) {
                    return $response;
                }

                if ($attempt < $attempts && $this->isRetryableStatus($response->status())) {
                    usleep($delayMs * 1000);

                    continue;
                }

                throw new UpdateSourceUnavailableException(
                    'GitHub API merespons dengan status '.$response->status().'.',
                );
            } catch (UpdateSourceUnavailableException $e) {
                throw $e;
            } catch (Throwable $e) {
                $lastException = $e;
                if ($attempt < $attempts) {
                    usleep($delayMs * 1000);

                    continue;
                }
            }
        }

        throw new UpdateSourceUnavailableException('Tidak dapat menghubungi GitHub.', previous: $lastException);
    }

    private function isRetryableStatus(int $status): bool
    {
        return $status === 429 || $status === 403 || $status >= 500;
    }

    private function apiUrl(string $path): string
    {
        return rtrim((string) config('mobile_update.github.api_url', 'https://api.github.com'), '/').$path;
    }

    private function cacheKey(string $channel): string
    {
        return 'mobile_update:android:'.$channel;
    }

    private function staleCacheKey(string $channel): string
    {
        return 'mobile_update:android:'.$channel.':stale';
    }

    /**
     * @param  array<mixed>  $payload
     */
    private function isValidCacheEntry(array $payload, string $channel): bool
    {
        return ($payload['channel'] ?? null) === $channel
            && ($payload['platform'] ?? null) === 'android'
            && is_string($payload['version'] ?? null)
            && is_int($payload['version_code'] ?? null)
            && is_int($payload['file_size'] ?? null)
            && is_string($payload['sha256'] ?? null)
            && is_string($payload['signer_cert_sha256'] ?? null)
            && is_string($payload['download_url'] ?? null);
    }
}
