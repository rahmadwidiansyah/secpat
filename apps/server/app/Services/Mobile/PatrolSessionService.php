<?php

namespace App\Services\Mobile;

use App\Exceptions\ApiException;
use App\Exceptions\PatrolIncompleteException;
use App\Models\Device;
use App\Models\DutySession;
use App\Models\PatrolEvent;
use App\Models\PatrolRoute;
use App\Models\PatrolSession;
use App\Models\PatrolSessionCheckpoint;
use App\Models\User;
use App\Support\AuditLogger;
use Illuminate\Database\QueryException;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

class PatrolSessionService
{
    public function __construct(private readonly SyncChangeRecorder $changes) {}

    /**
     * @param  array<string, mixed>  $data
     */
    public function start(User $guard, Device $device, array $data): PatrolSession
    {
        $duty = DutySession::query()->with(['assignment.routes.route'])->find($data['duty_session_id']);

        if ($duty === null) {
            throw new ApiException('DUTY_SESSION_NOT_FOUND', 404);
        }

        if ($duty->guard_user_id !== $guard->id) {
            throw new ApiException('DUTY_SESSION_NOT_OWNED', 403);
        }

        if ($duty->status !== 'active') {
            throw new ApiException('DUTY_SESSION_NOT_ACTIVE', 422);
        }

        $assignment = $duty->assignment;

        if ($assignment === null) {
            throw new ApiException('ROUTE_NOT_ASSIGNED', 422);
        }

        $assignmentRoutes = $assignment->routes;
        $requestedRouteId = $data['route_id'] ?? null;

        if ($requestedRouteId === null) {
            if ($assignmentRoutes->count() !== 1) {
                throw new ApiException('ROUTE_REQUIRED', 422);
            }
            $requestedRouteId = $assignmentRoutes->first()->route_id;
        }

        $assignmentRoute = $assignmentRoutes->firstWhere('route_id', $requestedRouteId);

        if ($assignmentRoute === null) {
            throw new ApiException('ROUTE_NOT_ASSIGNED', 422);
        }

        $routeId = $assignmentRoute->route_id;

        $route = PatrolRoute::query()
            ->with(['checkpoints.checkpoint.zone.building', 'checkpoints.checkpoint.checklistItems'])
            ->find($routeId);

        if ($route === null || ! $route->is_active) {
            throw new ApiException('ROUTE_NOT_FOUND', 404);
        }

        if ($route->checkpoints->isEmpty()) {
            throw new ApiException('ROUTE_EMPTY', 422);
        }

        $existing = PatrolSession::query()
            ->where('duty_session_id', $duty->id)
            ->where('status', 'in_progress')
            ->latest('started_at_server')
            ->first();

        if ($existing !== null) {
            // Idempotent retry: the client lost the response or restarted, and
            // retrying must resume the same run instead of failing forever.
            return $existing->load('sessionCheckpoints');
        }

        $runNumber = (int) PatrolSession::query()
            ->where('duty_session_id', $duty->id)
            ->where('route_id', $routeId)
            ->max('run_number') + 1;

        $snapshot = $this->buildSnapshot($route, $data['selfie_challenges'] ?? null);

        try {
            $session = DB::transaction(function () use ($guard, $duty, $assignment, $assignmentRoute, $route, $runNumber, $snapshot, $data) {
                $session = PatrolSession::create([
                    'duty_session_id' => $duty->id,
                    'guard_user_id' => $guard->id,
                    'assignment_id' => $assignment->id,
                    'assignment_route_id' => $assignmentRoute->id,
                    'route_id' => $route->id,
                    'route_version_snapshot' => $route->version,
                    'run_number' => $runNumber,
                    'sequence_mode_snapshot' => $route->sequence_mode->value,
                    'route_snapshot' => $snapshot,
                    'started_at_device' => $data['started_at_device'] ?? now(),
                    'started_at_server' => now(),
                    'status' => 'in_progress',
                ]);

                foreach ($snapshot['checkpoints'] as $checkpoint) {
                    PatrolSessionCheckpoint::create([
                        'patrol_session_id' => $session->id,
                        'checkpoint_id' => $checkpoint['checkpoint_id'],
                        'source_route_checkpoint_id' => $checkpoint['source_route_checkpoint_id'],
                        'checkpoint_code_snapshot' => $checkpoint['code'],
                        'checkpoint_name_snapshot' => $checkpoint['name'],
                        'zone_name_snapshot' => $checkpoint['zone_name'],
                        'building_name_snapshot' => $checkpoint['building_name'],
                        'floor_name_snapshot' => $checkpoint['floor_name'],
                        'room_name_snapshot' => $checkpoint['room_name'],
                        'planned_order' => $checkpoint['planned_order'],
                        'is_required' => $checkpoint['is_required'],
                        'photo_required' => $checkpoint['photo_required'],
                        'minimum_dwell_seconds' => $checkpoint['minimum_dwell_seconds'],
                        'status' => 'pending',
                    ]);
                }

                $session->load('sessionCheckpoints');
                $this->changes->record('patrol_session', $session->id, $this->payload($session));

                return $session;
            });
        } catch (QueryException $e) {
            if ($e->getCode() === '23505') {
                $existing = PatrolSession::query()
                    ->where('duty_session_id', $duty->id)
                    ->where('status', 'in_progress')
                    ->latest('started_at_server')
                    ->first();
                if ($existing !== null) {
                    return $existing->load('sessionCheckpoints');
                }

                throw new ApiException('PATROL_SESSION_ALREADY_IN_PROGRESS', 409);
            }

            throw $e;
        }

        AuditLogger::log('patrol.started', $session, [], [
            'duty_session_id' => $duty->id,
            'route_id' => $route->id,
            'run_number' => $runNumber,
        ], $guard);

        return $session->load('sessionCheckpoints');
    }

    public function show(User $user, PatrolSession $session): PatrolSession
    {
        if ($user->isGuard() && $session->guard_user_id !== $user->id) {
            throw new ApiException('PATROL_SESSION_NOT_OWNED', 403);
        }

        return $session->load(['sessionCheckpoints', 'events']);
    }

    /**
     * @param  array<string, mixed>  $data
     */
    public function complete(User $guard, PatrolSession $session, array $data = []): PatrolSession
    {
        if ($session->guard_user_id !== $guard->id) {
            throw new ApiException('PATROL_SESSION_NOT_OWNED', 403);
        }

        [$result, $summary] = DB::transaction(function () use ($session, $guard, $data) {
            // Serialize concurrent completions for the same session.
            $locked = PatrolSession::query()
                ->whereKey($session->id)
                ->lockForUpdate()
                ->firstOrFail();

            if ($locked->status === 'completed') {
                // Idempotent retry: the client may not have received the first
                // completion response.
                return [$locked->fresh(['sessionCheckpoints', 'events']), null];
            }

            if ($locked->status !== 'in_progress') {
                throw new ApiException('PATROL_SESSION_NOT_IN_PROGRESS', 422);
            }

            $locked->load('sessionCheckpoints');
            $missing = $this->missingRequired($locked);

            if ($missing->isNotEmpty()) {
                throw new PatrolIncompleteException(
                    $missing->sortBy('planned_order')->pluck('checkpoint_id')->values()->all(),
                );
            }

            $evidenceMissing = $this->missingEvidence($locked);

            if ($evidenceMissing !== []) {
                throw new ApiException(
                    'EVIDENCE_MISSING',
                    422,
                    'Bukti foto/selfie belum lengkap.',
                    ['checkpoints' => $evidenceMissing],
                );
            }

            $summary = $this->summary($locked);

            $locked->forceFill([
                'status' => 'completed',
                'completed_at_device' => $data['completed_at_device'] ?? now(),
                'completed_at_server' => now(),
                'completion_summary' => $summary,
            ])->save();

            PatrolEvent::create([
                'id' => (string) Str::uuid(),
                'patrol_session_id' => $locked->id,
                'duty_session_id' => $locked->duty_session_id,
                'actor_user_id' => $guard->id,
                'event_type' => 'patrol.completed',
                'validation_status' => 'valid',
                'schema_version' => 1,
                'occurred_at_device' => $data['completed_at_device'] ?? now(),
                'received_at_server' => now(),
                'payload' => ['completion_summary' => $summary],
            ]);

            $this->changes->record('patrol_session', $locked->id, $this->payload($locked->fresh('sessionCheckpoints')));

            return [$locked->fresh(['sessionCheckpoints', 'events']), $summary];
        });

        if ($summary !== null) {
            AuditLogger::log('patrol.completed', $session, [], [
                'visited' => $summary['visited'],
                'skipped' => $summary['skipped'],
            ], $guard);
        }

        return $result;
    }

    /**
     * @return array<string, mixed>
     */
    public function payload(PatrolSession $session): array
    {
        $checkpoints = $session->relationLoaded('sessionCheckpoints')
            ? $session->sessionCheckpoints
            : $session->sessionCheckpoints()->get();

        return [
            'id' => $session->id,
            'duty_session_id' => $session->duty_session_id,
            'guard_user_id' => $session->guard_user_id,
            'assignment_id' => $session->assignment_id,
            'assignment_route_id' => $session->assignment_route_id,
            'route_id' => $session->route_id,
            'route_version_snapshot' => $session->route_version_snapshot,
            'run_number' => $session->run_number,
            'sequence_mode_snapshot' => $session->sequence_mode_snapshot,
            'selfie_challenges' => $session->route_snapshot['selfie_challenges'] ?? [],
            'status' => $session->status,
            'started_at_server' => $session->started_at_server?->toIso8601ZuluString(),
            'completed_at_server' => $session->completed_at_server?->toIso8601ZuluString(),
            'completion_summary' => $session->completion_summary,
            'checkpoints' => $checkpoints->map(fn (PatrolSessionCheckpoint $checkpoint) => [
                'id' => $checkpoint->id,
                'checkpoint_id' => $checkpoint->checkpoint_id,
                'planned_order' => $checkpoint->planned_order,
                'is_required' => $checkpoint->is_required,
                'status' => $checkpoint->status,
                'visited_at_device' => $checkpoint->visited_at_device?->toIso8601ZuluString(),
                'visit_count' => $checkpoint->visit_count,
            ])->values()->all(),
        ];
    }

    /**
     * @return array<string, mixed>
     */
    private function buildSnapshot(PatrolRoute $route, ?array $requested = null): array
    {
        $checkpoints = [];
        $selfieEligible = [];

        foreach ($route->checkpoints as $routeCheckpoint) {
            $checkpoint = $routeCheckpoint->checkpoint;

            $checkpoints[] = [
                'source_route_checkpoint_id' => $routeCheckpoint->id,
                'checkpoint_id' => $checkpoint->id,
                'code' => $checkpoint->code,
                'name' => $checkpoint->name,
                'zone_name' => $checkpoint->zone?->name,
                'building_name' => $checkpoint->zone?->building?->name,
                'floor_name' => $checkpoint->room?->floor?->name,
                'room_name' => $checkpoint->room?->name,
                'planned_order' => $routeCheckpoint->sequence_order,
                'is_required' => $routeCheckpoint->is_required,
                'photo_required' => $routeCheckpoint->photo_required ?? $checkpoint->requires_photo,
                'minimum_dwell_seconds' => $routeCheckpoint->minimum_dwell_seconds,
                'checklist_items' => $checkpoint->checklistItems->map(fn ($item) => [
                    'id' => $item->id,
                    'item_key' => $item->item_key,
                    'label' => $item->label,
                    'is_required' => $item->is_required,
                    'sort_order' => $item->sort_order,
                ])->values()->all(),
            ];

            if ($checkpoint->selfie_eligible) {
                $selfieEligible[] = $checkpoint->id;
            }
        }

        $max = min((int) $route->selfie_max, count($selfieEligible));
        $min = min((int) $route->selfie_min, $max);
        $hasClientPlan = $requested !== null;
        $requested = array_values(array_filter(
            array_map('strval', $requested ?? []),
            fn (string $id) => $id !== '',
        ));

        if ($hasClientPlan) {
            // The app generated this plan on device (offline start) and already
            // prompted the guard for it. Validate only: never invent extra
            // challenges here, or the guard could be required to selfie at a
            // checkpoint the app never asked about and cannot revisit.
            $challenges = collect($requested)
                ->filter(fn (string $id) => in_array($id, $selfieEligible, true))
                ->unique()
                ->take($max)
                ->values()
                ->all();
        } else {
            $challengeCount = $max > 0 ? random_int($min, $max) : 0;

            if ($challengeCount > 0) {
                shuffle($selfieEligible);
            }

            $challenges = array_slice($selfieEligible, 0, $challengeCount);
        }

        return [
            'route_id' => $route->id,
            'code' => $route->code,
            'name' => $route->name,
            'version' => $route->version,
            'sequence_mode' => $route->sequence_mode->value,
            'checkpoints' => $checkpoints,
            'selfie_challenges' => $challenges,
        ];
    }

    /**
     * @return Collection<int, PatrolSessionCheckpoint>
     */
    private function missingRequired(PatrolSession $session): Collection
    {
        return $session->sessionCheckpoints
            ->filter(fn (PatrolSessionCheckpoint $checkpoint) => $checkpoint->is_required
                && ! in_array($checkpoint->status, ['visited', 'skipped', 'exception'], true))
            ->values();
    }

    /**
     * Evidence required for visited checkpoints: a stored photo/selfie linked
     * to the event, or an explicit unavailability reason from the guard.
     *
     * @return array<int, array{checkpoint_id: string, code: ?string, name: ?string, missing: array<int, string>}>
     */
    private function missingEvidence(PatrolSession $session): array
    {
        $challenges = collect($session->route_snapshot['selfie_challenges'] ?? [])
            ->map(fn ($id) => (string) $id)
            ->all();

        $eventsByCheckpoint = PatrolEvent::query()
            ->where('patrol_session_id', $session->id)
            ->with('media.mediaAsset')
            ->get()
            ->groupBy('session_checkpoint_id');

        $missing = [];

        foreach ($session->sessionCheckpoints as $checkpoint) {
            if ($checkpoint->status !== 'visited') {
                continue;
            }

            $events = $eventsByCheckpoint->get($checkpoint->id, collect());
            $hasPhoto = false;
            $hasSelfie = false;
            $photoException = false;
            $selfieException = false;

            foreach ($events as $event) {
                $data = is_array($event->payload) ? ($event->payload['data'] ?? []) : [];

                foreach ($event->media as $link) {
                    if ($link->mediaAsset?->storage_status !== 'stored') {
                        continue;
                    }

                    if ($link->media_role === 'checkpoint_photo') {
                        $hasPhoto = true;
                    }

                    if ($link->media_role === 'random_selfie') {
                        $hasSelfie = true;
                    }
                }

                if (($data['photo_status'] ?? null) === 'unavailable'
                    && trim((string) ($data['photo_unavailable_reason'] ?? '')) !== '') {
                    $photoException = true;
                }

                if (($data['selfie_status'] ?? null) === 'unavailable'
                    && trim((string) ($data['selfie_unavailable_reason'] ?? '')) !== '') {
                    $selfieException = true;
                }
            }

            $missingKinds = [];

            if ($checkpoint->photo_required && ! $hasPhoto && ! $photoException) {
                $missingKinds[] = 'photo';
            }

            if (in_array($checkpoint->checkpoint_id, $challenges, true) && ! $hasSelfie && ! $selfieException) {
                $missingKinds[] = 'selfie';
            }

            if ($missingKinds !== []) {
                $missing[] = [
                    'checkpoint_id' => $checkpoint->checkpoint_id,
                    'code' => $checkpoint->checkpoint_code_snapshot,
                    'name' => $checkpoint->checkpoint_name_snapshot,
                    'missing' => $missingKinds,
                ];
            }
        }

        return $missing;
    }

    /**
     * @return array{photo: int, selfie: int}
     */
    private function evidenceExceptions(PatrolSession $session): array
    {
        $photo = [];
        $selfie = [];

        $events = PatrolEvent::query()
            ->where('patrol_session_id', $session->id)
            ->get();

        foreach ($events as $event) {
            $data = is_array($event->payload) ? ($event->payload['data'] ?? []) : [];
            $key = $event->session_checkpoint_id ?? $event->id;

            if (($data['photo_status'] ?? null) === 'unavailable'
                && trim((string) ($data['photo_unavailable_reason'] ?? '')) !== '') {
                $photo[$key] = true;
            }

            if (($data['selfie_status'] ?? null) === 'unavailable'
                && trim((string) ($data['selfie_unavailable_reason'] ?? '')) !== '') {
                $selfie[$key] = true;
            }
        }

        return ['photo' => count($photo), 'selfie' => count($selfie)];
    }

    /**
     * @return array<string, mixed>
     */
    private function summary(PatrolSession $session): array
    {
        $checkpoints = $session->sessionCheckpoints;
        $exceptions = $this->evidenceExceptions($session);

        return [
            'total_checkpoints' => $checkpoints->count(),
            'visited' => $checkpoints->where('status', 'visited')->count(),
            'skipped' => $checkpoints->where('status', 'skipped')->count(),
            'exception' => $checkpoints->where('status', 'exception')->count(),
            'pending' => $checkpoints->where('status', 'pending')->count(),
            'photo_exceptions' => $exceptions['photo'],
            'selfie_exceptions' => $exceptions['selfie'],
            'sequence_mode' => $session->sequence_mode_snapshot,
            'duration_seconds' => $session->started_at_server
                ? max(0, now()->diffInSeconds($session->started_at_server))
                : null,
        ];
    }
}
