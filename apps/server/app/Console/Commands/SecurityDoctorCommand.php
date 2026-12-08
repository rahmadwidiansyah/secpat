<?php

namespace App\Console\Commands;

use Illuminate\Console\Command;

class SecurityDoctorCommand extends Command
{
    protected $signature = 'security:doctor';

    protected $description = 'Cek kesiapan konfigurasi produksi; keluar 1 bila ada flag tidak aman';

    public function handle(): int
    {
        $isProd = (string) config('app.env') === 'production';

        if (! $isProd) {
            $this->error('GATE GAGAL: APP_ENV harus production sebelum kesiapan go-live dapat dinilai.');

            return self::FAILURE;
        }

        $issues = [];

        $key = (string) config('app.key');
        $decodedKey = str_starts_with($key, 'base64:')
            ? base64_decode(substr($key, 7), true)
            : $key;
        if (
            $key === ''
            || str_contains($key, 'GANTI_')
            || str_contains($key, 'ISI_VIA_')
            || $decodedKey === false
            || strlen((string) $decodedKey) !== 32
        ) {
            $issues[] = 'APP_KEY harus berupa key AES 256-bit yang valid dan bukan placeholder.';
        }

        $trustedProxies = config('security.trusted_proxies', []);
        if (in_array('*', $trustedProxies, true)) {
            $issues[] = 'TRUSTED_PROXIES tidak boleh bernilai *; isi CIDR proxy spesifik.';
        }

        if (config('app.debug')) {
            $issues[] = 'APP_DEBUG harus false di produksi.';
        }

        if (! config('session.secure')) {
            $issues[] = 'SESSION_SECURE_COOKIE harus true di produksi.';
        }

        if (! config('security.hsts')) {
            $issues[] = 'HSTS harus aktif di produksi (APP_HSTS=true).';
        }

        if ($issues !== []) {
            foreach ($issues as $issue) {
                $this->error($issue);
            }

            return self::FAILURE;
        }

        $this->info('Konfigurasi produksi aman.');

        return self::SUCCESS;
    }
}
