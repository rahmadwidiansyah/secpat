<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

#[Fillable([
    'guard_user_id', 'device_id', 'duty_session_id', 'patrol_session_id',
    'patrol_event_id', 'purpose', 'result', 'liveness_result', 'model_version',
    'threshold_profile', 'similarity_score', 'performed_at_device',
    'received_at_server', 'review_status', 'review_note',
])]
class FaceVerification extends Model
{
    use HasUuids;

    protected $attributes = ['review_status' => 'not_required'];

    protected function casts(): array
    {
        return [
            'similarity_score' => 'decimal:4',
            'performed_at_device' => 'datetime',
            'received_at_server' => 'datetime',
        ];
    }

    public function guardUser(): BelongsTo
    {
        return $this->belongsTo(User::class, 'guard_user_id');
    }

    public function device(): BelongsTo
    {
        return $this->belongsTo(Device::class);
    }

    public function dutySession(): BelongsTo
    {
        return $this->belongsTo(DutySession::class);
    }

    public function patrolSession(): BelongsTo
    {
        return $this->belongsTo(PatrolSession::class);
    }

    public function patrolEvent(): BelongsTo
    {
        return $this->belongsTo(PatrolEvent::class);
    }
}
