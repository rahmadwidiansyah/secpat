<?php

namespace App\Models;

use App\Enums\DeviceBindingPolicy;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class AppSetting extends Model
{
    public const DEVICE_BINDING_POLICY = 'device_binding_policy';
    public const BUILDING_NAME_OVERRIDES = 'building_name_overrides';
    public const PRESENCE_GEOFENCE = 'presence_geofence';
    public const PATROL_ALERT_MINUTES = 'patrol_alert_minutes';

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

    /**
     * Office geofence for On Duty presence. Enabled by default; a supervisor
     * can switch it off when the location must not block the guard.
     *
     * @return array{enabled: bool, latitude: float, longitude: float, radius_m: int}
     */
    public static function presenceGeofence(): array
    {
        $defaults = [
            'enabled' => true,
            'latitude' => -7.0394,
            'longitude' => 110.4870,
            'radius_m' => 300,
        ];

        $raw = self::query()->whereKey(self::PRESENCE_GEOFENCE)->value('value');
        if (! is_string($raw) || $raw === '') {
            return $defaults;
        }

        $decoded = json_decode($raw, true);
        if (! is_array($decoded)) {
            return $defaults;
        }

        return [
            'enabled' => (bool) ($decoded['enabled'] ?? $defaults['enabled']),
            'latitude' => (float) ($decoded['latitude'] ?? $defaults['latitude']),
            'longitude' => (float) ($decoded['longitude'] ?? $defaults['longitude']),
            'radius_m' => (int) ($decoded['radius_m'] ?? $defaults['radius_m']),
        ];
    }

    /**
     * @param  array{enabled: bool, latitude: float, longitude: float, radius_m: int}  $config
     */
    public static function setPresenceGeofence(array $config, ?User $actor = null): void
    {
        self::query()->updateOrCreate(
            ['key' => self::PRESENCE_GEOFENCE],
            [
                'value' => json_encode($config),
                'updated_at' => now(),
                'updated_by_user_id' => $actor?->id,
            ],
        );
    }

    public static function patrolAlertMinutes(): int
    {
        $raw = self::query()->whereKey(self::PATROL_ALERT_MINUTES)->value('value');
        $value = is_numeric($raw) ? (int) $raw : 30;
        return max(5, min(480, $value));
    }

    public static function setPatrolAlertMinutes(int $minutes, ?User $actor = null): void
    {
        $minutes = max(5, min(480, $minutes));
        self::query()->updateOrCreate(
            ['key' => self::PATROL_ALERT_MINUTES],
            [
                'value' => (string) $minutes,
                'updated_at' => now(),
                'updated_by_user_id' => $actor?->id,
            ],
        );
    }
}
