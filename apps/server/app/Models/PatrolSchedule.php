<?php

namespace App\Models;

use App\Enums\ScheduleStatus;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

#[Fillable([
    'shift_id', 'created_by_user_id', 'duty_date', 'starts_at', 'ends_at',
    'early_start_minutes', 'late_grace_minutes', 'status', 'notes',
])]
class PatrolSchedule extends Model
{
    use HasUuids;

    protected $attributes = [
        'early_start_minutes' => 0,
        'late_grace_minutes' => 0,
        'status' => 'draft',
    ];

    protected function casts(): array
    {
        return [
            'duty_date' => 'date',
            'starts_at' => 'datetime',
            'ends_at' => 'datetime',
            'status' => ScheduleStatus::class,
        ];
    }

    public function shift(): BelongsTo
    {
        return $this->belongsTo(Shift::class);
    }

    public function creator(): BelongsTo
    {
        return $this->belongsTo(User::class, 'created_by_user_id');
    }

    public function assignments(): HasMany
    {
        return $this->hasMany(ScheduleAssignment::class, 'schedule_id');
    }
}
