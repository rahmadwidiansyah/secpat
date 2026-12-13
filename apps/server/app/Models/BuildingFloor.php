<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

#[Fillable([
    'building_id',
    'floor_code',
    'floor_number',
    'name',
    'elevation_m',
    'floor_height_m',
    'description',
    'verification_status',
    'is_active',
])]
class BuildingFloor extends Model
{
    use HasUuids;

    protected $attributes = [
        'is_active' => true,
        'verification_status' => 'draft',
    ];

    protected function casts(): array
    {
        return [
            'floor_number' => 'integer',
            'elevation_m' => 'decimal:2',
            'floor_height_m' => 'decimal:2',
            'is_active' => 'boolean',
        ];
    }

    public function building(): BelongsTo
    {
        return $this->belongsTo(Building::class);
    }

    public function rooms(): HasMany
    {
        return $this->hasMany(BuildingRoom::class, 'floor_id');
    }
}
