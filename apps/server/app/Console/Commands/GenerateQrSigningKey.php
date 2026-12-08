<?php

namespace App\Console\Commands;

use App\Services\QrSigningService;
use Illuminate\Console\Command;

class GenerateQrSigningKey extends Command
{
    protected $signature = 'qr:generate-key {--key-id= : Key identifier stored in QR payloads}';

    protected $description = 'Generate the Ed25519 key pair used to sign checkpoint QR codes';

    public function handle(QrSigningService $service): int
    {
        $keyId = $this->option('key-id') ?: ('qr-'.now()->format('YmdHis'));

        try {
            $result = $service->generateKeyPair($keyId);
        } catch (\Throwable $e) {
            $this->error($e->getMessage());

            return self::FAILURE;
        }

        $this->info('QR signing key generated.');
        $this->line('QR_SIGNING_KEY_ID='.$result['key_id']);
        $this->line('QR_SIGNING_PRIVATE_KEY_PATH='.$result['private_key_path']);
        $this->line('QR_PUBLIC_KEY_SET_PATH='.config('qr.public_key_set_path'));
        $this->newLine();
        $this->line($result['public_key']);

        return self::SUCCESS;
    }
}
