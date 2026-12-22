<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

#[Fillable([
    'uploaded_by_user_id', 'device_id', 'storage_disk', 'storage_key',
    'original_filename', 'mime_type', 'size_bytes', 'sha256', 'source',
    'width', 'height', 'latitude', 'longitude', 'gps_accuracy_m',
    'captured_at_device', 'received_at_server', 'storage_status',
])]
class MediaAsset extends Model
{
    use HasUuids;

    protected $attributes = [
        'storage_status' => 'pending',
        'source' => 'camera',
    ];

    protected function casts(): array
    {
        return [
            'captured_at_device' => 'datetime',
            'received_at_server' => 'datetime',
            'latitude' => 'decimal:7',
            'longitude' => 'decimal:7',
            'gps_accuracy_m' => 'decimal:2',
        ];
    }

    public function uploader(): BelongsTo
    {
        return $this->belongsTo(User::class, 'uploaded_by_user_id');
    }

    public function getDownloadPathAttribute(): ?string
    {
        return $this->storage_status === 'stored'
            ? "/api/v1/evidences/{$this->id}/download"
            : null;
    }

    public function forApiPayload(): self
    {
        return $this->makeHidden(['storage_disk', 'storage_key'])->append('download_path');
    }

    public function device(): BelongsTo
    {
        return $this->belongsTo(Device::class);
    }

    public function patrolEventLinks(): HasMany
    {
        return $this->hasMany(PatrolEventMedia::class);
    }

    public function patrolFindingLinks(): HasMany
    {
        return $this->hasMany(PatrolFindingMedia::class, 'media_asset_id');
    }
}
