<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

#[Fillable([
    'assignment_id', 'guard_user_id', 'device_id', 'check_in_device_at',
    'check_in_server_at', 'check_out_device_at', 'check_out_server_at',
    'status', 'start_location',
])]
class DutySession extends Model
{
    use HasUuids;

    protected $attributes = [
        'status' => 'active',
    ];

    protected function casts(): array
    {
        return [
            'check_in_device_at' => 'datetime',
            'check_in_server_at' => 'datetime',
            'check_out_device_at' => 'datetime',
            'check_out_server_at' => 'datetime',
            'start_location' => 'array',
        ];
    }

    public function assignment(): BelongsTo
    {
        return $this->belongsTo(ScheduleAssignment::class, 'assignment_id');
    }

    public function guardUser(): BelongsTo
    {
        return $this->belongsTo(User::class, 'guard_user_id');
    }

    public function device(): BelongsTo
    {
        return $this->belongsTo(Device::class);
    }

    public function patrolSessions(): HasMany
    {
        return $this->hasMany(PatrolSession::class);
    }
}
