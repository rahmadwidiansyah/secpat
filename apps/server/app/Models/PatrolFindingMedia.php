<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

#[Fillable(['patrol_finding_id', 'media_asset_id', 'media_role', 'caption'])]
class PatrolFindingMedia extends Model
{
    use HasUuids;

    protected $attributes = [
        'media_role' => 'finding_photo',
    ];

    public function patrolFinding(): BelongsTo
    {
        return $this->belongsTo(PatrolFinding::class);
    }

    public function mediaAsset(): BelongsTo
    {
        return $this->belongsTo(MediaAsset::class);
    }
}
