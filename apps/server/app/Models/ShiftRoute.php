<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

#[Fillable(['shift_id', 'route_id', 'expected_patrol_count', 'sort_order'])]
class ShiftRoute extends Model
{
    use HasUuids;

    protected $attributes = [
        'expected_patrol_count' => 1,
        'sort_order' => 0,
    ];

    protected $hidden = ['route'];

    protected $appends = ['route_code', 'route_name'];

    public function shift(): BelongsTo
    {
        return $this->belongsTo(Shift::class);
    }

    public function route(): BelongsTo
    {
        return $this->belongsTo(PatrolRoute::class, 'route_id');
    }

    public function getRouteCodeAttribute(): ?string
    {
        return $this->route?->code;
    }

    public function getRouteNameAttribute(): ?string
    {
        return $this->route?->name;
    }
}
