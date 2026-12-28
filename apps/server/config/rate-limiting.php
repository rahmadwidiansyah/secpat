<?php

return [

    /*
    |--------------------------------------------------------------------------
    | Rate Limiting
    |--------------------------------------------------------------------------
    |
    | Nilai batas named limiter (angka mentah per window-nya).
    | - `api` (per menit): backstop per user/token/IP.
    | - `api_ip` (per menit): batas kedua per IP (lebih longgar) agar token acak
    |   tidak memberi kuota baru. Kunci berbeda dari limit per user.
    | - `auth` (per menit): percobaan login, dikunci per username (huruf kecil)
    |   + IP agar brute-force satu akun tidak memblokir akun lain.
    | - `auth_ip` (per menit): batas per IP untuk mencegah percobaan banyak
    |   username dari IP yang sama.
    | - `sos` (per menit): kirim ulang SOS per user/token/IP.
    | - `sos_ip` (per menit): batas kedua per IP (lebih longgar) untuk SOS.
    |
    | Angka default IP sengaja lebih longgar karena banyak HP bisa berbagi satu
    | WiFi kantor; tapi tetap membatasi rotasi token/username dari satu IP.
    |
    | Registrasi `RateLimiter::for` ada di AppServiceProvider (closure membaca
    | nilai ini saat request, jadi bisa di-override test via config()). Nilai
    | tunable via env saat go-live.
    |
    */

    'default' => env('APP_RATE_LIMITER', 'api'),

    'limits' => [
        'api' => (int) env('API_RATE_LIMIT', 120),
        'api_ip' => (int) env('API_RATE_LIMIT_IP', 600),
        'auth' => (int) env('AUTH_RATE_LIMIT', 10),
        'auth_ip' => (int) env('AUTH_RATE_LIMIT_IP', 30),
        'sos' => (int) env('SOS_RATE_LIMIT', 10),
        'sos_ip' => (int) env('SOS_RATE_LIMIT_IP', 30),
    ],

];
