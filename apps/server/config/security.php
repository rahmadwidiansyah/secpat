<?php

$trustedProxies = array_values(array_filter(
    array_map('trim', explode(',', (string) env('TRUSTED_PROXIES', ''))),
    static fn (string $proxy): bool => $proxy !== '',
));

return [
    // HSTS hanya diaktifkan eksplisit (APP_HSTS=true) atau otomatis saat produksi.
    'hsts' => (bool) env('APP_HSTS', env('APP_ENV') === 'production'),
    'trusted_proxies' => $trustedProxies,
];
