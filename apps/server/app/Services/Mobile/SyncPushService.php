<?php

namespace App\Services\Mobile;

use App\Exceptions\ApiException;
use App\Models\Device;
use App\Models\PatrolSession;
use App\Models\User;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Validator;
use Illuminate\Support\Str;

class SyncPushService
{
    public const MAX_EVENTS = 100;

    public function __construct(private readonly EventIngestionService $events) {}

    /**
     * @param  array<string, mixed>  $data
     * @return array<string, mixed>
     */
    public function push(User $actor, Device $device, array $data): array
    {
        if (($data['device_id'] ?? null) !== $device->id) {
            throw new ApiException('DEVICE_MISMATCH', 403);
        }

        $events = array_slice($data['events'] ?? [], 0, self::MAX_EVENTS);
        $results = [];

        foreach ($events as $event) {
            $results[] = $this->pushOne($actor, $device, $event);
        }

        return [
            'sync_batch_id' => $data['sync_batch_id'],
            'server_time' => now()->toIso8601ZuluString(),
            'results' => $results,
            'next_pull_cursor' => $this->latestCursor(),
        ];
    }

    /**
     * @param  array<string, mixed>  $event
     * @return array<string, mixed>
     */
    private function pushOne(User $actor, Device $device, array $event): array
    {
        $validator = Validator::make($event, [
            'event_id' => ['required', 'uuid'],
            'event_type' => ['required', 'string', 'max:60'],
            'schema_version' => ['nullable', 'integer', 'min:1'],
            'local_sequence' => ['required', 'integer', 'min:1'],
            'occurred_at' => ['nullable', 'date'],
            'recorded_at_device' => ['nullable', 'date'],
            'device_timezone' => ['nullable', 'string'],
            'context' => ['nullable', 'array'],
            'data' => ['required', 'array'],
            'payload_hash' => ['nullable', 'string'],
        ]);

        if ($validator->fails()) {
            return [
                'event_id' => $event['event_id'] ?? null,
                'status' => 'rejected',
                'error_code' => 'INVALID_EVENT',
                'retryable' => false,
                'errors' => $validator->errors()->toArray(),
            ];
        }

        $eventId = $event['event_id'];
        $patrolSessionId = $event['context']['patrol_session_id'] ?? null;

        if (! is_string($patrolSessionId) || ! Str::isUuid($patrolSessionId)) {
            return $this->rejected($eventId, 'MISSING_PATROL_SESSION');
        }

        $session = PatrolSession::find($patrolSessionId);

        if ($session === null) {
            return $this->rejected($eventId, 'PATROL_SESSION_NOT_FOUND');
        }

        // Per-event isolation: a single bad event never fails the whole batch.
        try {
            $result = $this->events->ingest($actor, $device, $session, $event);
        } catch (ApiException $e) {
            return $this->rejected($eventId, $e->errorCode, $e->status >= 500 || $e->status === 429);
        } catch (\Throwable $e) {
            return $this->rejected($eventId, 'RETRYABLE_ERROR', true);
        }

        $payload = $result['body']['data'];

        if (($payload['status'] ?? null) === 'duplicate') {
            return [
                'event_id' => $eventId,
                'server_event_id' => $payload['server_event_id'] ?? null,
                'status' => 'duplicate',
                'original_server_received_at' => $payload['received_at'] ?? null,
                'retryable' => false,
            ];
        }

        if (($payload['status'] ?? null) === 'rejected') {
            return $this->rejected($eventId, $payload['error_code'] ?? 'REJECTED');
        }

        return [
            'event_id' => $eventId,
            'server_event_id' => $payload['server_event_id'] ?? null,
            'status' => 'accepted',
            'server_received_at' => $payload['received_at'] ?? null,
            'server_change_id' => $payload['server_change_id'] ?? null,
            'retryable' => false,
        ];
    }

    /**
     * @return array<string, mixed>
     */
    private function rejected(string $eventId, string $code, bool $retryable = false): array
    {
        return [
            'event_id' => $eventId,
            'status' => $retryable ? 'retryable_error' : 'rejected',
            'error_code' => $code,
            'retryable' => $retryable,
        ];
    }

    private function latestCursor(): int
    {
        return (int) DB::table('sync_changes')->max('cursor');
    }
}
