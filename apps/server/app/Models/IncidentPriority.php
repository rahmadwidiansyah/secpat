<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;

#[Fillable([
    'code', 'name', 'severity_order', 'broadcast_to_on_duty',
    'requires_acknowledgement', 'is_active',
])]
class IncidentPriority extends Model
{
    use HasUuids;

    protected $attributes = [
        'severity_order' => 0,
        'broadcast_to_on_duty' => false,
        'requires_acknowledgement' => false,
        'is_active' => true,
    ];

    protected function casts(): array
    {
        return [
            'broadcast_to_on_duty' => 'boolean',
            'requires_acknowledgement' => 'boolean',
            'is_active' => 'boolean',
        ];
    }
}
