<?php

namespace App\Services\Mobile;

use App\Enums\DeviceStatus;
use App\Enums\UserStatus;
use App\Exceptions\ApiException;
use App\Jobs\DispatchUrgentIncidentPush;
use App\Models\Device;
use App\Models\DutySession;
use App\Models\GuardPresence;
use App\Models\Incident;
use App\Models\IncidentAction;
use App\Models\IncidentActionMedia;
use App\Models\IncidentAssignment;
use App\Models\IncidentAttachment;
use App\Models\IncidentCategory;
use App\Models\IncidentPriority;
use App\Models\IncidentRecipient;
use App\Models\MediaAsset;
use App\Models\User;
use App\Support\AuditLogger;
use Illuminate\Database\QueryException;
use Illuminate\Support\Carbon;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

class IncidentService
{
    public const STATUSES = ['submitted', 'verified', 'in_progress', 'resolved', 'closed', 'rejected'];

    /**
     * Proposed transition matrix from the UX blueprint. It is intentionally
     * not enforced until Q-01 is approved by the product owner.
     *
     * @var array<string, list<string>>
     */
    public const TRANSITIONS = [
        'submitted' => ['verified', 'rejected'],
        'verified' => ['in_progress', 'rejected'],
        'in_progress' => ['resolved'],
        'resolved' => ['closed', 'in_progress'],
        'closed' => ['in_progress'],
        'rejected' => ['submitted'],
    ];

    public function __construct(private readonly SyncChangeRecorder $changes) {}

    /**
     * @param  array<string, mixed>  $data
     */
    public function create(User $reporter, array $data, ?User $actor = null): Incident
    {
        $priority = $this->resolvePriority($data['priority'] ?? $data['priority_id'] ?? null);
        $category = $this->resolveCategory($data['category'] ?? $data['category_id'] ?? null);

        $receivedAt = now();

        $incident = DB::transaction(function () use ($reporter, $data, $priority, $category, $receivedAt) {
            $reportNumber = $this->nextReportNumber($receivedAt->format('Y'), $receivedAt->format('m'));

            $incident = Incident::create([
                'report_number' => $reportNumber,
                'reporter_user_id' => $reporter->id,
                'duty_session_id' => $data['duty_session_id'] ?? null,
                'patrol_session_id' => $data['patrol_session_id'] ?? null,
                'category_id' => $category?->id,
                'priority_id' => $priority?->id,
                'building_id' => $data['building_id'] ?? null,
                'zone_id' => $data['zone_id'] ?? null,
                'checkpoint_id' => $data['checkpoint_id'] ?? null,
                'room_id' => $data['room_id'] ?? null,
                'title' => $data['title'],
                'description' => $data['description'],
                'status' => 'submitted',
                'occurred_at_device' => $data['occurred_at_device'] ?? null,
                'reported_at_device' => $data['reported_at_device'] ?? $data['occurred_at_device'] ?? null,
                'received_at_server' => $receivedAt,
                'latitude' => $data['latitude'] ?? null,
                'longitude' => $data['longitude'] ?? null,
                'gps_accuracy_m' => $data['gps_accuracy_m'] ?? null,
            ]);

            foreach ($data['media_ids'] ?? [] as $mediaId) {
                $media = MediaAsset::find($mediaId);

                if ($media !== null
                    && $media->uploaded_by_user_id === $reporter->id
                    && $media->storage_status === 'stored') {
                    IncidentAttachment::create([
                        'incident_id' => $incident->id,
                        'media_asset_id' => $media->id,
                        'attachment_type' => 'incident_photo',
                    ]);
                }
            }

            // Server-authoritative urgent broadcast snapshot.
            if ($priority?->broadcast_to_on_duty) {
                $this->snapshotUrgentRecipients($incident, $receivedAt);
                DispatchUrgentIncidentPush::dispatch($incident->id);
            }

            $this->recordIncidentChange($incident);

            return $incident;
        });

        AuditLogger::log('incident.created', $incident, [], [
            'report_number' => $incident->report_number,
            'priority' => $priority?->code,
        ], $actor ?? $reporter);

        return $incident->fresh(['category', 'priority', 'recipients']);
    }

    /**
     * SOS: an urgent alert broadcast to every guard whose On Duty presence is
     * fresh, not only to guards with an active duty session. Reuses the urgent
     * incident pipeline so the phone plays its buzzer and the inbox shows it.
     *
     * @param  array<string, mixed>  $data
     */
    public function sos(User $reporter, array $data = []): Incident
    {
        $priority = IncidentPriority::query()
            ->where('broadcast_to_on_duty', true)
            ->orderByDesc('severity_order')
            ->first();

        if ($priority === null) {
            throw new ApiException('URGENT_PRIORITY_MISSING', 422);
        }

        $receivedAt = now();
        $alerted = false;
        $isRepeat = false;

        $incident = DB::transaction(function () use ($reporter, $data, $priority, $receivedAt, &$alerted, &$isRepeat) {
            User::query()->whereKey($reporter->id)->lockForUpdate()->first();

            $existing = Incident::query()
                ->where('reporter_user_id', $reporter->id)
                ->where('priority_id', $priority->id)
                ->where('title', 'SOS: butuh bantuan')
                ->whereNotIn('status', ['resolved', 'closed', 'rejected'])
                ->latest('received_at_server')
                ->lockForUpdate()
                ->first();

            if ($existing !== null) {
                $isRepeat = true;
                $update = [
                    'description' => $data['note'] ?? $existing->description,
                    'duty_session_id' => $data['duty_session_id'] ?? $existing->duty_session_id,
                    'occurred_at_device' => $data['occurred_at_device'] ?? $existing->occurred_at_device,
                    'reported_at_device' => $data['occurred_at_device'] ?? $existing->reported_at_device,
                ];

                $hasLocationUpdate = false;
                foreach (['latitude', 'longitude', 'gps_accuracy_m'] as $field) {
                    if (array_key_exists($field, $data) && $data[$field] !== null) {
                        $update[$field] = $data[$field];
                        $hasLocationUpdate = true;
                    }
                }

                $existing->forceFill($update);

                $recipientCount = $this->countPushableRecipients($existing);
                $lastAlertedAt = $existing->last_alerted_at;
                $cooldownElapsed = $lastAlertedAt === null
                    || $lastAlertedAt->lte($receivedAt->copy()->subSeconds(60));
                $shouldAlert = $cooldownElapsed || $recipientCount === 0;

                if ($shouldAlert) {
                    $existing->save();
                    $this->snapshotPresenceRecipients($existing, $reporter);
                    IncidentRecipient::query()
                        ->where('incident_id', $existing->id)
                        ->update([
                            'acknowledged_at' => null,
                            'acknowledgement_note' => null,
                        ]);
                    $existing->forceFill(['last_alerted_at' => $receivedAt])->save();
                    DispatchUrgentIncidentPush::dispatch($existing->id);
                    $this->recordIncidentChange($existing->fresh());
                    $alerted = true;

                    AuditLogger::log('incident.sos_repeat', $existing, [], [
                        'report_number' => $existing->report_number,
                        'alerted' => true,
                        'recipient_count' => $this->countPushableRecipients($existing),
                    ], $reporter);

                    return $existing;
                }

                $existing->save();
                if ($hasLocationUpdate || $existing->wasChanged()) {
                    $this->recordIncidentChange($existing->fresh());
                }

                $alerted = false;

                return $existing;
            }

            $incident = Incident::create([
                'report_number' => $this->nextReportNumber($receivedAt->format('Y'), $receivedAt->format('m')),
                'reporter_user_id' => $reporter->id,
                'duty_session_id' => $data['duty_session_id'] ?? null,
                'priority_id' => $priority->id,
                'title' => 'SOS: butuh bantuan',
                'description' => $data['note'] ?? 'SOS dipicu dari perangkat satpam.',
                'status' => 'submitted',
                'occurred_at_device' => $data['occurred_at_device'] ?? null,
                'reported_at_device' => $data['occurred_at_device'] ?? null,
                'received_at_server' => $receivedAt,
                'last_alerted_at' => $receivedAt,
                'latitude' => $data['latitude'] ?? null,
                'longitude' => $data['longitude'] ?? null,
                'gps_accuracy_m' => $data['gps_accuracy_m'] ?? null,
            ]);

            $this->snapshotPresenceRecipients($incident, $reporter);
            DispatchUrgentIncidentPush::dispatch($incident->id);
            $this->recordIncidentChange($incident);
            $alerted = true;

            return $incident;
        });

        if (! $isRepeat) {
            AuditLogger::log('incident.sos', $incident, [], [
                'report_number' => $incident->report_number,
            ], $reporter);
        }

        $fresh = $incident->fresh(['category', 'priority', 'recipients']);
        $fresh->setAttribute('recipient_count', $this->countPushableRecipients($fresh));
        $fresh->setAttribute('alerted', $alerted);

        return $fresh;
    }

    private function countPushableRecipients(Incident $incident): int
    {
        return IncidentRecipient::query()
            ->where('incident_id', $incident->id)
            ->whereHas('user.devices', function ($query) {
                $query->where('status', DeviceStatus::Active->value)
                    ->whereNotNull('fcm_token')
                    ->where('fcm_token', '!=', '');
            })
            ->count();
    }

    /**
     * Recipients for SOS come from On Duty presence, never from the patrol
     * state: a guard who is online but not patrolling must still be buzzed.
     */
    private function snapshotPresenceRecipients(Incident $incident, User $reporter): void
    {
        $presences = GuardPresence::query()
            ->where('status', 'online')
            ->where('last_seen_at', '>=', now()->subMinutes(GuardPresence::ONLINE_WINDOW_MINUTES))
            ->get();

        foreach ($presences as $presence) {
            if ($presence->user_id === $reporter->id) {
                continue;
            }

            $device = Device::query()
                ->where('user_id', $presence->user_id)
                ->where('status', DeviceStatus::Active->value)
                ->when($presence->device_id, fn ($query, $id) => $query->where('id', $id))
                ->first()
                ?? Device::query()
                    ->where('user_id', $presence->user_id)
                    ->where('status', DeviceStatus::Active->value)
                    ->first();

            IncidentRecipient::updateOrCreate(
                ['incident_id' => $incident->id, 'user_id' => $presence->user_id],
                [
                    'duty_session_id' => null,
                    'device_id' => $device?->id,
                    'notification_status' => 'queued',
                    'queued_at' => now(),
                ],
            );
        }
    }

    /**
     * @return Collection<int, Incident>
     */
    /**
     * @param  array<string, mixed>  $filters
     */
    public function list(User $user, array $filters = [])
    {
        $query = Incident::query()
            ->with(['category', 'priority', 'reporter:id,name'])
            ->withCount([
                'recipients',
                'recipients as recipients_acknowledged_count' => fn ($q) => $q->whereNotNull('acknowledged_at'),
            ])
            ->with(['recipients' => fn ($q) => $q->where('user_id', $user->id)])
            ->orderByDesc('received_at_server');

        $query
            ->when($filters['from'] ?? null, fn ($query, $from) => $query->whereDate('received_at_server', '>=', $from))
            ->when($filters['to'] ?? null, fn ($query, $to) => $query->whereDate('received_at_server', '<=', $to))
            ->when($filters['status'] ?? null, fn ($query, $status) => $query->where('status', $status))
            ->when($filters['priority_id'] ?? null, fn ($query, $id) => $query->where('priority_id', $id))
            ->when($filters['q'] ?? null, fn ($query, $term) => $query->where('title', 'ilike', "%{$term}%"));

        return $this->withRecipientSummary(
            $query->limit(min(200, (int) ($filters['per_page'] ?? 100)))->get(),
            $user,
        );
    }

    public function urgent(User $user)
    {
        $urgentCodes = IncidentPriority::where('broadcast_to_on_duty', true)->pluck('id');

        $query = Incident::query()
            ->with(['category', 'priority', 'reporter:id,name'])
            ->withCount([
                'recipients',
                'recipients as recipients_acknowledged_count' => fn ($q) => $q->whereNotNull('acknowledged_at'),
            ])
            ->with(['recipients' => fn ($q) => $q->where('user_id', $user->id)])
            ->whereIn('priority_id', $urgentCodes)
            ->whereNotIn('status', ['closed', 'rejected'])
            ->orderByDesc('received_at_server');

        if ($user->isGuard()) {
            $query->whereHas('recipients', function ($q) use ($user) {
                $q->where('user_id', $user->id)->whereNull('acknowledged_at');
            });
        }

        return $this->withRecipientSummary($query->get(), $user);
    }

    private function withRecipientSummary(Collection $incidents, User $user): Collection
    {
        return $incidents->each(function (Incident $incident) use ($user): void {
            $isUrgent = $incident->priority !== null
                && (bool) $incident->priority->broadcast_to_on_duty;
            $mine = $incident->recipients->first();

            $incident->setAttribute(
                'recipients_total',
                (int) ($incident->getAttribute('recipients_count') ?? 0),
            );
            $incident->setAttribute(
                'recipients_acknowledged',
                (int) ($incident->getAttribute('recipients_acknowledged_count') ?? 0),
            );
            $incident->setAttribute(
                'can_acknowledge',
                $isUrgent
                    && $incident->status === 'submitted'
                    && $mine !== null
                    && $mine->acknowledged_at === null
                    && $incident->reporter_user_id !== $user->id,
            );
            $incident->setAttribute(
                'my_acknowledged_at',
                $mine?->acknowledged_at?->toIso8601ZuluString(),
            );
        });
    }

    public function show(User $user, Incident $incident): Incident
    {
        $incident->load([
            'category', 'priority',
            'reporter:id,name,username',
            'recipients.user:id,name,username',
            'attachments.mediaAsset',
            'actions.actor:id,name,username',
            'actions.media.mediaAsset',
            'assignments',
            'room.floor.building',
        ]);

        // Serialize media under `media` with a computed download path, keeping
        // storage keys and binary content out of the response.
        $incident->attachments->each(function (IncidentAttachment $attachment): void {
            $attachment->setRelation('media', $attachment->mediaAsset?->forApiPayload())->unsetRelation('mediaAsset');
        });

        $incident->actions->each(function (IncidentAction $action): void {
            $action->media->each(function (IncidentActionMedia $media): void {
                $media->setRelation('media', $media->mediaAsset?->forApiPayload())->unsetRelation('mediaAsset');
            });
        });

        $priority = $incident->priority;
        $isUrgent = $priority !== null && (bool) $priority->broadcast_to_on_duty;
        $recipient = $incident->recipients->firstWhere('user_id', $user->id);
        $incident->setAttribute(
            'can_acknowledge',
            $isUrgent
                && $incident->status === 'submitted'
                && $recipient !== null
                && $recipient->acknowledged_at === null
                && $incident->reporter_user_id !== $user->id,
        );
        $incident->setAttribute(
            'allowed_status_transitions',
            self::TRANSITIONS[$incident->status] ?? [],
        );

        return $incident;
    }

    public function acknowledge(User $user, Incident $incident, ?string $note = null): IncidentRecipient
    {
        $recipient = IncidentRecipient::query()
            ->where('incident_id', $incident->id)
            ->where('user_id', $user->id)
            ->first();

        if ($recipient === null) {
            throw new ApiException('NOT_A_RECIPIENT', 403);
        }

        $recipient->forceFill([
            'acknowledged_at' => $recipient->acknowledged_at ?? now(),
            'acknowledgement_note' => $note,
        ])->save();

        AuditLogger::log('incident.acknowledged', $incident, [], ['user_id' => $user->id], $user);

        $this->recordIncidentChange($incident->fresh());

        return $recipient;
    }

    /**
     * @param  array<string, mixed>  $data
     */
    public function changePriority(User $actor, Incident $incident, array $data): Incident
    {
        $reason = $data['reason'] ?? null;

        if ($reason === null || $reason === '') {
            throw new ApiException('PRIORITY_REASON_REQUIRED', 422);
        }

        $priority = $this->resolvePriority($data['priority_id'] ?? $data['priority'] ?? null);

        if ($priority === null) {
            throw new ApiException('INVALID_PRIORITY', 422);
        }

        $before = $incident->priority_id;

        $incident->forceFill(['priority_id' => $priority->id])->save();

        if ($priority->broadcast_to_on_duty
            && ! IncidentRecipient::where('incident_id', $incident->id)->exists()) {
            $this->snapshotUrgentRecipients($incident, now());
            DispatchUrgentIncidentPush::dispatch($incident->id);
        }

        IncidentAction::create([
            'incident_id' => $incident->id,
            'actor_user_id' => $actor->id,
            'action_type' => 'priority_changed',
            'note' => $reason,
            'metadata' => ['before_priority_id' => $before, 'after_priority_id' => $priority->id],
            'created_at' => now(),
        ]);

        AuditLogger::log('incident.priority_changed', $incident, ['priority_id' => $before], ['priority_id' => $priority->id, 'reason' => $reason], $actor);

        $this->recordIncidentChange($incident->fresh());

        return $incident->fresh(['priority']);
    }

    /**
     * @param  array<string, mixed>  $data
     */
    public function changeStatus(User $actor, Incident $incident, array $data): Incident
    {
        $status = $data['status'] ?? null;

        if (! in_array($status, self::STATUSES, true)) {
            throw new ApiException('INVALID_STATUS', 422);
        }

        $before = $incident->status;

        if ($before !== $status
            && ! in_array($status, self::TRANSITIONS[$before] ?? [], true)) {
            throw new ApiException('INVALID_STATUS_TRANSITION', 422);
        }

        $requiresReason = $status === 'rejected'
            || ($before === 'resolved' && $status === 'in_progress')
            || ($before === 'closed' && $status === 'in_progress')
            || ($before === 'rejected' && $status === 'submitted');

        if ($requiresReason && trim((string) ($data['note'] ?? '')) === '') {
            throw new ApiException('STATUS_REASON_REQUIRED', 422);
        }

        $attributes = ['status' => $status];
        if ($status === 'resolved') {
            $attributes['resolved_at'] = now();
            $attributes['closed_at'] = null;
        } elseif ($status === 'closed') {
            $attributes['closed_at'] = now();
        } else {
            $attributes['resolved_at'] = null;
            $attributes['closed_at'] = null;
        }

        $incident->forceFill($attributes)->save();

        IncidentAction::create([
            'incident_id' => $incident->id,
            'actor_user_id' => $actor->id,
            'action_type' => 'status_changed',
            'note' => $data['note'] ?? null,
            'metadata' => ['before' => $before, 'after' => $status],
            'created_at' => now(),
        ]);

        AuditLogger::log('incident.status_changed', $incident, ['status' => $before], ['status' => $status], $actor);

        $this->recordIncidentChange($incident->fresh());

        return $incident->fresh();
    }

    /**
     * @param  array<string, mixed>  $data
     */
    public function assign(User $actor, Incident $incident, array $data): IncidentAssignment
    {
        $assignedTo = $data['assigned_to_user_id'] ?? null;

        if ($assignedTo === null) {
            throw new ApiException('ASSIGNED_TO_REQUIRED', 422);
        }

        $assignee = User::find($assignedTo);
        if ($assignee === null
            || ! $assignee->canAccessMobileApp()
            || $assignee->status !== UserStatus::Active) {
            throw new ApiException('INVALID_ASSIGNEE', 422);
        }

        try {
            $assignment = DB::transaction(function () use ($actor, $incident, $assignedTo): IncidentAssignment {
                // Serialize concurrent assignments for the same guard. The
                // partial unique index is the final guard.
                User::query()->whereKey($assignedTo)->lockForUpdate()->first();

                $duplicate = IncidentAssignment::query()
                    ->where('incident_id', $incident->id)
                    ->where('assigned_to_user_id', $assignedTo)
                    ->where('status', '!=', 'cancelled')
                    ->exists();

                if ($duplicate) {
                    throw new ApiException('ASSIGNMENT_ALREADY_EXISTS', 422);
                }

                $assignment = IncidentAssignment::create([
                    'incident_id' => $incident->id,
                    'assigned_to_user_id' => $assignedTo,
                    'assigned_by_user_id' => $actor->id,
                    'status' => 'assigned',
                    'assigned_at' => now(),
                ]);

                IncidentAction::create([
                    'incident_id' => $incident->id,
                    'actor_user_id' => $actor->id,
                    'action_type' => 'assigned',
                    'metadata' => ['assigned_to_user_id' => $assignedTo],
                    'created_at' => now(),
                ]);

                return $assignment;
            });
        } catch (QueryException $e) {
            if ($e->getCode() === '23505') {
                throw new ApiException('ASSIGNMENT_ALREADY_EXISTS', 422);
            }

            throw $e;
        }

        AuditLogger::log('incident.assigned', $incident, [], ['assigned_to_user_id' => $assignedTo], $actor);

        return $assignment;
    }

    public function listAssignments(Incident $incident): Collection
    {
        return IncidentAssignment::query()
            ->with('assignedTo:id,name,username')
            ->where('incident_id', $incident->id)
            ->orderByDesc('assigned_at')
            ->get();
    }

    /**
     * @param  array<string, mixed>  $data
     */
    public function updateAssignment(
        User $actor,
        Incident $incident,
        IncidentAssignment $assignment,
        array $data,
    ): IncidentAssignment {
        if ($assignment->incident_id !== $incident->id) {
            throw new ApiException('ASSIGNMENT_NOT_FOUND', 404);
        }

        $status = $data['status'] ?? null;
        $note = trim((string) ($data['note'] ?? ''));
        $allowed = [
            'assigned' => ['accepted', 'in_progress', 'completed', 'cancelled'],
            'accepted' => ['in_progress', 'completed', 'cancelled'],
            'in_progress' => ['completed', 'cancelled'],
            'completed' => [],
            'cancelled' => [],
        ];

        if ($status === null || ! in_array($status, $allowed[$assignment->status] ?? [], true)) {
            throw new ApiException('INVALID_ASSIGNMENT_TRANSITION', 422);
        }

        if ($status === 'completed' && $note === '') {
            throw new ApiException('ASSIGNMENT_NOTE_REQUIRED', 422);
        }

        $before = $assignment->status;

        $assignment = DB::transaction(function () use ($actor, $incident, $assignment, $status, $before, $note): IncidentAssignment {
            $assignment->forceFill([
                'status' => $status,
                'completed_at' => $status === 'completed' ? now() : null,
            ])->save();

            IncidentAction::create([
                'incident_id' => $incident->id,
                'actor_user_id' => $actor->id,
                'action_type' => 'assignment_status_changed',
                'note' => $note === '' ? null : $note,
                'metadata' => [
                    'assignment_id' => $assignment->id,
                    'before' => $before,
                    'after' => $status,
                ],
                'created_at' => now(),
            ]);

            return $assignment;
        });

        AuditLogger::log('incident.assignment_updated', $incident, ['status' => $before], [
            'assignment_id' => $assignment->id,
            'status' => $status,
        ], $actor);

        return $assignment;
    }

    /**
     * @param  array<string, mixed>  $data
     */
    public function addAction(User $actor, Incident $incident, array $data): IncidentAction
    {
        $action = IncidentAction::create([
            'incident_id' => $incident->id,
            'actor_user_id' => $actor->id,
            'action_type' => $data['action_type'],
            'note' => $data['note'] ?? null,
            'metadata' => $data['metadata'] ?? null,
            'created_at' => now(),
        ]);

        foreach ($data['media_ids'] ?? [] as $mediaId) {
            $media = MediaAsset::find($mediaId);

            if ($media !== null
                && $media->uploaded_by_user_id === $actor->id
                && $media->storage_status === 'stored') {
                IncidentActionMedia::create([
                    'incident_action_id' => $action->id,
                    'media_asset_id' => $media->id,
                    'media_role' => 'resolution_photo',
                ]);
            }
        }

        return $action;
    }

    public function nextReportNumber(string $year, string $month): string
    {
        $period = $year.'-'.$month;

        $seq = DB::table('document_sequences')->where('sequence_key', 'INS')->lockForUpdate()->first();

        if ($seq === null) {
            DB::table('document_sequences')->insert([
                'id' => (string) Str::uuid(),
                'sequence_key' => 'INS',
                'period_key' => $period,
                'last_number' => 0,
                'updated_at' => now(),
            ]);

            $lastNumber = 0;
        } else {
            // Reset when the period rolls over.
            $lastNumber = ($seq->period_key === $period) ? (int) $seq->last_number : 0;
        }

        $next = $lastNumber + 1;

        DB::table('document_sequences')
            ->where('sequence_key', 'INS')
            ->update(['period_key' => $period, 'last_number' => $next, 'updated_at' => now()]);

        return sprintf('INS/%s/%s/%03d', $year, $month, $next);
    }

    private function snapshotUrgentRecipients(Incident $incident, Carbon $at): void
    {
        $activeDuties = DutySession::query()
            ->where('status', 'active')
            ->where('check_in_server_at', '<=', $at)
            ->get();

        $queuedAt = now();

        foreach ($activeDuties as $duty) {
            // Never notify the reporter.
            if ($duty->guard_user_id === $incident->reporter_user_id) {
                continue;
            }

            $device = Device::query()
                ->where('user_id', $duty->guard_user_id)
                ->where('status', DeviceStatus::Active->value)
                ->first();

            IncidentRecipient::updateOrCreate(
                ['incident_id' => $incident->id, 'user_id' => $duty->guard_user_id],
                [
                    'duty_session_id' => $duty->id,
                    'device_id' => $device?->id,
                    'notification_status' => 'queued',
                    'queued_at' => $queuedAt,
                ],
            );
        }
    }

    private function recordIncidentChange(Incident $incident): void
    {
        $recipientIds = IncidentRecipient::where('incident_id', $incident->id)->pluck('user_id')->all();

        $this->changes->record('incident', $incident->id, [
            'id' => $incident->id,
            'report_number' => $incident->report_number,
            'title' => $incident->title,
            'priority_id' => $incident->priority_id,
            'status' => $incident->status,
            'reporter_user_id' => $incident->reporter_user_id,
            'recipient_user_ids' => $recipientIds,
            'received_at_server' => $incident->received_at_server?->toIso8601ZuluString(),
        ]);
    }

    private function resolvePriority(?string $value): ?IncidentPriority
    {
        if ($value === null || $value === '') {
            return IncidentPriority::where('code', 'medium')->first();
        }

        if (Str::isUuid($value)) {
            return IncidentPriority::find($value);
        }

        return IncidentPriority::where('code', $value)->first();
    }

    private function resolveCategory(?string $value): ?IncidentCategory
    {
        if ($value === null || $value === '') {
            return null;
        }

        if (Str::isUuid($value)) {
            return IncidentCategory::find($value);
        }

        return IncidentCategory::where('code', $value)->first();
    }
}
