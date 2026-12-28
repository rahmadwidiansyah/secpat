<?php

namespace App\Jobs;

use App\Models\Incident;
use App\Support\Push\PushDeliveryException;
use App\Support\Push\PushMessage;
use App\Support\Push\PushSender;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Queue\Queueable;
use Illuminate\Support\Facades\Log;

/**
 * Delivers the urgent broadcast to each snapshotted recipient and records the
 * outcome per recipient so the dashboard can see undelivered alerts.
 */
class DispatchUrgentIncidentPush implements ShouldQueue
{
    use Queueable;

    public function __construct(public readonly string $incidentId) {}

    public function handle(PushSender $sender): void
    {
        $incident = Incident::query()
            ->with('recipients.user.devices')
            ->find($this->incidentId);

        if ($incident === null) {
            return;
        }

        foreach ($incident->recipients as $recipient) {
            $device = $recipient->user?->devices
                ->firstWhere('id', $recipient->device_id)
                ?? $recipient->user?->devices
                    ->first(fn ($device) => $device->status === 'active' && filled($device->fcm_token));

            if ($device === null || blank($device->fcm_token)) {
                Log::info('urgent_push_skipped_no_token', [
                    'incident_id' => $incident->id,
                    'user_id' => $recipient->user_id,
                ]);

                continue;
            }

            try {
                $messageId = $sender->send(new PushMessage(
                    token: $device->fcm_token,
                    title: 'Insiden URGENT',
                    body: $incident->title,
                    data: [
                        'type' => 'urgent_incident',
                        'incident_id' => $incident->id,
                        'report_number' => $incident->report_number,
                    ],
                    urgent: true,
                    dataOnly: (bool) $device->supports_native_urgent_push,
                ));

                $recipient->forceFill([
                    'notification_status' => 'sent',
                    'provider_message_id' => $messageId,
                    'sent_at' => now(),
                ])->save();
            } catch (PushDeliveryException $e) {
                $recipient->forceFill(['notification_status' => 'failed'])->save();

                Log::warning('urgent_push_failed', [
                    'incident_id' => $incident->id,
                    'user_id' => $recipient->user_id,
                    'status' => $e->httpStatus,
                    'provider_status' => $e->providerStatus,
                ]);
            }
        }
    }
}
