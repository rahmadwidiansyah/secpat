<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

#[Fillable([
    'user_id', 'device_id', 'status', 'latitude', 'longitude', 'last_seen_at',
])]
class GuardPresence extends Model
{
    use HasUuids;

    /** A heartbeat older than this means the guard is no longer online. */
    public const ONLINE_WINDOW_MINUTES = 10;

    protected $attributes = [
        'status' => 'offline',
    ];

    protected function casts(): array
    {
        return [
            'latitude' => 'float',
            'longitude' => 'float',
            'last_seen_at' => 'datetime',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function device(): BelongsTo
    {
        return $this->belongsTo(Device::class);
    }

    public function isOnline(): bool
    {
        return $this->status === 'online'
            && $this->last_seen_at !== null
            && $this->last_seen_at->greaterThan(now()->subMinutes(self::ONLINE_WINDOW_MINUTES));
    }
}
