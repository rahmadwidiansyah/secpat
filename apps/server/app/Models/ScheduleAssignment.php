<?php

namespace App\Models;

use App\Enums\AssignmentStatus;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

#[Fillable([
    'schedule_id', 'guard_user_id', 'route_id', 'window_start_at', 'window_end_at',
    'expected_patrol_count', 'status',
])]
class ScheduleAssignment extends Model
{
    use HasUuids;

    protected $attributes = [
        'expected_patrol_count' => 1,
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

    public function route(): BelongsTo
    {
        return $this->belongsTo(PatrolRoute::class, 'route_id');
    }
}
