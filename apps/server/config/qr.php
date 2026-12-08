<?php

$resolvePath = static function (?string $path, string $default): string {
    $path = $path !== null && $path !== '' ? $path : $default;

    return str_starts_with($path, DIRECTORY_SEPARATOR) ? $path : base_path($path);
};

return [
    'key_id' => env('QR_SIGNING_KEY_ID'),

    'private_key_path' => $resolvePath(
        env('QR_SIGNING_PRIVATE_KEY_PATH'),
        'storage/app/qr/private.pem',
    ),

    'public_key_set_path' => $resolvePath(
        env('QR_PUBLIC_KEY_SET_PATH'),
        'storage/app/qr/public-keys.json',
    ),

    'payload_version' => 2,

    'default_grace_days' => (int) env('QR_DEFAULT_GRACE_DAYS', 7),

    'default_validity_days' => env('QR_DEFAULT_VALIDITY_DAYS') !== null
        ? (int) env('QR_DEFAULT_VALIDITY_DAYS')
        : null,
];
