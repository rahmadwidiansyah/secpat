<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;

#[Fillable([
    'cursor', 'entity_type', 'entity_id', 'change_type', 'payload', 'created_at',
])]
class SyncChange extends Model
{
    protected $primaryKey = 'cursor';

    public $incrementing = true;

    public $timestamps = false;

    protected $keyType = 'int';

    protected function casts(): array
    {
        return [
            'payload' => 'array',
            'created_at' => 'datetime',
        ];
    }
}
