<?php

namespace Tests\Feature\Mobile;

use App\Models\Incident;
use App\Models\IncidentRecipient;

class IncidentHistoryTest extends MobileTestCase
{
    public function test_guard_history_shows_all_incidents_filtered_by_date(): void
    {
        [$guard, , $token] = $this->guardWithDevice();
        $other = $this->guardUser();

        $own = $this->incident($guard->id, '2026-12-01 10:00:00');
        $recipientIncident = $this->incident($other->id, '2026-12-05 10:00:00');
        IncidentRecipient::create([
            'incident_id' => $recipientIncident->id,
            'user_id' => $guard->id,
            'queued_at' => now(),
        ]);
        $outside = $this->incident($guard->id, '2026-11-01 10:00:00');
        $foreign = $this->incident($other->id, '2026-12-03 10:00:00');

        $response = $this->withToken($token)
            ->getJson('/api/v1/incidents?from=2026-12-01&to=2026-12-31')
            ->assertOk();

        $ids = array_column($response->json('data'), 'id');
        $this->assertContains($own->id, $ids);
        $this->assertContains($recipientIncident->id, $ids);
        $this->assertContains($foreign->id, $ids);
        $this->assertNotContains($outside->id, $ids);
    }

    public function test_supervisor_history_sees_every_incident(): void
    {
        [, $token] = $this->supervisorWithToken();
        $guard = $this->guardUser();
        $incident = $this->incident($guard->id, '2026-12-02 10:00:00');

        $this->withToken($token)
            ->getJson('/api/v1/incidents?from=2026-12-01&to=2026-12-31')
            ->assertOk()
            ->assertJsonFragment(['id' => $incident->id]);
    }

    private function incident(string $reporterId, string $receivedAt): Incident
    {
        return Incident::create([
            'reporter_user_id' => $reporterId,
            'title' => 'Insiden uji',
            'description' => 'Deskripsi uji',
            'received_at_server' => $receivedAt,
        ]);
    }
}
