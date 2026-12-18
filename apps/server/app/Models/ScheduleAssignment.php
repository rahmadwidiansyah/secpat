<?php

namespace App\Models;

use App\Enums\AssignmentStatus;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\HasOne;

#[Fillable([
    'schedule_id', 'guard_user_id', 'window_start_at', 'window_end_at', 'status',
])]
class ScheduleAssignment extends Model
{
    use HasUuids;

    protected $attributes = [
        'status' => 'assigned',
    ];

    protected function casts(): array
    {
        return [
            'window_start_at' => 'datetime',
            'window_end_at' => 'datetime',
            'status' => AssignmentStatus::class,
        ];
    }

    public function schedule(): BelongsTo
    {
        return $this->belongsTo(PatrolSchedule::class, 'schedule_id');
    }

    public function guardUser(): BelongsTo
    {
        return $this->belongsTo(User::class, 'guard_user_id');
    }

    public function routes(): HasMany
    {
        return $this->hasMany(AssignmentRoute::class, 'assignment_id')->orderBy('sort_order');
    }

    public function dutySession(): HasOne
    {
        return $this->hasOne(DutySession::class, 'assignment_id');
    }

    public function patrolSessions(): HasMany
    {
        return $this->hasMany(PatrolSession::class, 'assignment_id');
    }
}
