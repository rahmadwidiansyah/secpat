<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\HasOne;

#[Fillable([
    'report_number', 'reporter_user_id', 'duty_session_id', 'patrol_session_id',
    'category_id', 'priority_id', 'building_id', 'zone_id', 'checkpoint_id', 'room_id',
    'title', 'description', 'status', 'occurred_at_device', 'reported_at_device',
    'received_at_server', 'last_alerted_at', 'latitude', 'longitude', 'gps_accuracy_m',
    'resolved_at', 'closed_at',
])]
class Incident extends Model
{
    use HasUuids;

    protected $attributes = [
        'status' => 'submitted',
    ];

    protected function casts(): array
    {
        return [
            'occurred_at_device' => 'datetime',
            'reported_at_device' => 'datetime',
            'received_at_server' => 'datetime',
            'last_alerted_at' => 'datetime',
            'resolved_at' => 'datetime',
            'closed_at' => 'datetime',
            'latitude' => 'decimal:7',
            'longitude' => 'decimal:7',
            'gps_accuracy_m' => 'decimal:2',
        ];
    }

    public function reporter(): BelongsTo
    {
        return $this->belongsTo(User::class, 'reporter_user_id');
    }

    public function room(): BelongsTo
    {
        return $this->belongsTo(BuildingRoom::class, 'room_id');
    }

    public function dutySession(): BelongsTo
    {
        return $this->belongsTo(DutySession::class);
    }

    public function patrolSession(): BelongsTo
    {
        return $this->belongsTo(PatrolSession::class);
    }

    public function category(): BelongsTo
    {
        return $this->belongsTo(IncidentCategory::class, 'category_id');
    }

    public function priority(): BelongsTo
    {
        return $this->belongsTo(IncidentPriority::class, 'priority_id');
    }

    public function recipients(): HasMany
    {
        return $this->hasMany(IncidentRecipient::class);
    }

    public function attachments(): HasMany
    {
        return $this->hasMany(IncidentAttachment::class);
    }

    public function actions(): HasMany
    {
        return $this->hasMany(IncidentAction::class)->orderBy('created_at');
    }

    public function assignments(): HasMany
    {
        return $this->hasMany(IncidentAssignment::class);
    }

    public function documents(): HasMany
    {
        return $this->hasMany(IncidentDocument::class);
    }

    public function finding(): HasOne
    {
        return $this->hasOne(PatrolFinding::class);
    }
}
