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
            $key = $request->user()?->id
                ?: ($request->bearerToken() ? hash('sha256', (string) $request->bearerToken()) : null)
                ?: $request->ip();

            return Limit::perMinute((int) config('rate-limiting.limits.api'))->by((string) $key);
        });

        // Auth dibatasi per menit, dikunci per username (huruf kecil) + IP.
        RateLimiter::for('auth', function (Request $request) {
            $login = mb_strtolower((string) $request->input('login', ''));
            $key = $login.'|'.$request->ip();

            return Limit::perMinute((int) config('rate-limiting.limits.auth'))->by($key);
        });

        RateLimiter::for('sos', function (Request $request) {
            $key = $request->user()?->id
                ?: ($request->bearerToken() ? hash('sha256', (string) $request->bearerToken()) : null)
                ?: $request->ip();

            return Limit::perMinute((int) config('rate-limiting.limits.sos'))->by((string) $key);
        });
    }
}
