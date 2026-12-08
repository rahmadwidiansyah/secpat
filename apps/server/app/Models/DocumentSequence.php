<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;

#[Fillable(['sequence_key', 'period_key', 'last_number', 'updated_at'])]
class DocumentSequence extends Model
{
    use HasUuids;

    public $timestamps = false;

    protected function casts(): array
    {
        return ['updated_at' => 'datetime'];
    }
}
