<?php

namespace App\Enums;

enum DeviceBindingPolicy: string
{
    case Strict = 'strict';
    case Replace = 'replace';
    case Multi = 'multi';

    /**
     * A missing or corrupted setting must never lock guards out, so it falls
     * back to the owner-chosen default instead of strict.
     */
    public static function fromSetting(?string $value): self
    {
        return self::tryFrom($value ?? '') ?? self::Replace;
    }

    public function label(): string
    {
        return match ($this) {
            self::Strict => 'Ketat',
            self::Replace => 'Ganti perangkat',
            self::Multi => 'Multi-perangkat',
        };
    }
}
