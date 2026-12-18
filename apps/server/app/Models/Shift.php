<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;

#[Fillable(['code', 'name', 'starts_at', 'ends_at', 'crosses_midnight', 'is_active'])]
class Shift extends Model
{
    use HasUuids;

    protected $attributes = [
        'crosses_midnight' => false,
        'is_active' => true,
    ];

    protected function casts(): array
    {
        return [
            'crosses_midnight' => 'boolean',
            'is_active' => 'boolean',
        ];
    }

    public function schedules(): HasMany
    {
        return $this->hasMany(PatrolSchedule::class);
    }

    public function routes(): HasMany
    {
        return $this->hasMany(ShiftRoute::class)->orderBy('sort_order');
    }
}
