<?php

return [

    /*
    |--------------------------------------------------------------------------
    | Rate Limiting
    |--------------------------------------------------------------------------
    |
    | Nilai batas named limiter (angka mentah per window-nya).
    | - `api` (per menit): backstop global per user/token/IP.
    | - `auth` (per menit): percobaan login, dikunci per username (huruf kecil)
    |   + IP agar brute-force satu akun tidak memblokir akun lain.
    | - `sos` (per menit): kirim ulang SOS per user/token/IP.
    |
    | Registrasi `RateLimiter::for` ada di AppServiceProvider (closure membaca
    | nilai ini saat request, jadi bisa di-override test via config()). Nilai
    | tunable via env saat go-live.
    |
    */

    'default' => env('APP_RATE_LIMITER', 'api'),

    'limits' => [
        'api' => (int) env('API_RATE_LIMIT', 120),
        'auth' => (int) env('AUTH_RATE_LIMIT', 10),
        'sos' => (int) env('SOS_RATE_LIMIT', 10),
    ],

];
