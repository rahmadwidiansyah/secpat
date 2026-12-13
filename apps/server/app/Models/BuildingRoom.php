<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

#[Fillable([
    'floor_id',
    'parent_room_id',
    'room_code',
    'name',
    'aliases',
    'room_type',
    'function_description',
    'length_m',
    'width_m',
    'height_m',
    'area_m2',
    'boundary',
    'center_x',
    'center_y',
    'is_restricted',
    'verification_status',
    'is_active',
])]
class BuildingRoom extends Model
{
    use HasUuids;

    protected $attributes = [
        'aliases' => '[]',
        'is_active' => true,
        'is_restricted' => false,
        'verification_status' => 'draft',
    ];

    protected function casts(): array
    {
        return [
            'aliases' => 'array',
            'length_m' => 'decimal:2',
            'width_m' => 'decimal:2',
            'height_m' => 'decimal:2',
            'area_m2' => 'decimal:2',
            'boundary' => 'array',
            'center_x' => 'decimal:2',
            'center_y' => 'decimal:2',
            'is_restricted' => 'boolean',
            'is_active' => 'boolean',
        ];
    }

    public function floor(): BelongsTo
    {
        return $this->belongsTo(BuildingFloor::class, 'floor_id');
    }

    public function parent(): BelongsTo
    {
        return $this->belongsTo(self::class, 'parent_room_id');
    }

    public function children(): HasMany
    {
        return $this->hasMany(self::class, 'parent_room_id');
    }

    public function checkpoints(): HasMany
    {
        return $this->hasMany(Checkpoint::class, 'room_id');
    }

    public function incidents(): HasMany
    {
        return $this->hasMany(Incident::class, 'room_id');
    }
}
