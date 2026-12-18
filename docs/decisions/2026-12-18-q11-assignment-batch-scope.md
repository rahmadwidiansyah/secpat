# Q-11: Multi-Guard Assignment Batch Scope

- **Decision:** Option A.
- **Date:** 2026-12-18
- **Status:** Implemented as the current contract.

## Decision

Selecting multiple guards in the assignment modal creates one independent
assignment request per guard. Every request carries the same route and target
payload. Each assignment has its own `assignment_id`, duty session, route
progress, and patrol cycle.

The batch is not atomic. A successful assignment is not rolled back when a
sibling request fails. A lost response is reconciled by reading the schedule's
assignment list before retrying, and only failed guards are retried.

## What Is Not Promised

- No all-or-nothing batch.
- No team assignment or shared patrol session.
- No per-guard route customization inside one batch.
- No idempotency key: the current endpoint does not support one.

Per-guard route customization or an atomic batch requires an additive API
contract (A-14) and a new product approval.

## Evidence

- `apps/dashboard/src/api/admin.ts`: `bulkCreateAssignments` fan-out,
  reconciliation, and per-guard outcomes.
- `apps/dashboard/src/pages/admin/ScheduleAdmin.vue`: result summary and
  retry-only-failed behavior.
- `apps/dashboard/tests/unit/admin-workflows.spec.ts`: identical route payload
  per guard and independent assignment ids.
- `apps/server/app/Http/Controllers/Api/V1/Admin/AssignmentController.php`:
  one `guard_user_id` per request.
