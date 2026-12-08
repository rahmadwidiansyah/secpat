<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

#[Fillable([
    'route_id', 'checkpoint_id', 'sequence_order', 'is_required',
    'photo_required', 'minimum_dwell_seconds', 'notes',
])]
class PatrolRouteCheckpoint extends Model
{
    use HasUuids;

    protected $attributes = [
        'is_required' => true,
        'minimum_dwell_seconds' => 0,
    ];

    protected function casts(): array
    {
        return [
            'is_required' => 'boolean',
            'photo_required' => 'boolean',
        ];
    }

    public function route(): BelongsTo
    {
        return $this->belongsTo(PatrolRoute::class, 'route_id');
    }

    public function checkpoint(): BelongsTo
    {
        return $this->belongsTo(Checkpoint::class);
    }
}
