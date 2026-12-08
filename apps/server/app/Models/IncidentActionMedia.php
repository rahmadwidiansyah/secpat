<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;

#[Fillable(['incident_action_id', 'media_asset_id', 'media_role'])]
class IncidentActionMedia extends Model
{
    use HasUuids;

    protected $attributes = ['media_role' => 'resolution_photo'];
}
