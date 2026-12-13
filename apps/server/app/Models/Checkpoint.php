<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\HasOne;

#[Fillable([
    'zone_id', 'room_id', 'code', 'name', 'location_description', 'latitude', 'longitude',
    'gps_radius_m', 'gps_required', 'requires_photo', 'selfie_eligible',
    'checklist_schema', 'qr_version', 'is_active',
])]
class Checkpoint extends Model
{
    use HasUuids;

    protected $attributes = [
        'gps_required' => false,
        'requires_photo' => true,
        'selfie_eligible' => true,
        'qr_version' => 1,
        'is_active' => true,
    ];

    protected function casts(): array
    {
        return [
            'latitude' => 'decimal:7',
            'longitude' => 'decimal:7',
            'gps_radius_m' => 'decimal:2',
            'gps_required' => 'boolean',
            'requires_photo' => 'boolean',
            'selfie_eligible' => 'boolean',
            'checklist_schema' => 'array',
            'is_active' => 'boolean',
        ];
    }

    public function zone(): BelongsTo
    {
        return $this->belongsTo(Zone::class);
    }

    public function room(): BelongsTo
    {
        return $this->belongsTo(BuildingRoom::class, 'room_id');
    }

    public function checklistItems(): HasMany
    {
        return $this->hasMany(CheckpointChecklistItem::class)->orderBy('sort_order');
    }

    public function qrCodes(): HasMany
    {
        return $this->hasMany(CheckpointQrCode::class);
    }

    public function activeQrCode(): HasOne
    {
        return $this->hasOne(CheckpointQrCode::class)
            ->where('status', 'active')
            ->orderByDesc('version');
    }
}
