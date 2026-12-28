<?php

namespace Tests\Feature\Mobile;

use App\Models\Building;
use App\Models\Checkpoint;
use App\Models\PatrolRoute;
use App\Models\Zone;

class AdminMobileAccessTest extends MobileTestCase
{
    public function test_admin_account_can_bind_device_at_login_and_load_mobile_guard_data(): void
    {
        $admin = $this->supervisor([
            'username' => 'admin-mobile',
            'password' => 'secret-password',
        ]);
        ['assignment' => $assignment] = $this->publishedAssignment($admin);

        $login = $this->postJson('/api/v1/auth/login', [
            'login' => 'admin-mobile',
            'password' => 'secret-password',
            'device' => [
                'device_uuid' => '7b5c4760-5d6b-4c74-8f5f-0dbb395e5b8f',
                'device_name' => 'Admin Phone',
                'platform' => 'android',
            ],
        ])
            ->assertOk()
            ->assertJsonPath('user.role', 'supervisor')
            ->assertJsonPath('device.status', 'active');

        $deviceId = $login->json('device.id');
        $token = $login->json('token');

        $this->assertDatabaseHas('devices', [
            'id' => $deviceId,
            'user_id' => $admin->id,
            'status' => 'active',
        ]);
        $this->assertContains('role:supervisor', $login->json('abilities'));
        $this->assertContains('device:'.$deviceId, $login->json('abilities'));

        $this->withToken($token)
            ->getJson('/api/v1/bootstrap')
            ->assertOk()
            ->assertJsonPath('user.role', 'supervisor')
            ->assertJsonPath('assignments.0.id', $assignment->id);

        $this->withToken($token)
            ->getJson('/api/v1/my/schedules')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.id', $assignment->id);

        $this->withToken($token)
            ->getJson('/api/v1/presence')
            ->assertOk();
    }

    public function test_admin_device_registration_endpoint_accepts_supervisor_role(): void
    {
        $admin = $this->supervisor();
        $token = $this->tokenFor($admin, ['role:supervisor']);

        $this->withToken($token)->postJson('/api/v1/devices/register', [
            'device_uuid' => 'f4e4d4c4-2222-4333-8444-555566667777',
            'device_name' => 'Registered Admin Device',
            'platform' => 'android',
        ])
            ->assertCreated();

        $this->assertDatabaseHas('devices', [
            'user_id' => $admin->id,
            'device_name' => 'Registered Admin Device',
            'status' => 'active',
        ]);
    }

    public function test_admin_with_bound_device_can_run_the_mobile_guard_workflow(): void
    {
        [$admin, $device, $token] = $this->adminWithDevice();
        ['assignment' => $assignment] = $this->publishedAssignment($admin);

        $dutyId = $this->withToken($token)
            ->postJson('/api/v1/duty-sessions/start', ['assignment_id' => $assignment->id])
            ->assertCreated()
            ->json('data.id');

        $patrolId = $this->withToken($token)
            ->postJson('/api/v1/patrol-sessions', ['duty_session_id' => $dutyId])
            ->assertCreated()
            ->json('data.id');

        $this->withToken($token)
            ->getJson("/api/v1/patrol-sessions/{$patrolId}")
            ->assertOk();

        $this->withToken($token)
            ->postJson('/api/v1/face-verifications', [
                'purpose' => 'random_selfie',
                'result' => 'passed',
                'liveness_result' => 'passed',
                'performed_at_device' => now()->toIso8601String(),
            ])
            ->assertCreated();

        $this->withToken($token)
            ->getJson('/api/v1/sync/status')
            ->assertOk()
            ->assertJsonPath('data.device_id', $device->id);

        $this->withToken($token)
            ->getJson('/api/v1/sync/pull?cursor=0')
            ->assertOk();

        $this->assertDatabaseHas('duty_sessions', [
            'id' => $dutyId,
            'guard_user_id' => $admin->id,
            'device_id' => $device->id,
        ]);
    }

    public function test_schedule_assignment_rejects_admin_but_incident_assignment_still_accepts_admin(): void
    {
        [$supervisor, $supervisorToken] = $this->supervisorWithToken();
        $admin = $this->supervisor();
        $guard = $this->guardUser();

        $building = Building::create(['code' => 'BLD-ADM', 'name' => 'Gedung Admin']);
        $zone = Zone::create(['building_id' => $building->id, 'code' => 'Z-ADM', 'name' => 'Zona Admin']);
        $checkpoint = Checkpoint::create(['zone_id' => $zone->id, 'code' => 'CP-ADM', 'name' => 'Titik Admin']);
        $route = PatrolRoute::create([
            'code' => 'R-ADM',
            'name' => 'Rute Admin',
            'sequence_mode' => 'fixed',
            'created_by_user_id' => $supervisor->id,
        ]);
        $route->checkpoints()->create([
            'checkpoint_id' => $checkpoint->id,
            'sequence_order' => 1,
        ]);

        $shiftId = $this->withToken($supervisorToken)->postJson('/api/v1/admin/shifts', [
            'code' => 'PAGI-ADM',
            'name' => 'Shift Pagi Admin',
            'starts_at' => '08:00',
            'ends_at' => '16:00',
            'routes' => [
                ['route_id' => $route->id, 'expected_patrol_count' => 1],
            ],
        ])->assertCreated()->json('data.id');

        // Patrol schedule assignment is Security-only.
        $this->withToken($supervisorToken)->postJson('/api/v1/admin/schedules', [
            'shift_id' => $shiftId,
            'duty_date' => now()->addDay()->toDateString(),
            'status' => 'published',
            'guard_user_ids' => [$admin->id],
        ])->assertStatus(422)->assertJsonValidationErrors('guard_user_ids');

        $secondScheduleId = $this->withToken($supervisorToken)->postJson('/api/v1/admin/schedules', [
            'shift_id' => $shiftId,
            'duty_date' => now()->addDays(2)->toDateString(),
            'status' => 'published',
            'guard_user_ids' => [$guard->id],
        ])->assertCreated()->json('data.id');

        $this->withToken($supervisorToken)->postJson('/api/v1/admin/assignments', [
            'schedule_id' => $secondScheduleId,
            'guard_user_id' => $admin->id,
            'route_id' => $route->id,
        ])->assertStatus(422)->assertJsonPath('code', 'INVALID_GUARD');

        $incidentId = $this->withToken($supervisorToken)
            ->postJson('/api/v1/incidents', ['title' => 'Insiden admin', 'description' => 'Uji penugasan admin'])
            ->assertCreated()
            ->json('data.id');

        $this->withToken($supervisorToken)->postJson("/api/v1/admin/incidents/{$incidentId}/assignments", [
            'assigned_to_user_id' => $admin->id,
        ])
            ->assertCreated()
            ->assertJsonPath('data.assigned_to_user_id', $admin->id);
    }
}
