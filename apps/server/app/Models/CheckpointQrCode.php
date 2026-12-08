<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

#[Fillable([
    'checkpoint_id', 'issued_by_user_id', 'public_id', 'key_id', 'version', 'status',
    'activated_at', 'expires_at', 'grace_until', 'revoked_at', 'payload',
])]
class CheckpointQrCode extends Model
{
    use HasUuids;

    protected $attributes = ['status' => 'active'];

    protected function casts(): array
    {
        return [
            'activated_at' => 'datetime',
            'expires_at' => 'datetime',
            'grace_until' => 'datetime',
            'revoked_at' => 'datetime',
            'payload' => 'array',
        ];
    }

    public function checkpoint(): BelongsTo
    {
        return $this->belongsTo(Checkpoint::class);
    }

    public function issuedBy(): BelongsTo
    {
        return $this->belongsTo(User::class, 'issued_by_user_id');
    }
}
