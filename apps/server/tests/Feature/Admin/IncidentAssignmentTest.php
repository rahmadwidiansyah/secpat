<?php

namespace Tests\Feature\Admin;

use Tests\Feature\ApiTestCase;

class IncidentAssignmentTest extends ApiTestCase
{
    public function test_supervisor_can_list_and_update_an_assignment(): void
    {
        [$reporter, $reporterToken] = $this->guardWithToken();
        $incidentId = $this->withToken($reporterToken)
            ->postJson('/api/v1/incidents', ['title' => 'x', 'description' => 'y'])
            ->assertCreated()->json('data.id');

        [$supervisor, $supervisorToken] = $this->supervisorWithToken();
        $guard = $this->guardUser();

        $assignmentId = $this->withToken($supervisorToken)
            ->postJson("/api/v1/admin/incidents/{$incidentId}/assignments", [
                'assigned_to_user_id' => $guard->id,
            ])->assertCreated()->json('data.id');

        $this->withToken($supervisorToken)
            ->getJson("/api/v1/admin/incidents/{$incidentId}/assignments")
            ->assertOk()
            ->assertJsonPath('data.0.id', $assignmentId)
            ->assertJsonPath('data.0.status', 'assigned');

        $this->withToken($supervisorToken)
            ->patchJson("/api/v1/admin/incidents/{$incidentId}/assignments/{$assignmentId}", [
                'status' => 'in_progress',
            ])
            ->assertOk()
            ->assertJsonPath('data.status', 'in_progress');

        $this->assertDatabaseHas('incident_assignments', [
            'id' => $assignmentId,
            'status' => 'in_progress',
        ]);
    }

    public function test_completing_an_assignment_requires_a_note_and_records_it(): void
    {
        [$reporter, $reporterToken] = $this->guardWithToken();
        $incidentId = $this->withToken($reporterToken)
            ->postJson('/api/v1/incidents', ['title' => 'x', 'description' => 'y'])
            ->assertCreated()->json('data.id');

        [, $supervisorToken] = $this->supervisorWithToken();
        $assignmentId = $this->withToken($supervisorToken)
            ->postJson("/api/v1/admin/incidents/{$incidentId}/assignments", [
                'assigned_to_user_id' => $this->guardUser()->id,
            ])->assertCreated()->json('data.id');

        $this->withToken($supervisorToken)
            ->patchJson("/api/v1/admin/incidents/{$incidentId}/assignments/{$assignmentId}", [
                'status' => 'completed',
            ])
            ->assertStatus(422)
            ->assertJsonPath('code', 'ASSIGNMENT_NOTE_REQUIRED');

        $this->withToken($supervisorToken)
            ->patchJson("/api/v1/admin/incidents/{$incidentId}/assignments/{$assignmentId}", [
                'status' => 'completed',
                'note' => 'Petugas sudah mengecek lokasi.',
            ])
            ->assertOk()
            ->assertJsonPath('data.status', 'completed');

        $this->assertDatabaseHas('incident_actions', [
            'incident_id' => $incidentId,
            'action_type' => 'assignment_status_changed',
            'note' => 'Petugas sudah mengecek lokasi.',
        ]);
    }

    public function test_assignment_from_another_incident_is_rejected(): void
    {
        [$reporter, $reporterToken] = $this->guardWithToken();
        $firstId = $this->withToken($reporterToken)
            ->postJson('/api/v1/incidents', ['title' => 'first', 'description' => 'y'])
            ->assertCreated()->json('data.id');
        $secondId = $this->withToken($reporterToken)
            ->postJson('/api/v1/incidents', ['title' => 'second', 'description' => 'y'])
            ->assertCreated()->json('data.id');

        [, $supervisorToken] = $this->supervisorWithToken();
        $assignmentId = $this->withToken($supervisorToken)
            ->postJson("/api/v1/admin/incidents/{$firstId}/assignments", [
                'assigned_to_user_id' => $this->guardUser()->id,
            ])->assertCreated()->json('data.id');

        $this->withToken($supervisorToken)
            ->patchJson("/api/v1/admin/incidents/{$secondId}/assignments/{$assignmentId}", [
                'status' => 'completed',
            ])
            ->assertNotFound();
    }

    public function test_assign_accepts_admin_and_rejects_inactive_and_duplicate(): void
    {
        [$reporter, $reporterToken] = $this->guardWithToken();
        $incidentId = $this->withToken($reporterToken)
            ->postJson('/api/v1/incidents', ['title' => 'x', 'description' => 'y'])
            ->assertCreated()->json('data.id');

        [$supervisor, $supervisorToken] = $this->supervisorWithToken();
        $admin = $this->supervisor();

        $this->withToken($supervisorToken)
            ->postJson("/api/v1/admin/incidents/{$incidentId}/assignments", [
                'assigned_to_user_id' => $admin->id,
            ])->assertCreated()->assertJsonPath('data.assigned_to_user_id', $admin->id);

        $inactive = $this->guardUser(['status' => 'inactive']);
        $this->withToken($supervisorToken)
            ->postJson("/api/v1/admin/incidents/{$incidentId}/assignments", [
                'assigned_to_user_id' => $inactive->id,
            ])->assertStatus(422);

        $guard = $this->guardUser();
        $this->withToken($supervisorToken)
            ->postJson("/api/v1/admin/incidents/{$incidentId}/assignments", [
                'assigned_to_user_id' => $guard->id,
            ])->assertCreated();

        $this->withToken($supervisorToken)
            ->postJson("/api/v1/admin/incidents/{$incidentId}/assignments", [
                'assigned_to_user_id' => $guard->id,
            ])->assertStatus(422);
    }
}
