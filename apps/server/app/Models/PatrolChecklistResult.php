<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasOne;

#[Fillable([
    'session_checkpoint_id', 'checklist_item_id', 'item_key_snapshot',
    'label_snapshot', 'result', 'note', 'checked_at_device',
])]
class PatrolChecklistResult extends Model
{
    use HasUuids;

    protected function casts(): array
    {
        return [
            'checked_at_device' => 'datetime',
        ];
    }

    public function sessionCheckpoint(): BelongsTo
    {
        return $this->belongsTo(PatrolSessionCheckpoint::class, 'session_checkpoint_id');
    }

    public function checklistItem(): BelongsTo
    {
        return $this->belongsTo(CheckpointChecklistItem::class, 'checklist_item_id');
    }

    public function finding(): HasOne
    {
        return $this->hasOne(PatrolFinding::class);
    }
}
