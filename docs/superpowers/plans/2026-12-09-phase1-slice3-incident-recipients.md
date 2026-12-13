# Phase 1 Slice 3 — Incident Recipients & Evidence Detail Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Close gap 4: a supervisor can see every URGENT broadcast recipient, whether they acknowledged, and the media/action evidence attached to an incident.

**Architecture:** The existing `GET /api/v1/incidents/{incident}` endpoint already authorizes supervisors and loads `recipients`, `attachments`, `actions`, and `assignments`. This slice adds only eager loads, two missing media relations, a computed download path, and a dashboard section. No new route and no migration.

**Tech Stack:** Laravel 12 + PostgreSQL, Vue 3 + TypeScript + Vite, Vitest, Playwright (E2E deferred until the isolated environment is running).

**Spec:** `docs/superpowers/specs/2026-12-09-phase1-gap-closure-design.md` (§8.6, §9.4, §12.1–12.3)

## Global Constraints

- No database migration and no stored `download_path`; it is computed in the response.
- The response stays backward compatible for the mobile app: only additive keys.
- Media JSON is metadata only; never binary content. Do not expose storage keys.
- `similarity_score`, embeddings, and templates stay hidden.
- Existing authorization stays: supervisor may view; a guard only when reporter or recipient.
- Do not touch the working database `security_patrol`; feature tests use `security_patrol_test`, E2E uses `security_patrol_e2e`.
- Do not commit in this slice; the workspace already has unrelated uncommitted changes from earlier slices.
- Reuse `LoadingState`, `ErrorState`, `ConfirmDialog`, and `.table-wrap` conventions.

## Review Focus

- A recipient with `acknowledged_at = null` must render **Belum acknowledge**, never a blank cell that looks acknowledged.
- A non-urgent incident has zero recipients; the UI must show an empty state, not a fabricated row.
- A media asset whose `storage_status` is not `stored` must produce no download link.
- A guard who is neither reporter nor recipient must get 403, not incident data.
- Action media and attachment media must not be conflated in the UI or the JSON shape.

---

### Task 1: Enrich incident detail payload (backend)

**Files:**
- Modify: `apps/server/app/Models/IncidentAttachment.php`
- Modify: `apps/server/app/Models/IncidentActionMedia.php`
- Modify: `apps/server/app/Models/MediaAsset.php`
- Modify: `apps/server/app/Services/Mobile/IncidentService.php:132-137`
- Test: `apps/server/tests/Feature/Admin/IncidentDetailTest.php` (create)

**Interfaces:**
- Produces: `IncidentAttachment::mediaAsset(): BelongsTo`
- Produces: `IncidentActionMedia::mediaAsset(): BelongsTo`
- Produces: `MediaAsset::getDownloadPathAttribute(): ?string` → `/api/v1/evidences/{id}/download` only when `storage_status === 'stored'`, otherwise `null`.
- Produces: `IncidentService::show()` serializes `attachments[].media`, `actions[].media[].media`, `recipients[].user`, `actions[].actor`.

- [ ] **Step 1: Write the failing test**

In `IncidentDetailTest`, create a stored `MediaAsset` uploaded by a guard reporter, post an incident with `media_ids`, add an `IncidentRecipient` with `acknowledged_at` set, and let a supervisor add an action with a supervisor-owned media asset. Then:

```php
$this->withToken($supervisorToken)
    ->getJson("/api/v1/incidents/{$id}")
    ->assertOk()
    ->assertJsonPath('data.recipients.0.user.name', 'Penerima Satu')
    ->assertJsonPath('data.recipients.0.acknowledgement_note', 'Siap')
    ->assertJsonPath('data.attachments.0.media.download_path', "/api/v1/evidences/{$media->id}/download")
    ->assertJsonPath('data.actions.0.actor.name', $supervisor->name)
    ->assertJsonPath('data.actions.0.media.0.media.download_path', "/api/v1/evidences/{$actionMedia->id}/download");
```

- [ ] **Step 2: Run test to verify it fails**

Run: `php artisan test tests/Feature/Admin/IncidentDetailTest.php`
Expected: FAIL because `data.recipients.0.user` and the `media` keys are missing.

- [ ] **Step 3: Implement the relations, accessor, and eager loads**

`MediaAsset`:

```php
public function getDownloadPathAttribute(): ?string
{
    return $this->storage_status === 'stored'
        ? "/api/v1/evidences/{$this->id}/download"
        : null;
}
```

`IncidentAttachment` and `IncidentActionMedia`:

```php
public function mediaAsset(): BelongsTo
{
    return $this->belongsTo(MediaAsset::class);
}
```

`IncidentService::show()` keeps `authorizeView()` first, then loads:

```php
$incident->load([
    'category', 'priority',
    'reporter:id,name,username',
    'recipients.user:id,name,username',
    'attachments.mediaAsset',
    'actions.actor:id,name,username',
    'actions.media.mediaAsset',
    'assignments',
]);

$incident->attachments->each(function (IncidentAttachment $attachment): void {
    $attachment->mediaAsset?->append('download_path');
    $attachment->setRelation('media', $attachment->mediaAsset)->unsetRelation('mediaAsset');
});

$incident->actions->each(function (IncidentAction $action): void {
    $action->media->each(function (IncidentActionMedia $media): void {
        $media->mediaAsset?->append('download_path');
        $media->setRelation('media', $media->mediaAsset)->unsetRelation('mediaAsset');
    });
});
```

- [ ] **Step 4: Run test to verify it passes**

Run: `php artisan test tests/Feature/Admin/IncidentDetailTest.php`
Expected: PASS.

---

### Task 2: Pin authorization and empty-recipient behavior (backend)

**Files:**
- Modify: `apps/server/tests/Feature/Admin/IncidentDetailTest.php`

**Interfaces:**
- Consumes: enriched `IncidentService::show()` from Task 1.

- [ ] **Step 1: Add the regression tests**

```php
public function test_guard_who_is_not_reporter_or_recipient_gets_403(): void
{
    [$reporter, $token] = $this->guardWithToken();
    $id = $this->withToken($token)
        ->postJson('/api/v1/incidents', ['title' => 'x', 'description' => 'y'])
        ->assertCreated()->json('data.id');

    [$outsider, $outsiderToken] = $this->guardWithToken();

    $this->withToken($outsiderToken)->getJson("/api/v1/incidents/{$id}")->assertForbidden();
}

public function test_non_urgent_incident_has_no_recipients(): void
{
    [$reporter, $token] = $this->guardWithToken();
    $id = $this->withToken($token)
        ->postJson('/api/v1/incidents', ['title' => 'x', 'description' => 'y'])
        ->assertCreated()->json('data.id');

    [, $supervisorToken] = $this->supervisorWithToken();

    $this->withToken($supervisorToken)
        ->getJson("/api/v1/incidents/{$id}")
        ->assertOk()
        ->assertJsonPath('data.recipients', []);
}
```

- [ ] **Step 2: Run both**

Run: `php artisan test tests/Feature/Admin/IncidentDetailTest.php`
Expected: PASS (these pin existing security and empty-state behavior; no production change should be needed).

---

### Task 3: Dashboard recipients, attachments, and action media (frontend)

**Files:**
- Modify: `apps/dashboard/src/api/incidents.ts`
- Modify: `apps/dashboard/src/pages/IncidentDetailPage.vue`
- Test: `apps/dashboard/tests/unit/incident-detail.spec.ts` (create)

**Interfaces:**
- Consumes: `data.recipients[].user`, `data.attachments[].media.download_path`, `data.actions[].media[].media.download_path`.
- Produces: `evidenceUrl(path: string | null | undefined): string` in `incidents.ts`, resolving the relative API path against the configured API origin.
- Produces: `recipients`, `attachments`, and `actions` types include the enriched server fields.

- [ ] **Step 1: Write the failing contract test**

```ts
const page = readFileSync(resolve(process.cwd(), 'src/pages/IncidentDetailPage.vue'), 'utf8');

it('shows urgent recipients with acknowledgement state and an empty state', () => {
  expect(page).toContain('Penerima URGENT');
  expect(page).toContain('acknowledged_at');
  expect(page).toContain('Belum acknowledge');
  expect(page).toContain('Tidak ada penerima broadcast');
});

it('renders attachment and action media through the evidence download path', () => {
  expect(page).toContain('attachments');
  expect(page).toContain('download_path');
  expect(page).toContain('evidenceUrl');
  expect(page).toContain('media');
});
```

- [ ] **Step 2: Run test to verify it fails**

Run: `npm test -- tests/unit/incident-detail.spec.ts`
Expected: FAIL because the strings do not exist yet.

- [ ] **Step 3: Implement the types, helper, and sections**

`incidents.ts` adds:

```ts
export interface IncidentRecipient {
  id: string;
  user_id: string;
  user?: { id: string; name: string; username: string } | null;
  notification_status: string;
  queued_at?: string | null;
  sent_at?: string | null;
  acknowledged_at: string | null;
  acknowledgement_note?: string | null;
}
export interface IncidentMedia {
  id: string;
  mime_type: string;
  sha256?: string | null;
  captured_at_device?: string | null;
  download_path?: string | null;
}
export function evidenceUrl(path: string | null | undefined): string {
  if (!path) return '';
  const base = api.defaults.baseURL ? new URL(api.defaults.baseURL).origin : window.location.origin;
  return new URL(path, base).toString();
}
```

Update `Incident` so `recipients?: IncidentRecipient[]`, attachments carry `media?: IncidentMedia | null`, and actions carry `media?: Array<{ id: string; media_role: string; media?: IncidentMedia | null }>`.

In `IncidentDetailPage.vue`:
- `const acknowledgedCount = computed(() => inc.value?.recipients?.filter(r => r.acknowledged_at).length ?? 0);`
- Add a **Penerima URGENT** section: summary `{{ acknowledgedCount }} / {{ inc.recipients.length }} sudah acknowledge`, a `.table-wrap` table with Nama, Notifikasi, Dikirim, Acknowledge, Catatan, and a `Belum acknowledge` badge when `acknowledged_at` is null.
- Empty state: `Tidak ada penerima broadcast.` when there are no recipients.
- Add a **Lampiran** section: for each attachment render an `<img>` when the mime type is an image and `download_path` exists, plus a download link; otherwise show `(media tidak tersedia)`.
- In the action list, render a download link for each `action.media[].media.download_path`.

- [ ] **Step 4: Run tests and build**

Run: `npm test -- tests/unit/incident-detail.spec.ts && npm test && npm run build`
Expected: PASS, full suite PASS, build exit 0.

---

### Task 4: E2E extension and acceptance matrix (deferred until the isolated environment runs)

**Files:**
- Modify: `apps/dashboard/tests/e2e/phase1-browser.mjs`
- Modify: `apps/dashboard/tests/e2e/phase1-api-smoke.sh`
- Modify: `docs/implementation/PHASE0_PHASE1_ACCEPTANCE_MATRIX.md`

- [ ] Extend smoke: create an URGENT incident with at least one on-duty recipient, acknowledge as that guard, then `GET /incidents/{id}` as supervisor must show `recipients[].acknowledged_at`.
- [ ] Extend browser: open the incident detail page and assert the **Penerima URGENT** table and the **Belum acknowledge** badge.
- [ ] Run only against `security_patrol_e2e` with the API on port 8001 and dashboard on 5174.
- [ ] Update Web05-1 in the acceptance matrix to PASS only after the browser run produces evidence; otherwise leave it OPEN and record the actual blocker.

## Completion Verification

- [ ] `php artisan test tests/Feature/Admin/IncidentDetailTest.php`
- [ ] `php artisan test`
- [ ] `npm test`
- [ ] `npm run build`
- [ ] E2E smoke + browser (deferred; never against `security_patrol`)
