# Auto-Migration Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Automatically run pending Laravel database migrations when application or worker containers start, only when needed, with PostgreSQL concurrency protection and opt-out support.

**Architecture:** Add a dedicated `db:auto-migrate` Artisan command that waits briefly for database connectivity, acquires a PostgreSQL session advisory lock (`pg_advisory_lock`) when running on `pgsql`, checks Laravel's `Migrator` for missing repository or pending migration files, and runs `migrate --force` only when pending migrations exist. Both `mono` and `server` container entrypoints invoke `db:auto-migrate` by default (`SECPAT_RUN_MIGRATIONS=1`) for long-running runtime processes while skipping one-off CLI commands such as `key:generate`.

**Architecture Diagram:**

```mermaid
flowchart TD
    A[Container Start] --> B{Runtime process & SECPAT_RUN_MIGRATIONS=1?}
    B -- No --> Z[exec CMD]
    B -- Yes --> C[php artisan db:auto-migrate]
    C --> D[Retry DB PDO connection]
    D -- Fails after tries --> F[Exit 1 fail-fast]
    D -- Connected --> E{Driver == pgsql?}
    E -- Yes --> G[SELECT pg_advisory_lock]
    E -- No --> H[Check Migrator pending]
    G --> H
    H -- Pending or no migrations table --> I[Call migrate --force]
    H -- None pending --> J[Skip migrate]
    I --> K[Release pg_advisory_unlock in finally]
    J --> K
    K -- Success --> Z
    K -- Migration error --> F
```

**Tech Stack:** PHP 8.3+/8.4, Laravel 13 Artisan Console & Migrator, PostgreSQL advisory locks, POSIX `/bin/sh` entrypoints, PHPUnit.

**Spec:** [2026-12-26-auto-migration-design.md](file:///home/widi/Belajar/Magang/SecPat/docs/superpowers/specs/2026-12-26-auto-migration-design.md)

## Global Constraints

- Auto-migration must be enabled by default (`SECPAT_RUN_MIGRATIONS=1`) and remain disableable via `SECPAT_RUN_MIGRATIONS=0`.
- Must NOT automatically run seeders (`TvriSiteSeeder`, `TvriOperationalDemoSeeder`).
- Must NOT run migrations or touch DB during one-off utility commands (e.g. `php artisan key:generate --show`, `php artisan security:doctor`).
- Must be idempotent on already-migrated databases and safe on empty databases without a `migrations` table.
- Must fail-fast (exit non-zero) if database connection cannot be established within retries or if `migrate --force` fails.
- Must use PostgreSQL advisory locks (`pg_advisory_lock` / `pg_advisory_unlock`) rather than `cache_locks` so fresh databases without a `cache_locks` table are safe during concurrent container boot.

## Review Focus

- **Database slow to accept connections at boot:** `db:auto-migrate` retries `--tries` times with `--sleep` delay and fails non-zero once exhausted (`test_fails_when_database_is_unreachable`).
- **Migration error while holding PostgreSQL advisory lock:** `pg_advisory_unlock` still executes in `finally` and command returns failure (`test_releases_pgsql_advisory_lock_even_when_migration_fails`).
- **Fresh empty database with no `migrations` table:** `! $migrator->repositoryExists()` triggers `migrate --force` cleanly (`test_runs_migrations_when_repository_does_not_exist`).
- **Already-migrated database on container restart:** zero pending migrations skips `migrate` and returns success (`test_skips_migrate_when_no_pending_migrations_exist`).
- **One-off container command (`php artisan key:generate --show`):** entrypoint skips `db:auto-migrate` and executes command directly (`entrypoint_smoke_test` in Task 2).

---

### Task 1: `db:auto-migrate` Artisan Command and Tests

**Files:**
- Create: `apps/server/app/Console/Commands/AutoMigrateCommand.php`
- Test: `apps/server/tests/Feature/AutoMigrateCommandTest.php`

**Interfaces:**
- Produces: `App\Console\Commands\AutoMigrateCommand` with Artisan signature `db:auto-migrate {--tries=15 : Maximum database connection attempts} {--sleep=2 : Seconds to wait between connection attempts} {--lock-id=91482011 : PostgreSQL advisory lock ID} {--path= : Optional relative or absolute migration path}` returning `Command::SUCCESS` (`0`) or `Command::FAILURE` (`1`).

- [ ] **Step 1: Write the failing tests in `apps/server/tests/Feature/AutoMigrateCommandTest.php`**

Cover all five review-focus cases using isolated temporary SQLite databases/migration directories (so tests never mutate `security_patrol_test` schema) plus a mocked `pgsql` connection for advisory lock pairing:
- `test_runs_migrations_when_repository_does_not_exist`: temp SQLite DB with no tables, temp migration path with 1 migration creating a test table -> `artisan('db:auto-migrate', ['--path' => $migrationDir, '--tries' => 1, '--sleep' => 0])` exits `0` and creates both `migrations` and the test table.
- `test_runs_only_when_pending_migrations_exist_and_skips_when_up_to_date`: after first run, adding a second migration runs it (`exit 0`); running again with no new files outputs `No pending migrations.` and exits `0` without calling `migrate`.
- `test_fails_when_database_is_unreachable`: configure an invalid connection (e.g. non-existent SQLite directory path or invalid host) with `--tries=2 --sleep=0` -> exits `1` and outputs connection failure message.
- `test_releases_pgsql_advisory_lock_even_when_migration_fails`: mock a `pgsql` connection / PDO or `ConnectionInterface` expectation verifying `pg_advisory_lock` is called once and `pg_advisory_unlock` is called once even when a migration throws an exception, and command returns `1`.

- [ ] **Step 2: Run tests to verify they fail**

Run: `cd apps/server && php artisan test --filter=AutoMigrateCommandTest`
Expected: FAIL (`Command "db:auto-migrate" is not defined.`)

- [ ] **Step 3: Implement `App\Console\Commands\AutoMigrateCommand` in `apps/server/app/Console/Commands/AutoMigrateCommand.php`**

Implement:
- `waitForDatabase(ConnectionInterface $connection, int $tries, int $sleepSeconds): void` calling `$connection->getPdo()` with retry loop (`max(1, $tries)`).
- `acquireAdvisoryLock(ConnectionInterface $connection, int $lockId): bool` returning `true` if driver is `pgsql` after `$connection->selectOne('SELECT pg_advisory_lock(?)', [$lockId])`, `false` otherwise.
- `releaseAdvisoryLock(ConnectionInterface $connection, int $lockId): void` calling `$connection->selectOne('SELECT pg_advisory_unlock(?)', [$lockId])` safely in `finally`.
- `hasPendingMigrations(Migrator $migrator, array $paths): bool` checking `! $migrator->getRepository()->repositoryExists()` or `array_diff(array_keys($migrator->getMigrationFiles($paths)), $migrator->getRepository()->getRan()) !== []`.
- When pending, call `$this->call('migrate', $args)` with `'--force' => true` (and `'--path' => $path, '--realpath' => true` when `--path` is set). Note: `$migrator->setConnection($connectionName)` or default connection is respected when `--path` is used; ensure `Artisan::call` / `$this->call` propagates non-zero exit codes as `self::FAILURE` and catches `Throwable` so `finally` always releases the advisory lock before returning `self::FAILURE`.

- [ ] **Step 4: Run tests to verify they pass**

Run: `cd apps/server && php artisan test --filter=AutoMigrateCommandTest`
Expected: PASS (all tests in `AutoMigrateCommandTest` green).

- [ ] **Step 5: Commit Task 1**

```bash
git add apps/server/app/Console/Commands/AutoMigrateCommand.php apps/server/tests/Feature/AutoMigrateCommandTest.php
git commit -m "feat(server): add idempotent db:auto-migrate artisan command"
```

---

### Task 2: Update Container Entrypoints, Compose Configs, and Deployment Docs

**Files:**
- Modify: [infra/deployment/mono/docker-entrypoint.sh](file:///home/widi/Belajar/Magang/SecPat/infra/deployment/mono/docker-entrypoint.sh)
- Modify: [infra/deployment/server/docker-entrypoint.sh](file:///home/widi/Belajar/Magang/SecPat/infra/deployment/server/docker-entrypoint.sh)
- Modify: [infra/docker/.env.mono.example](file:///home/widi/Belajar/Magang/SecPat/infra/docker/.env.mono.example)
- Modify: [infra/docker/compose.mono.yaml](file:///home/widi/Belajar/Magang/SecPat/infra/docker/compose.mono.yaml)
- Modify: [infra/docker/compose.production.yaml](file:///home/widi/Belajar/Magang/SecPat/infra/docker/compose.production.yaml)
- Modify: [infra/deployment/README.md](file:///home/widi/Belajar/Magang/SecPat/infra/deployment/README.md)

**Interfaces:**
- Consumes: `php artisan db:auto-migrate` from Task 1.

- [ ] **Step 1: Update `infra/deployment/mono/docker-entrypoint.sh`**

```diff
-  if [ "${SECPAT_RUN_MIGRATIONS:-0}" = "1" ]; then
-    su-exec www-data php /var/www/html/artisan migrate --force
+  if [ "${SECPAT_RUN_MIGRATIONS:-1}" = "1" ]; then
+    su-exec www-data php /var/www/html/artisan db:auto-migrate
   fi
```

- [ ] **Step 2: Update `infra/deployment/server/docker-entrypoint.sh`**

Run `config:cache`/`route:cache`/`view:cache` and `db:auto-migrate` only when `${1:-}` is `php-fpm` or a long-running artisan runtime (`php artisan queue:work` / `php artisan schedule:work`), and `${SECPAT_RUN_MIGRATIONS:-1}` equals `1`, skipping one-off utility commands such as `php artisan key:generate --show`:

```sh
is_runtime_cmd=0
case "${1:-}" in
  php-fpm) is_runtime_cmd=1 ;;
  php)
    case "${2:-}:${3:-}" in
      artisan:queue:work|artisan:schedule:work|/var/www/html/artisan:queue:work|/var/www/html/artisan:schedule:work)
        is_runtime_cmd=1
        ;;
    esac
    ;;
esac

if [ "$is_runtime_cmd" = "1" ]; then
  if [ "${SECPAT_SKIP_CACHE:-0}" != "1" ]; then
    php /var/www/html/artisan package:discover --ansi >/dev/null 2>&1 || true
    php /var/www/html/artisan config:cache
    php /var/www/html/artisan route:cache
    php /var/www/html/artisan view:cache
  fi

  if [ "${SECPAT_RUN_MIGRATIONS:-1}" = "1" ]; then
    php /var/www/html/artisan db:auto-migrate
  fi
fi
```

- [ ] **Step 3: Update `.env.mono.example`, `compose.mono.yaml`, `compose.production.yaml`, and `infra/deployment/README.md`**

- `.env.mono.example`: change `SECPAT_RUN_MIGRATIONS=0` to `SECPAT_RUN_MIGRATIONS=1` with a comment explaining migrations run automatically when pending (`0` disables).
- `compose.mono.yaml` & `compose.production.yaml`: remove manual `php artisan migrate --force` from the header usage comments and note that pending migrations run automatically on startup.
- `infra/deployment/README.md`: replace `# Migrasi manual, tidak otomatis saat container start` with auto-migration behavior and how to opt out (`SECPAT_RUN_MIGRATIONS=0`).

- [ ] **Step 4: Verify entrypoint syntax and runtime command filtering**

Run shell syntax checks and smoke-test both entrypoints against stub binaries (`php`, `su-exec`, `supervisord`, `php-fpm`) in a temporary directory:
- `sh -n infra/deployment/mono/docker-entrypoint.sh infra/deployment/server/docker-entrypoint.sh`
- Assert `mono/docker-entrypoint.sh` with `supervisord` calls `db:auto-migrate` by default, skips when `SECPAT_RUN_MIGRATIONS=0`, and skips on `php artisan key:generate --show`.
- Assert `server/docker-entrypoint.sh` calls `db:auto-migrate` for `php-fpm` and `php artisan queue:work`, skips when `SECPAT_RUN_MIGRATIONS=0`, and skips on `php artisan key:generate --show`.
- Also run full server test suite (`cd apps/server && php artisan test`) if local PostgreSQL is running, or report exact scope.

- [ ] **Step 5: Commit Task 2**

```bash
git add infra/deployment/mono/docker-entrypoint.sh infra/deployment/server/docker-entrypoint.sh infra/docker/.env.mono.example infra/docker/compose.mono.yaml infra/docker/compose.production.yaml infra/deployment/README.md
git commit -m "feat(infra): enable automatic pending migrations on container boot"
```
