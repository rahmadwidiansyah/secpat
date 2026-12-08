<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

#[Fillable([
    'device_id', 'client_event_uuid', 'local_sequence', 'entity_type',
    'result_code', 'payload_sha256', 'received_at',
])]
class SyncReceipt extends Model
{
    use HasUuids;

    protected function casts(): array
    {
        return [
            'received_at' => 'datetime',
        ];
    }

    public function device(): BelongsTo
    {
        return $this->belongsTo(Device::class);
    }
}
