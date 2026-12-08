<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

#[Fillable([
    'incident_id', 'generated_by_user_id', 'media_asset_id',
    'supersedes_document_id', 'document_number', 'version',
    'content_snapshot', 'sha256', 'status', 'generated_at',
])]
class IncidentDocument extends Model
{
    use HasUuids;

    protected $attributes = [
        'status' => 'generated',
        'version' => 1,
    ];

    protected function casts(): array
    {
        return [
            'content_snapshot' => 'array',
            'generated_at' => 'datetime',
        ];
    }

    public function incident(): BelongsTo
    {
        return $this->belongsTo(Incident::class);
    }

    public function generatedBy(): BelongsTo
    {
        return $this->belongsTo(User::class, 'generated_by_user_id');
    }

    public function mediaAsset(): BelongsTo
    {
        return $this->belongsTo(MediaAsset::class);
    }

    public function supersedes(): BelongsTo
    {
        return $this->belongsTo(IncidentDocument::class, 'supersedes_document_id');
    }
}
