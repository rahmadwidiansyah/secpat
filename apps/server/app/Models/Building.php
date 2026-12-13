<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;

#[Fillable(['code', 'name', 'description', 'is_active'])]
class Building extends Model
{
    use HasUuids;

    protected $attributes = ['is_active' => true];

    protected function casts(): array
    {
        return ['is_active' => 'boolean'];
    }

    public function zones(): HasMany
    {
        return $this->hasMany(Zone::class);
    }

    public function floors(): HasMany
    {
        return $this->hasMany(BuildingFloor::class);
    }
}
