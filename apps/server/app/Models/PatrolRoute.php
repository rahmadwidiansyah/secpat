<?php

namespace App\Models;

use App\Enums\SequenceMode;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

#[Fillable([
    'code', 'name', 'description', 'sequence_mode', 'version',
    'estimated_duration_minutes', 'selfie_min', 'selfie_max', 'is_active', 'created_by_user_id',
])]
class PatrolRoute extends Model
{
    use HasUuids;

    protected $attributes = [
        'sequence_mode' => 'fixed',
        'version' => 1,
        'selfie_min' => 0,
        'selfie_max' => 1,
        'is_active' => true,
    ];

    protected function casts(): array
    {
        return [
            'sequence_mode' => SequenceMode::class,
            'is_active' => 'boolean',
        ];
    }

    public function checkpoints(): HasMany
    {
        return $this->hasMany(PatrolRouteCheckpoint::class, 'route_id')->orderBy('sequence_order');
    }

    public function createdBy(): BelongsTo
    {
        return $this->belongsTo(User::class, 'created_by_user_id');
    }
}
