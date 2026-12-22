<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\HasOne;

#[Fillable([
    'duty_session_id', 'guard_user_id', 'assignment_id', 'assignment_route_id', 'route_id',
    'route_version_snapshot', 'run_number', 'sequence_mode_snapshot',
    'route_snapshot', 'started_at_device', 'started_at_server',
    'completed_at_device', 'completed_at_server', 'status', 'completion_summary',
])]
class PatrolSession extends Model
{
    use HasUuids;

    protected $attributes = [
        'status' => 'in_progress',
        'run_number' => 1,
    ];

    protected function casts(): array
    {
        return [
            'route_snapshot' => 'array',
            'completion_summary' => 'array',
            'started_at_device' => 'datetime',
            'started_at_server' => 'datetime',
            'completed_at_device' => 'datetime',
            'completed_at_server' => 'datetime',
        ];
    }

    public function dutySession(): BelongsTo
    {
        return $this->belongsTo(DutySession::class);
    }

    public function guardUser(): BelongsTo
    {
        return $this->belongsTo(User::class, 'guard_user_id');
    }

    public function route(): BelongsTo
    {
        return $this->belongsTo(PatrolRoute::class, 'route_id');
    }

    public function assignmentRoute(): BelongsTo
    {
        return $this->belongsTo(AssignmentRoute::class, 'assignment_route_id');
    }

    public function sessionCheckpoints(): HasMany
    {
        return $this->hasMany(PatrolSessionCheckpoint::class)->orderBy('planned_order');
    }

    public function events(): HasMany
    {
        return $this->hasMany(PatrolEvent::class);
    }

    public function faceVerifications(): HasMany
    {
        return $this->hasMany(FaceVerification::class);
    }

    public function findings(): HasMany
    {
        return $this->hasMany(PatrolFinding::class)->orderBy('created_at');
    }

    public function finding(): HasOne
    {
        return $this->hasOne(PatrolFinding::class);
    }
}
