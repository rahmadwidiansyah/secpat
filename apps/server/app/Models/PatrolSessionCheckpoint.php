<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

#[Fillable([
    'patrol_session_id', 'checkpoint_id', 'source_route_checkpoint_id',
    'checkpoint_code_snapshot', 'checkpoint_name_snapshot', 'zone_name_snapshot',
    'building_name_snapshot', 'floor_name_snapshot', 'room_name_snapshot', 'planned_order', 'is_required', 'photo_required',
    'minimum_dwell_seconds', 'status', 'visited_at_device', 'visit_count',
])]
class PatrolSessionCheckpoint extends Model
{
    use HasUuids;

    protected $attributes = [
        'status' => 'pending',
        'visit_count' => 0,
    ];

    protected function casts(): array
    {
        return [
            'is_required' => 'boolean',
            'photo_required' => 'boolean',
            'visited_at_device' => 'datetime',
        ];
    }

    public function session(): BelongsTo
    {
        return $this->belongsTo(PatrolSession::class, 'patrol_session_id');
    }

    public function checkpoint(): BelongsTo
    {
        return $this->belongsTo(Checkpoint::class);
    }

    public function checklistResults(): HasMany
    {
        return $this->hasMany(PatrolChecklistResult::class, 'session_checkpoint_id');
    }

    public function findings(): HasMany
    {
        return $this->hasMany(PatrolFinding::class, 'session_checkpoint_id');
    }
}
