<?php

namespace Database\Seeders;

use App\Enums\UserRole;
use App\Enums\UserStatus;
use App\Models\AssignmentRoute;
use App\Models\Building;
use App\Models\Checkpoint;
use App\Models\CheckpointChecklistItem;
use App\Models\Device;
use App\Models\DutySession;
use App\Models\FaceVerification;
use App\Models\Guard;
use App\Models\Incident;
use App\Models\IncidentCategory;
use App\Models\IncidentPriority;
use App\Models\IncidentRecipient;
use App\Models\PatrolChecklistResult;
use App\Models\PatrolEvent;
use App\Models\PatrolRoute;
use App\Models\PatrolSchedule;
use App\Models\PatrolSession;
use App\Models\PatrolSessionCheckpoint;
use App\Models\ScheduleAssignment;
use App\Models\Shift;
use App\Models\User;
use App\Models\Zone;
use Illuminate\Database\Seeder;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\Hash;

/**
 * Demo/operational fixture for local development.
 *
 * Idempotent: safe to run more than once. Never runs in production.
 *   php artisan db:seed --class=DemoDataSeeder
 */
class DemoDataSeeder extends Seeder
{
    public function run(): void
    {
        if (app()->environment('production')) {
            $this->command?->warn('DemoDataSeeder dilewati di production.');

            return;
        }

        $supervisor = User::where('role', UserRole::Supervisor)->first()
            ?? User::create([
                'name' => 'Supervisor Demo',
                'username' => 'supervisor',
                'email' => 'supervisor@example.test',
                'password' => Hash::make('Supervisor#123'),
                'role' => UserRole::Supervisor,
                'status' => UserStatus::Active,
            ]);

        $guards = $this->guards();
        $buildings = $this->buildings();
        $checkpoints = $this->checkpoints();
        $routes = $this->routes($supervisor, $checkpoints);
        $shifts = $this->shifts();
        $this->shiftRoutes($routes, $shifts);
        $this->schedulesAndAssignments($supervisor, $guards, $routes, $shifts);
        $this->activePatrol($guards['guard02'], $routes['R-MALAM']);
        $this->incidents($guards);
    }

    /**
     * @return array<string, User>
     */
    private function guards(): array
    {
        $definitions = [
            'guard01' => ['name' => 'Guard Demo', 'employee_number' => 'DEMO-001'],
            'guard02' => ['name' => 'Siti Rahma', 'employee_number' => 'DEMO-002'],
        ];

        $users = [];

        foreach ($definitions as $username => $definition) {
            $user = User::firstOrCreate(['username' => $username], [
                'name' => $definition['name'],
                'email' => "{$username}@example.test",
                'password' => Hash::make('Guard#12345'),
                'role' => UserRole::Guard,
                'status' => UserStatus::Active,
            ]);

            Guard::firstOrCreate(['user_id' => $user->id], [
                'employee_number' => $definition['employee_number'],
                'hired_at' => now()->subYear()->toDateString(),
            ]);

            Device::where('user_id', $user->id)->where('status', 'active')->first()
                ?? Device::create([
                    'user_id' => $user->id,
                    'device_uuid' => $username === 'guard01'
                        ? '11111111-1111-4111-8111-111111111111'
                        : '22222222-2222-4222-8222-222222222222',
                    'device_name' => 'Demo Android '.$username,
                    'platform' => 'android',
                    'manufacturer' => 'Samsung',
                    'model' => 'SM-G780G',
                    'app_version' => '0.1.0',
                    'status' => 'active',
                    'registered_at' => now(),
                    'last_seen_at' => now(),
                ]);

            $users[$username] = $user;
        }

        return $users;
    }

    /**
     * @return array<string, Building>
     */
    private function buildings(): array
    {
        return [
            'utama' => Building::firstOrCreate(['code' => 'BLD-UTAMA'], ['name' => 'Gedung Utama', 'description' => 'Kantor pusat']),
            'parkir' => Building::firstOrCreate(['code' => 'BLD-PARKIR'], ['name' => 'Gedung Parkir', 'description' => 'Area parkir dan basement']),
        ];
    }

    /**
     * @return array<string, Checkpoint>
     */
    private function checkpoints(): array
    {
        $definitions = [
            ['CP-U1-LOBBY', 'Lobby Utama', 'utama', 'UTAMA-L1', 'Lantai 1', true, true],
            ['CP-U1-PINTU', 'Pintu Darurat', 'utama', 'UTAMA-L1', 'Lantai 1', true, false],
            ['CP-U2-LIFT', 'Lift Lantai 2', 'utama', 'UTAMA-L2', 'Lantai 2', false, true],
            ['CP-U2-ATAP', 'Akses Atap', 'utama', 'UTAMA-L2', 'Lantai 2', true, false],
            ['CP-P1-GERBANG', 'Gerbang Parkir', 'parkir', 'PARKIR-P1', 'Parkir 1', true, false],
            ['CP-P1-RAMP', 'Ramp Masuk', 'parkir', 'PARKIR-P1', 'Parkir 1', false, true],
            ['CP-P2-BASEMENT', 'Basement', 'parkir', 'PARKIR-P2', 'Parkir 2', true, true],
            ['CP-P2-POS', 'Pos Parkir', 'parkir', 'PARKIR-P2', 'Parkir 2', true, false],
        ];

        $zones = [];
        $checkpoints = [];

        foreach ($definitions as [$code, $name, $buildingKey, $zoneCode, $zoneName, $photoRequired, $selfieEligible]) {
            $zone = $zones[$zoneCode] ??= Zone::firstOrCreate(
                ['code' => $zoneCode],
                ['building_id' => $this->buildings()[$buildingKey]->id, 'name' => $zoneName],
            );

            $checkpoint = Checkpoint::firstOrCreate(['code' => $code], [
                'zone_id' => $zone->id,
                'name' => $name,
                'location_description' => "Titik {$name}",
                'gps_required' => true,
                'requires_photo' => $photoRequired,
                'selfie_eligible' => $selfieEligible,
                'gps_radius_m' => 50,
            ]);

            CheckpointChecklistItem::firstOrCreate(['checkpoint_id' => $checkpoint->id, 'item_key' => 'kondisi_aman'], [
                'label' => 'Kondisi aman',
                'is_required' => true,
                'sort_order' => 0,
            ]);
            CheckpointChecklistItem::firstOrCreate(['checkpoint_id' => $checkpoint->id, 'item_key' => 'tidak_ada_kerusakan'], [
                'label' => 'Tidak ada kerusakan',
                'is_required' => false,
                'sort_order' => 1,
            ]);

            $checkpoints[$code] = $checkpoint;
        }

        return $checkpoints;
    }

    /**
     * @param  array<string, Checkpoint>  $checkpoints
     * @return array<string, PatrolRoute>
     */
    private function routes(User $supervisor, array $checkpoints): array
    {
        $definitions = [
            'R-PAGI' => ['Rute Pagi Utama', 'fixed', ['CP-U1-LOBBY', 'CP-U2-LIFT', 'CP-U1-PINTU', 'CP-U2-ATAP']],
            'R-MALAM' => ['Rute Malam', 'flexible', ['CP-P1-GERBANG', 'CP-P2-BASEMENT', 'CP-P2-POS']],
        ];

        $routes = [];

        foreach ($definitions as $code => [$name, $mode, $checkpointCodes]) {
            $route = PatrolRoute::firstOrCreate(['code' => $code], [
                'name' => $name,
                'sequence_mode' => $mode,
                'estimated_duration_minutes' => 30,
                'selfie_min' => 1,
                'selfie_max' => 2,
                'created_by_user_id' => $supervisor->id,
            ]);

            foreach ($checkpointCodes as $index => $checkpointCode) {
                $route->checkpoints()->firstOrCreate(
                    ['checkpoint_id' => $checkpoints[$checkpointCode]->id],
                    ['sequence_order' => $index + 1, 'is_required' => true],
                );
            }

            $routes[$code] = $route;
        }

        return $routes;
    }

    /**
     * @return array<string, Shift>
     */
    private function shifts(): array
    {
        return [
            'pagi' => Shift::firstOrCreate(['code' => 'SH-PAGI'], ['name' => 'Shift Pagi', 'starts_at' => '06:00', 'ends_at' => '14:00']),
            'malam' => Shift::firstOrCreate(['code' => 'SH-MALAM'], ['name' => 'Shift Malam', 'starts_at' => '22:00', 'ends_at' => '06:00', 'crosses_midnight' => true]),
        ];
    }

    /**
     * @param  array<string, PatrolRoute>  $routes
     * @param  array<string, Shift>  $shifts
     */
    private function shiftRoutes(array $routes, array $shifts): void
    {
        $defaults = [
            'pagi' => [['route' => 'R-PAGI', 'target' => 2, 'order' => 0]],
            'malam' => [['route' => 'R-MALAM', 'target' => 1, 'order' => 0]],
        ];

        foreach ($defaults as $shiftKey => $rows) {
            foreach ($rows as $row) {
                $shifts[$shiftKey]->routes()->firstOrCreate(
                    ['route_id' => $routes[$row['route']]->id],
                    ['expected_patrol_count' => $row['target'], 'sort_order' => $row['order']],
                );
            }
        }
    }

    /**
     * @param  array<string, User>  $guards
     * @param  array<string, PatrolRoute>  $routes
     * @param  array<string, Shift>  $shifts
     */
    private function schedulesAndAssignments(User $supervisor, array $guards, array $routes, array $shifts): void
    {
        $plans = [
            ['guard' => 'guard01', 'route' => 'R-PAGI', 'shift' => 'pagi', 'date' => now()->toDateString(), 'start' => '06:00', 'end' => '14:00'],
            ['guard' => 'guard02', 'route' => 'R-MALAM', 'shift' => 'malam', 'date' => now()->addDay()->toDateString(), 'start' => '22:00', 'end' => '06:00'],
        ];

        foreach ($plans as $plan) {
            $dutyDate = Carbon::parse($plan['date']);
            $startsAt = $dutyDate->copy()->setTimeFromTimeString($plan['start']);
            $endsAt = $dutyDate->copy()->setTimeFromTimeString($plan['end']);
            if ($endsAt->lessThanOrEqualTo($startsAt)) {
                $endsAt = $endsAt->addDay();
            }

            $schedule = PatrolSchedule::updateOrCreate(
                ['shift_id' => $shifts[$plan['shift']]->id, 'duty_date' => $plan['date']],
                [
                    'created_by_user_id' => $supervisor->id,
                    'starts_at' => $startsAt,
                    'ends_at' => $endsAt,
                    'early_start_minutes' => 30,
                    'late_grace_minutes' => 30,
                    'status' => 'published',
                ],
            );

            $assignment = ScheduleAssignment::firstOrCreate(
                ['schedule_id' => $schedule->id, 'guard_user_id' => $guards[$plan['guard']]->id],
                [
                    'window_start_at' => $startsAt->copy()->subMinutes(30),
                    'window_end_at' => $endsAt->copy()->addMinutes(30),
                ],
            );

            $assignment->routes()->firstOrCreate(
                ['route_id' => $routes[$plan['route']]->id],
                ['expected_patrol_count' => 1, 'sort_order' => 0],
            );
        }
    }

    private function activePatrol(User $guard, PatrolRoute $route): void
    {
        $device = Device::where('user_id', $guard->id)->where('status', 'active')->first();
        if ($device === null) {
            return;
        }

        // Reuse an existing active duty: a guard may only have one at a time.
        $duty = DutySession::where('guard_user_id', $guard->id)
            ->where('status', 'active')
            ->first();

        if ($duty === null) {
            $assignment = ScheduleAssignment::where('guard_user_id', $guard->id)->latest('created_at')->first();
            if ($assignment === null) {
                return;
            }

            $duty = DutySession::create([
                'assignment_id' => $assignment->id,
                'guard_user_id' => $guard->id,
                'device_id' => $device->id,
                'check_in_server_at' => now()->subHour(),
                'status' => 'active',
            ]);
        }

        $assignmentRoute = AssignmentRoute::query()
            ->where('assignment_id', $duty->assignment_id)
            ->where('route_id', $route->id)
            ->first();

        $session = PatrolSession::where('duty_session_id', $duty->id)
            ->where('status', 'in_progress')
            ->first()
            ?? PatrolSession::create([
                'duty_session_id' => $duty->id,
                'guard_user_id' => $guard->id,
                'assignment_id' => $duty->assignment_id,
                'assignment_route_id' => $assignmentRoute?->id,
                'route_id' => $route->id,
                'route_version_snapshot' => $route->version,
                'run_number' => 1,
                'sequence_mode_snapshot' => $route->sequence_mode->value,
                'started_at_server' => now()->subMinutes(45),
                'status' => 'in_progress',
            ]);

        $routeCheckpoints = $route->checkpoints()->with('checkpoint.zone.building')->orderBy('sequence_order')->get();

        foreach ($routeCheckpoints as $index => $routeCheckpoint) {
            $checkpoint = $routeCheckpoint->checkpoint;
            $visited = $index === 0;

            $sessionCheckpoint = PatrolSessionCheckpoint::firstOrCreate(
                ['patrol_session_id' => $session->id, 'checkpoint_id' => $checkpoint->id],
                [
                    'source_route_checkpoint_id' => $routeCheckpoint->id,
                    'checkpoint_code_snapshot' => $checkpoint->code,
                    'checkpoint_name_snapshot' => $checkpoint->name,
                    'zone_name_snapshot' => $checkpoint->zone?->name,
                    'building_name_snapshot' => $checkpoint->zone?->building?->name,
                    'planned_order' => $routeCheckpoint->sequence_order,
                    'is_required' => $routeCheckpoint->is_required,
                    'photo_required' => (bool) $routeCheckpoint->photo_required,
                    'minimum_dwell_seconds' => (int) $routeCheckpoint->minimum_dwell_seconds,
                    'status' => $visited ? 'visited' : 'pending',
                    'visited_at_device' => $visited ? now()->subMinutes(30) : null,
                    'visit_count' => $visited ? 1 : 0,
                ],
            );

            if (! $visited) {
                continue;
            }

            $event = PatrolEvent::firstOrCreate(['patrol_session_id' => $session->id, 'local_sequence' => 1], [
                'duty_session_id' => $duty->id,
                'session_checkpoint_id' => $sessionCheckpoint->id,
                'checkpoint_id' => $checkpoint->id,
                'actor_user_id' => $guard->id,
                'device_id' => $device->id,
                'event_type' => 'checkpoint.scanned',
                'validation_status' => 'valid',
                'occurred_at_device' => now()->subMinutes(30),
                'received_at_server' => now()->subMinutes(29),
                'latitude' => -6.2,
                'longitude' => 106.8,
                'gps_accuracy_m' => 8.5,
                'payload' => ['data' => ['results' => [['item_key' => 'kondisi_aman', 'result' => 'pass']]]],
            ]);

            PatrolChecklistResult::firstOrCreate(
                ['session_checkpoint_id' => $sessionCheckpoint->id, 'item_key_snapshot' => 'kondisi_aman'],
                [
                    'item_key_snapshot' => 'kondisi_aman',
                    'label_snapshot' => 'Kondisi aman',
                    'result' => 'pass',
                    'checked_at_device' => now()->subMinutes(30),
                ],
            );

            FaceVerification::firstOrCreate(['patrol_event_id' => $event->id, 'purpose' => 'random_selfie'], [
                'guard_user_id' => $guard->id,
                'device_id' => $device->id,
                'duty_session_id' => $duty->id,
                'patrol_session_id' => $session->id,
                'result' => 'manual_review',
                'liveness_result' => 'passed',
                'model_version' => 'demo-model',
                'threshold_profile' => 'default',
                'performed_at_device' => now()->subMinutes(30),
                'received_at_server' => now()->subMinutes(29),
                'review_status' => 'pending',
            ]);
        }
    }

    /**
     * @param  array<string, User>  $guards
     */
    private function incidents(array $guards): void
    {
        $urgent = IncidentPriority::where('code', 'urgent')->first();
        $medium = IncidentPriority::where('code', 'medium')->first();
        $suspicious = IncidentCategory::where('code', 'SUSPICIOUS')->first();

        $first = Incident::firstOrCreate(['report_number' => 'INS/DEMO/001'], [
            'reporter_user_id' => $guards['guard01']->id,
            'priority_id' => $urgent?->id,
            'category_id' => $suspicious?->id,
            'title' => 'Pintu darurat terbuka',
            'description' => 'Pintu darurat lantai 1 ditemukan terbuka tanpa pengawalan.',
            'status' => 'submitted',
            'received_at_server' => now()->subMinutes(20),
        ]);

        IncidentRecipient::firstOrCreate(['incident_id' => $first->id, 'user_id' => $guards['guard01']->id], [
            'notification_status' => 'sent',
            'queued_at' => now()->subMinutes(20),
            'sent_at' => now()->subMinutes(20),
            'acknowledged_at' => now()->subMinutes(15),
            'acknowledgement_note' => 'Saya cek sekarang.',
        ]);
        IncidentRecipient::firstOrCreate(['incident_id' => $first->id, 'user_id' => $guards['guard02']->id], [
            'notification_status' => 'sent',
            'queued_at' => now()->subMinutes(20),
            'sent_at' => now()->subMinutes(20),
        ]);

        $second = Incident::firstOrCreate(['report_number' => 'INS/DEMO/002'], [
            'reporter_user_id' => $guards['guard02']->id,
            'priority_id' => $medium?->id,
            'title' => 'Lampu koridor mati',
            'description' => 'Koridor basement gelap, perlu penggantian lampu.',
            'status' => 'resolved',
            'received_at_server' => now()->subHours(5),
            'resolved_at' => now()->subHours(4),
        ]);

        Incident::firstOrCreate(['report_number' => 'INS/DEMO/003'], [
            'reporter_user_id' => $guards['guard01']->id,
            'priority_id' => $medium?->id,
            'title' => 'Orang tak dikenal di parkir',
            'description' => 'Satu orang tanpa identitas terlihat di area parkir.',
            'status' => 'in_progress',
            'received_at_server' => now()->subHours(2),
        ]);
    }
}
