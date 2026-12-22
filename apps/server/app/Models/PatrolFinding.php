<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

#[Fillable([
    'client_finding_uuid', 'patrol_session_id', 'duty_session_id',
    'session_checkpoint_id', 'checkpoint_id', 'patrol_checklist_result_id',
    'guard_user_id', 'device_id', 'incident_id', 'source', 'checklist_item_key',
    'note', 'urgency', 'handling_status', 'resolution_note', 'resolved_at',
    'occurred_at_device', 'latitude', 'longitude', 'gps_accuracy_m',
])]
class PatrolFinding extends Model
{
    use HasUuids;

    protected $attributes = [
        'source' => 'manual',
        'handling_status' => 'open',
    ];

    protected function casts(): array
    {
        return [
            'resolved_at' => 'datetime',
            'occurred_at_device' => 'datetime',
            'latitude' => 'decimal:7',
            'longitude' => 'decimal:7',
            'gps_accuracy_m' => 'decimal:2',
        ];
    }

    public function patrolSession(): BelongsTo
    {
        return $this->belongsTo(PatrolSession::class);
    }

    public function dutySession(): BelongsTo
    {
        return $this->belongsTo(DutySession::class);
    }

    public function sessionCheckpoint(): BelongsTo
    {
        return $this->belongsTo(PatrolSessionCheckpoint::class);
    }

    public function checkpoint(): BelongsTo
    {
        return $this->belongsTo(Checkpoint::class);
    }

    public function checklistResult(): BelongsTo
    {
        return $this->belongsTo(PatrolChecklistResult::class, 'patrol_checklist_result_id');
    }

    public function guardUser(): BelongsTo
    {
        return $this->belongsTo(User::class, 'guard_user_id');
    }

    public function device(): BelongsTo
    {
        return $this->belongsTo(Device::class);
    }

    public function incident(): BelongsTo
    {
        return $this->belongsTo(Incident::class);
    }

    public function media(): HasMany
    {
        return $this->hasMany(PatrolFindingMedia::class)->orderBy('created_at');
    }
}
