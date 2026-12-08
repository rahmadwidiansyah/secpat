<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class SecurityHeaders
{
    /**
     * Tambahkan response header keamanan pada semua respons.
     *
     * X-Content-Type-Options / X-Frame-Options / Referrer-Policy selalu;
     * Cache-Control no-store utk surface JSON sensitif; HSTS hanya saat
     * config('security.hsts') aktif (produksi / flag eksplisit).
     */
    public function handle(Request $request, Closure $next): Response
    {
        $response = $next($request);

        $response->headers->set('X-Content-Type-Options', 'nosniff');
        $response->headers->set('X-Frame-Options', 'DENY');
        $response->headers->set('Referrer-Policy', 'strict-origin-when-cross-origin');
        if ($request->is('api/*') && str_contains((string) $response->headers->get('Content-Type'), 'application/json')) {
            // API JSON dapat berisi data sensitif; cegah penyimpanan di cache.
            $response->headers->set('Cache-Control', 'no-store, no-cache, must-revalidate');
            $response->headers->set('Pragma', 'no-cache');
        }

        if (config('security.hsts')) {
            $response->headers->set(
                'Strict-Transport-Security',
                'max-age=63072000; includeSubDomains; preload',
            );
        } else {
            $response->headers->remove('Strict-Transport-Security');
        }

        return $response;
    }
}
