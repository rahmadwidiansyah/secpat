# Q-08: Supervisor Visibility of Guard Outbox Rejections

- **Decision:** Option A for this release.
- **Date:** 2026-12-18
- **Status:** Implemented as a privacy boundary and regression guard.

## Decision

The supervisor dashboard does not display rejected outbox events, outbox
payloads, device contents, or biometric data from a guard device. The guard
sees those items in the mobile Sync Center, where the reason and attempt count
are already available.

## Why

- The server has no approved, sanitized signal for rejected outbox events.
- Outbox payloads can contain incident, patrol, location, and media references.
- A dashboard aggregate would require a new API contract, privacy review, and
  an explicit retention rule.
- Hiding the data is safer than showing a partial or sensitive signal.

## Future Option B Requirements

If operations later needs supervisor visibility, the additive contract must:

- Report only an aggregate such as `Petugas melaporkan kendala sinkronisasi`.
- Exclude payloads, file paths, biometric values, and device identifiers.
- Define authorization, retention, and audit rules.
- Be approved by the product owner before implementation.

## Guard

`apps/dashboard/tests/unit/q08-privacy-guard.spec.ts` fails if dashboard source
starts referencing outbox internals or device-sensitive fields without an
explicit contract update.
