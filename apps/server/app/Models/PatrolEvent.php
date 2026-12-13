<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\HasOne;

#[Fillable([
    'patrol_session_id', 'duty_session_id', 'session_checkpoint_id', 'checkpoint_id',
    'actor_user_id', 'device_id', 'local_sequence', 'event_type',
    'validation_status', 'validation_reason', 'schema_version',
    'occurred_at_device', 'received_at_server', 'latitude', 'longitude',
    'gps_accuracy_m', 'payload', 'payload_hash',
])]
class PatrolEvent extends Model
{
    use HasUuids;

    protected $attributes = [
        'validation_status' => 'pending_server_validation',
        'schema_version' => 1,
    ];

    protected function casts(): array
    {
        return [
            'occurred_at_device' => 'datetime',
            'received_at_server' => 'datetime',
            'payload' => 'array',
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

    public function actor(): BelongsTo
    {
        return $this->belongsTo(User::class, 'actor_user_id');
    }

    public function device(): BelongsTo
    {
        return $this->belongsTo(Device::class);
    }

    public function media(): HasMany
    {
        return $this->hasMany(PatrolEventMedia::class);
    }

    public function faceVerification(): HasOne
    {
        return $this->hasOne(FaceVerification::class, 'patrol_event_id');
    }
}
