<?php

return [

    /*
    |--------------------------------------------------------------------------
    | Rate Limiting
    |--------------------------------------------------------------------------
    |
    | Nilai batas named limiter (angka mentah per window-nya). Limiter `api`
    | (per menit) memberi backstop global utk surface API; `auth` (per detik)
    | lebih ketat utk login. Registrasi `RateLimiter::for` ada di
    | AppServiceProvider (closure membaca nilai ini saat request, jadi bisa
    | di-override test via config()). Nilai tunable via env saat go-live.
    |
    */

    'default' => env('APP_RATE_LIMITER', 'api'),

    'limits' => [
        'api' => (int) env('API_RATE_LIMIT', 120),
        'auth' => (int) env('AUTH_RATE_LIMIT', 10),
    ],

];
