<?php

namespace App\Models;

use App\Enums\DeviceStatus;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Attributes\Hidden;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

#[Fillable([
    'user_id', 'device_uuid', 'device_name', 'platform', 'manufacturer', 'model',
    'app_version', 'public_key', 'key_fingerprint', 'status', 'fcm_token',
    'supports_native_urgent_push',
    'last_seen_at', 'registered_at', 'revoked_at', 'revocation_reason',
])]
#[Hidden(['fcm_token', 'public_key'])]
class Device extends Model
{
    use HasUuids;

    protected $attributes = [
        'status' => 'pending',
        'platform' => 'android',
    ];

    protected function casts(): array
    {
        return [
            'status' => DeviceStatus::class,
            'last_seen_at' => 'datetime',
            'registered_at' => 'datetime',
            'revoked_at' => 'datetime',
            'supports_native_urgent_push' => 'boolean',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }
}
