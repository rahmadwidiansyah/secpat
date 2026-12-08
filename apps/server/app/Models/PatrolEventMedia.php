<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

#[Fillable(['patrol_event_id', 'media_asset_id', 'media_role', 'caption'])]
class PatrolEventMedia extends Model
{
    use HasUuids;

    protected $attributes = [
        'media_role' => 'checkpoint_photo',
    ];

    public function patrolEvent(): BelongsTo
    {
        return $this->belongsTo(PatrolEvent::class);
    }

    public function mediaAsset(): BelongsTo
    {
        return $this->belongsTo(MediaAsset::class);
    }
}
