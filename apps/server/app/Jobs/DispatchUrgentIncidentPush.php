<?php

namespace App\Jobs;

use App\Models\Incident;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Queue\Queueable;

/**
 * FCM queue placeholder.
 *
 * Recipients are snapshotted synchronously at incident receipt; the actual
 * FCM delivery (high-priority push to active devices, notification_status
 * tracking, sent_at/failed updates) is intentionally deferred. This job only
 * marks intent so the pipeline shape is in place.
 */
class DispatchUrgentIncidentPush implements ShouldQueue
{
    use Queueable;

    public function __construct(public readonly string $incidentId) {}

    public function handle(): void
    {
        $incident = Incident::find($this->incidentId);

        if ($incident === null) {
            return;
        }

        // TODO(FCM): dispatch high-priority push to each incident_recipients
        // device fcm_token; update notification_status queued -> sent/failed.
    }
}
