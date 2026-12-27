<?php

return [
    'app_id' => env('ANDROID_APP_ID', 'com.tvri.security'),
    'platform' => 'android',
    'default_channel' => 'stable',
    'allowed_channels' => ['stable'],
    'tag_prefix' => env('MOBILE_UPDATE_TAG_PREFIX', 'v'),
    'legacy_tag_prefixes' => ['mobile-v'],
    'manifest_schema_version' => 1,
    'manifest_asset' => 'update-manifest.json',
    'apk_asset' => 'tvri-security-android-universal.apk',
    'checksums_asset' => 'SHA256SUMS.txt',

    // versionCode = major * 1_000_000 + minor * 1_000 + patch.
    'version_code' => [
        'major_multiplier' => 1000000,
        'minor_multiplier' => 1000,
        'patch_multiplier' => 1,
        'max' => 2100000000,
    ],

    // SHA-256 fingerprint sertifikat signing produksi (APK terpasang 0.1.9
    // dan APK rilis v0.2.2 sudah diverifikasi cocok).
    'signer_cert_sha256' => env(
        'ANDROID_SIGNING_CERT_SHA256',
        'fab8f65ae37b16d23506d34e897baddde1d03ae43f51283026189caa08264168',
    ),

    'cache_ttl_seconds' => (int) env('MOBILE_UPDATE_CACHE_TTL', 900),
    'stale_ttl_seconds' => (int) env('MOBILE_UPDATE_STALE_TTL', 2592000),

    'github' => [
        'repository' => env('GITHUB_UPDATE_REPOSITORY', 'rahmadwidiansyah/secpat'),
        'token' => env('GITHUB_TOKEN'),
        'api_url' => env('GITHUB_API_URL', 'https://api.github.com'),
        'connect_timeout_seconds' => (int) env('GITHUB_CONNECT_TIMEOUT', 3),
        'timeout_seconds' => (int) env('GITHUB_TIMEOUT', 6),
        'attempts' => (int) env('GITHUB_ATTEMPTS', 2),
        'retry_delay_ms' => (int) env('GITHUB_RETRY_DELAY_MS', 200),
    ],
];
