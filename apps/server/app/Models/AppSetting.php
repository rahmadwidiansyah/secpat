<?php

namespace App\Models;

use App\Enums\DeviceBindingPolicy;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class AppSetting extends Model
{
    public const DEVICE_BINDING_POLICY = 'device_binding_policy';
    public const BUILDING_NAME_OVERRIDES = 'building_name_overrides';

    protected $primaryKey = 'key';

    public $incrementing = false;

    protected $keyType = 'string';

    public $timestamps = false;

    protected $fillable = [
        'key',
        'value',
        'updated_at',
        'updated_by_user_id',
    ];

    protected function casts(): array
    {
        return [
            'updated_at' => 'datetime',
        ];
    }

    public function updatedBy(): BelongsTo
    {
        return $this->belongsTo(User::class, 'updated_by_user_id');
    }

    public static function deviceBindingPolicy(): DeviceBindingPolicy
    {
        return DeviceBindingPolicy::fromSetting(
            self::query()->whereKey(self::DEVICE_BINDING_POLICY)->value('value'),
        );
    }

    /**
     * @return array<string, string>
     */
    public static function buildingNameOverrides(): array
    {
        $raw = self::query()->whereKey(self::BUILDING_NAME_OVERRIDES)->value('value');
        if (! is_string($raw) || $raw === '') {
            return [];
        }

        $decoded = json_decode($raw, true);
        if (! is_array($decoded)) {
            return [];
        }

        $overrides = [];
        foreach ($decoded as $key => $value) {
            if (is_string($key) && is_string($value) && trim($value) !== '') {
                $overrides[$key] = $value;
            }
        }

        return $overrides;
    }

    /**
     * @param  array<string, string>  $overrides
     */
    public static function setBuildingNameOverrides(array $overrides, ?User $actor = null): void
    {
        self::query()->updateOrCreate(
            ['key' => self::BUILDING_NAME_OVERRIDES],
            [
                'value' => json_encode($overrides, JSON_UNESCAPED_UNICODE),
                'updated_at' => now(),
                'updated_by_user_id' => $actor?->id,
            ],
        );
    }

    public static function setDeviceBindingPolicy(
        DeviceBindingPolicy $policy,
        ?User $actor = null,
    ): void {
        self::query()->updateOrCreate(
            ['key' => self::DEVICE_BINDING_POLICY],
            [
                'value' => $policy->value,
                'updated_at' => now(),
                'updated_by_user_id' => $actor?->id,
            ],
        );
    }
}
