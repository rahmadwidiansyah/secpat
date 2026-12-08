<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;

#[Fillable(['key_id', 'algorithm', 'public_key', 'valid_from', 'valid_until', 'revoked_at'])]
class QrSigningKey extends Model
{
    use HasUuids;

    protected function casts(): array
    {
        return [
            'valid_from' => 'datetime',
            'valid_until' => 'datetime',
            'revoked_at' => 'datetime',
        ];
    }

    public function isUsable(): bool
    {
        return $this->revoked_at === null
            && $this->valid_from->isPast()
            && ($this->valid_until === null || $this->valid_until->isFuture());
    }
}
