<?php

namespace App\Console\Commands;

use Illuminate\Console\Command;
use Illuminate\Database\ConnectionInterface;
use Illuminate\Database\Migrations\Migrator;
use Illuminate\Support\Facades\DB;
use Throwable;

class AutoMigrateCommand extends Command
{
    protected $signature = 'db:auto-migrate
        {--tries=15 : Maximum database connection attempts}
        {--sleep=2 : Seconds to wait between connection attempts}
        {--lock-id=91482011 : PostgreSQL advisory lock ID}
        {--path= : Optional relative or absolute migration path}';

    protected $description = 'Run pending database migrations automatically when required';

    public function handle(): int
    {
        $tries = max(1, (int) $this->option('tries'));
        $sleepSeconds = max(0, (int) $this->option('sleep'));
        $lockId = (int) $this->option('lock-id');

        $connection = $this->waitForDatabase($tries, $sleepSeconds);
        if ($connection === null) {
            return self::FAILURE;
        }

        $lockAcquired = false;

        try {
            $lockAcquired = $this->acquireAdvisoryLock($connection, $lockId);

            /** @var Migrator $migrator */
            $migrator = app('migrator');
            $pathOption = $this->option('path');
            $resolvedPath = is_string($pathOption) && $pathOption !== ''
                ? $this->resolveMigrationPath($pathOption)
                : null;

            $paths = $resolvedPath !== null
                ? [$resolvedPath]
                : array_merge($migrator->paths(), [$this->laravel->databasePath('migrations')]);

            if (! $this->hasPendingMigrations($migrator, $paths)) {
                $this->info('No pending migrations.');

                return self::SUCCESS;
            }

            $arguments = ['--force' => true];
            if ($resolvedPath !== null) {
                $arguments['--path'] = $resolvedPath;
                $arguments['--realpath'] = true;
            }

            return $this->call('migrate', $arguments) === self::SUCCESS
                ? self::SUCCESS
                : self::FAILURE;
        } catch (Throwable $e) {
            $this->error('Auto-migration failed: '.$e->getMessage());

            return self::FAILURE;
        } finally {
            if ($lockAcquired) {
                $this->releaseAdvisoryLock($connection, $lockId);
            }
        }
    }

    private function waitForDatabase(int $tries, int $sleepSeconds): ?ConnectionInterface
    {
        $lastError = null;

        for ($attempt = 1; $attempt <= $tries; $attempt++) {
            try {
                $connection = DB::connection();
                $connection->getPdo();

                return $connection;
            } catch (Throwable $e) {
                $lastError = $e;
                if ($attempt < $tries && $sleepSeconds > 0) {
                    sleep($sleepSeconds);
                }
            }
        }

        $this->error('Database connection failed: '.($lastError?->getMessage() ?? 'unknown error'));

        return null;
    }

    private function acquireAdvisoryLock(ConnectionInterface $connection, int $lockId): bool
    {
        if ($connection->getDriverName() !== 'pgsql') {
            return false;
        }

        $connection->selectOne('SELECT pg_advisory_lock(?)', [$lockId]);

        return true;
    }

    private function releaseAdvisoryLock(ConnectionInterface $connection, int $lockId): void
    {
        try {
            $connection->selectOne('SELECT pg_advisory_unlock(?)', [$lockId]);
        } catch (Throwable) {
            // Session advisory locks are released automatically when the connection closes.
        }
    }

    /**
     * @param  string[]  $paths
     */
    private function hasPendingMigrations(Migrator $migrator, array $paths): bool
    {
        $repository = $migrator->getRepository();
        if (! $repository->repositoryExists()) {
            return true;
        }

        $files = array_keys($migrator->getMigrationFiles($paths));
        $ran = $repository->getRan();

        return array_diff($files, $ran) !== [];
    }

    private function resolveMigrationPath(string $path): string
    {
        if (str_starts_with($path, '/') || preg_match('/^[A-Za-z]:[\\\\\\/]/', $path) === 1) {
            return $path;
        }

        return $this->laravel->basePath($path);
    }
}
