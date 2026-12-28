<?php

namespace App\Providers;

use App\Models\PersonalAccessToken;
use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\ServiceProvider;
use Laravel\Sanctum\Sanctum;

class AppServiceProvider extends ServiceProvider
{
    /**
     * Register any application services.
     */
    public function register(): void
    {
        $this->app->bind(\App\Support\Push\PushSender::class, fn () => config('push.driver') === 'fcm'
            ? new \App\Support\Push\FcmPushSender()
            : new \App\Support\Push\LogPushSender());
        // Singleton agar token OAuth di-cache antar pengiriman.
        $this->app->singleton(\App\Support\Push\FcmAccessTokenProvider::class);
    }

    /**
     * Bootstrap any application services.
     */
    public function boot(): void
    {
        Sanctum::usePersonalAccessTokenModel(PersonalAccessToken::class);

        // Named rate limiter untuk hardening. Closure deferred membaca config
        // saat request, sehingga nilai bisa di-tune via env / di-override test.
        RateLimiter::for('api', function (Request $request) {
            $key = $request->bearerToken()
                ? hash('sha256', (string) $request->bearerToken())
                : (string) $request->ip();

            // Dua batas dengan kunci berbeda: per token/IP, dan per IP (lebih
            // longgar) agar token acak tidak memberi kuota baru.
            return [
                Limit::perMinute((int) config('rate-limiting.limits.api'))->by('api-user:'.$key),
                Limit::perMinute((int) config('rate-limiting.limits.api_ip'))->by('api-ip:'.(string) $request->ip()),
            ];
        });

        // Auth dibatasi per menit: per username (huruf kecil)+IP, dan per IP
        // untuk mencegah penyemprotan banyak username dari IP yang sama.
        RateLimiter::for('auth', function (Request $request) {
            $login = mb_strtolower((string) $request->input('login', ''));

            return [
                Limit::perMinute((int) config('rate-limiting.limits.auth'))->by('auth-login:'.$login.'|'.$request->ip()),
                Limit::perMinute((int) config('rate-limiting.limits.auth_ip'))->by('auth-ip:'.(string) $request->ip()),
            ];
        });

        RateLimiter::for('sos', function (Request $request) {
            $key = $request->bearerToken()
                ? hash('sha256', (string) $request->bearerToken())
                : (string) $request->ip();

            return [
                Limit::perMinute((int) config('rate-limiting.limits.sos'))->by('sos-user:'.$key),
                Limit::perMinute((int) config('rate-limiting.limits.sos_ip'))->by('sos-ip:'.(string) $request->ip()),
            ];
        });
    }
}
