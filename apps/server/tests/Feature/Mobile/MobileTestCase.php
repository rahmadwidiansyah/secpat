<?php

namespace Tests\Feature\Mobile;

use App\Enums\ScheduleStatus;
use App\Enums\SequenceMode;
use App\Models\Building;
use App\Models\Checkpoint;
use App\Models\Device;
use App\Models\GuardPresence;
use App\Models\PatrolRoute;
use App\Models\PatrolSchedule;
use App\Models\ScheduleAssignment;
use App\Models\Shift;
use App\Models\User;
use App\Models\Zone;
use Illuminate\Support\Str;
use Tests\Feature\ApiTestCase;

abstract class MobileTestCase extends ApiTestCase
{
    /**
     * @return array{0: User, 1: Device, 2: string}
     */
    protected function guardWithDevice(): array
    {
        $user = $this->guardUser();

        $device = Device::create([
            'user_id' => $user->id,
            'device_uuid' => (string) Str::uuid(),
            'device_name' => 'Test Android',
            'platform' => 'android',
            'status' => 'active',
            'registered_at' => now(),
            'last_seen_at' => now(),
        ]);

        $token = $this->tokenFor($user, ['role:guard', 'device:'.$device->id]);

        // On-duty presence is required before check-in.
        $this->setPresence($user, 'online', $device);

        return [$user, $device, $token];
    }

    protected function setPresence(
        User $guard,
        string $status = 'online',
        ?Device $device = null,
    ): GuardPresence {
        return GuardPresence::updateOrCreate(
            ['user_id' => $guard->id],
            [
                'device_id' => $device?->id,
                'status' => $status,
                'last_seen_at' => $status === 'online' ? now() : null,
            ],
        );
    }

    /**
     * Create a published schedule + assignment with a route snapshot source.
     *
     * @param  array<string, mixed>  $options
     * @return array{assignment: ScheduleAssignment, route: PatrolRoute, checkpoints: array<int, Checkpoint>}
     */
    protected function publishedAssignment(User $guard, array $options = []): array
    {
        $supervisor = $this->supervisor();

        $building = Building::create([
            'code' => 'BLD-'.Str::upper(Str::random(5)),
            'name' => 'Gedung Test',
        ]);

        $zone = Zone::create([
            'building_id' => $building->id,
            'code' => 'Z-1',
            'name' => 'Lantai 1',
        ]);

        $count = $options['checkpoint_count'] ?? 2;
        $checkpoints = [];

        for ($i = 1; $i <= $count; $i++) {
            $checkpoints[] = Checkpoint::create([
                'zone_id' => $zone->id,
                'code' => 'CP-'.$i.'-'.Str::upper(Str::random(4)),
                'name' => 'Titik '.$i,
                'requires_photo' => false,
            ]);
        }

        $route = PatrolRoute::create([
            'code' => 'R-'.Str::upper(Str::random(5)),
            'name' => 'Rute Test',
            'sequence_mode' => $options['sequence_mode'] ?? SequenceMode::Fixed,
            'selfie_min' => 0,
            'selfie_max' => 0,
            'created_by_user_id' => $supervisor->id,
        ]);

        foreach ($checkpoints as $index => $checkpoint) {
            $route->checkpoints()->create([
                'checkpoint_id' => $checkpoint->id,
                'sequence_order' => $index + 1,
                'is_required' => true,
                'photo_required' => false,
            ]);
        }

        $shift = Shift::create([
            'code' => 'S-'.Str::upper(Str::random(5)),
            'name' => 'Shift Test',
            'starts_at' => '00:00',
            'ends_at' => '23:59',
        ]);

        $startsAt = $options['starts_at'] ?? now()->subHour();
        $endsAt = $options['ends_at'] ?? now()->addHours(4);

        $schedule = PatrolSchedule::create([
            'shift_id' => $shift->id,
            'created_by_user_id' => $supervisor->id,
            'duty_date' => $startsAt->toDateString(),
            'starts_at' => $startsAt,
            'ends_at' => $endsAt,
            'early_start_minutes' => $options['early_start_minutes'] ?? 30,
            'late_grace_minutes' => $options['late_grace_minutes'] ?? 30,
            'status' => $options['schedule_status'] ?? ScheduleStatus::Published,
        ]);

        $assignment = ScheduleAssignment::create([
            'schedule_id' => $schedule->id,
            'guard_user_id' => $guard->id,
            'window_start_at' => $startsAt,
            'window_end_at' => $endsAt,
        ]);
        $assignment->routes()->create([
            'route_id' => $route->id,
            'expected_patrol_count' => $options['expected_patrol_count'] ?? 1,
            'sort_order' => 0,
        ]);

        return [
            'assignment' => $assignment,
            'route' => $route,
            'checkpoints' => $checkpoints,
        ];
    }

    /**
     * @return array{0: User, 1: Device, 2: string}
     */
    protected function adminWithDevice(): array
    {
        $user = $this->supervisor();

        $device = Device::create([
            'user_id' => $user->id,
            'device_uuid' => (string) Str::uuid(),
            'device_name' => 'Admin Android',
            'platform' => 'android',
            'status' => 'active',
            'registered_at' => now(),
            'last_seen_at' => now(),
        ]);

        $token = $this->tokenFor($user, ['role:supervisor', 'device:'.$device->id]);

        $this->setPresence($user, 'online', $device);

        return [$user, $device, $token];
    }
}
