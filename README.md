# Security Patrol Management System — Monorepo

Repository ini memisahkan tiga kode aplikasi secara independen agar Android App, Backend API, dan Web Supervisor Dashboard tidak saling bercampur.

## Struktur Direktori Utama

```text
.
├── apps/
│   ├── mobile/        # Android App (Flutter + Riverpod + Drift/SQLCipher + LiteRT)
│   ├── server/        # Backend API & Worker (Laravel 13 + PostgreSQL + Sanctum + Queue)
│   └── dashboard/     # Web Supervisor Dashboard (Vue 3 SPA + TypeScript + Vite)
├── packages/
│   └── api-contracts/ # Kontrak bersama (OpenAPI 3.1, JSON Schema, generated types)
├── docs/
│   ├── prd/           # Product & Project Plan (PROJECT_PLAN.md)
│   ├── features/      # Spesifikasi detail fitur dipisah per platform (mobile, backend, web)
│   ├── database/      # Database Foundation, Logical ERD & Directory Blueprint
│   ├── architecture/  # Event Identity & Event Model Specification
│   ├── api/           # Offline-First Sync Protocol Specification
│   ├── mobile/        # Local DB & face verification docs
│   ├── operations/    # Backup, restore & release checklists
│   └── adr/           # Architecture Decision Records
├── infra/             # Docker Compose (Postgres + MinIO), Nginx, deployment & backup scripts
├── scripts/           # Script utilitas pengembangan & maintenance
├── .editorconfig
├── Makefile
└── README.md
```

## Dokumen Perencanaan & Spesifikasi Teknis
- [Project Plan & Roadmap](./docs/prd/PROJECT_PLAN.md)
- [Indeks Spesifikasi Fitur per Platform (Mobile, Backend, Web)](./docs/features/README.md)
- [01 — Fondasi Database](./docs/database/01_DATABASE_FOUNDATION_PLAN.md)
- [02 — Identitas Event & Event Model](./docs/architecture/02_EVENT_IDENTITY_AND_EVENT_MODEL_PLAN.md)
- [03 — Protokol Sinkronisasi Offline-First](./docs/api/03_SYNC_PROTOCOL_SPECIFICATION.md)
- [Logical ERD v1.0](./docs/database/ERD.md)
- [Database Plan & Directory Blueprint v1.0](./docs/database/DATABASE_AND_PROJECT_STRUCTURE.md)
- [OpenAPI Contract Skeleton](./packages/api-contracts/openapi/openapi.yaml)
