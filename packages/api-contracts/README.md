# Shared API Contracts (`packages/api-contracts`)

Kontrak tunggal untuk komunikasi antara `apps/server`, `apps/mobile`, dan `apps/dashboard`:
- `openapi/openapi.yaml`: Spesifikasi endpoint REST `/api/v1`.
- `schemas/`: JSON Schema terstruktur per domain.
- `events/`: Skema event sinkronisasi *outbox*.
- `generated/`: Tipe Dart & TypeScript hasil generasi otomatis (jangan diedit manual).
