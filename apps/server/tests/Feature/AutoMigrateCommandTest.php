<?php

namespace Tests\Feature;

use Illuminate\Database\ConnectionInterface;
use Illuminate\Database\Migrations\MigrationRepositoryInterface;
use Illuminate\Database\Migrations\Migrator;
use Illuminate\Support\Facades\DB;
use Mockery;
use PDO;
use RuntimeException;
use Tests\TestCase;

class AutoMigrateCommandTest extends TestCase
{
    public static array $executedMigrations = [];

    public static array $events = [];

    private string $migrationDir;

    protected function setUp(): void
    {
        parent::setUp();

        self::$executedMigrations = [];
        self::$events = [];
        $this->migrationDir = sys_get_temp_dir().'/secpat_auto_migrate_'.uniqid('', true);
        mkdir($this->migrationDir, 0777, true);
    }

    protected function tearDown(): void
    {
        foreach (glob($this->migrationDir.'/*.php') ?: [] as $file) {
            @unlink($file);
        }
        @rmdir($this->migrationDir);

        parent::tearDown();
    }

    public function test_runs_migrations_when_repository_does_not_exist(): void
    {
        $this->writeMigrationFile('2026_12_26_000001_create_alpha.php', 'alpha');

        $repo = $this->installInMemoryMigrator(exists: false);
        $this->mockPgsqlConnection(lockCalls: 1, unlockCalls: 1);

        $this->artisan('db:auto-migrate', [
            '--path' => $this->migrationDir,
            '--tries' => 1,
            '--sleep' => 0,
        ])->assertExitCode(0);

        $this->assertTrue($repo->repositoryExists());
        $this->assertSame(['alpha'], self::$executedMigrations);
        $this->assertSame(['2026_12_26_000001_create_alpha'], $repo->getRan());
        $this->assertSame(['lock', 'up:alpha', 'unlock'], self::$events);
    }

    public function test_runs_only_when_pending_migrations_exist_and_skips_when_up_to_date(): void
    {
        $this->writeMigrationFile('2026_12_26_000001_create_alpha.php', 'alpha');

        $repo = $this->installInMemoryMigrator(exists: true, ran: ['2026_12_26_000001_create_alpha']);
        $this->writeMigrationFile('2026_12_26_000002_create_beta.php', 'beta');
        $this->mockPgsqlConnection(lockCalls: 2, unlockCalls: 2);

        $this->artisan('db:auto-migrate', [
            '--path' => $this->migrationDir,
            '--tries' => 1,
            '--sleep' => 0,
        ])->assertExitCode(0);

        $this->assertSame(['beta'], self::$executedMigrations);
        $this->assertSame(
            ['2026_12_26_000001_create_alpha', '2026_12_26_000002_create_beta'],
            $repo->getRan(),
        );

        $this->artisan('db:auto-migrate', [
            '--path' => $this->migrationDir,
            '--tries' => 1,
            '--sleep' => 0,
        ])
            ->expectsOutputToContain('No pending migrations.')
            ->assertExitCode(0);

        $this->assertSame(['beta'], self::$executedMigrations);
        $this->assertSame(['lock', 'up:beta', 'unlock', 'lock', 'unlock'], self::$events);
    }

    public function test_fails_when_database_is_unreachable(): void
    {
        $connection = Mockery::mock(ConnectionInterface::class);
        $connection->shouldReceive('getPdo')
            ->times(3)
            ->andThrow(new RuntimeException('Connection refused'));

        DB::shouldReceive('connection')->andReturn($connection);

        $this->artisan('db:auto-migrate', [
            '--path' => $this->migrationDir,
            '--tries' => 3,
            '--sleep' => 0,
        ])
            ->expectsOutputToContain('Database connection failed')
            ->assertExitCode(1);
    }

    public function test_retries_and_succeeds_when_database_becomes_ready(): void
    {
        $this->writeMigrationFile('2026_12_26_000001_create_alpha.php', 'alpha');
        $this->installInMemoryMigrator(exists: false);

        $pdo = Mockery::mock(PDO::class);
        $connection = Mockery::mock(ConnectionInterface::class);
        $attempts = 0;
        $connection->shouldReceive('getPdo')
            ->twice()
            ->andReturnUsing(function () use (&$attempts, $pdo) {
                $attempts++;
                if ($attempts === 1) {
                    throw new RuntimeException('Starting up');
                }

                return $pdo;
            });
        $connection->shouldReceive('getDriverName')->andReturn('pgsql');
        $connection->shouldReceive('selectOne')
            ->once()
            ->with('SELECT pg_advisory_lock(?)', [91482011])
            ->andReturnUsing(function () {
                self::$events[] = 'lock';

                return (object) ['pg_advisory_lock' => ''];
            });
        $connection->shouldReceive('selectOne')
            ->once()
            ->with('SELECT pg_advisory_unlock(?)', [91482011])
            ->andReturnUsing(function () {
                self::$events[] = 'unlock';

                return (object) ['pg_advisory_unlock' => true];
            });

        DB::shouldReceive('connection')->andReturn($connection);

        $this->artisan('db:auto-migrate', [
            '--path' => $this->migrationDir,
            '--tries' => 3,
            '--sleep' => 0,
        ])->assertExitCode(0);

        $this->assertSame(['alpha'], self::$executedMigrations);
        $this->assertSame(['lock', 'up:alpha', 'unlock'], self::$events);
    }

    public function test_releases_pgsql_advisory_lock_even_when_migration_fails(): void
    {
        $this->writeFailingMigrationFile('2026_12_26_000001_failing.php');
        $this->installInMemoryMigrator(exists: false);
        $this->mockPgsqlConnection(lockCalls: 1, unlockCalls: 1);

        $this->artisan('db:auto-migrate', [
            '--path' => $this->migrationDir,
            '--tries' => 1,
            '--sleep' => 0,
        ])
            ->expectsOutputToContain('Simulated migration failure')
            ->assertExitCode(1);

        $this->assertSame(['lock', 'up:failing', 'unlock'], self::$events);
    }

    public function test_skips_advisory_lock_on_non_pgsql_driver(): void
    {
        $this->writeMigrationFile('2026_12_26_000001_create_alpha.php', 'alpha');
        $this->installInMemoryMigrator(exists: false);

        $pdo = Mockery::mock(PDO::class);
        $connection = Mockery::mock(ConnectionInterface::class);
        $connection->shouldReceive('getPdo')->andReturn($pdo);
        $connection->shouldReceive('getDriverName')->andReturn('mysql');
        $connection->shouldNotReceive('selectOne');

        DB::shouldReceive('connection')->andReturn($connection);

        $this->artisan('db:auto-migrate', [
            '--path' => $this->migrationDir,
            '--tries' => 1,
            '--sleep' => 0,
        ])->assertExitCode(0);

        $this->assertSame(['alpha'], self::$executedMigrations);
        $this->assertSame(['up:alpha'], self::$events);
    }

    public function test_swallows_unlock_exception_without_masking_migration_outcome(): void
    {
        $this->writeFailingMigrationFile('2026_12_26_000001_failing.php');
        $this->installInMemoryMigrator(exists: false);

        $pdo = Mockery::mock(PDO::class);
        $connection = Mockery::mock(ConnectionInterface::class);
        $connection->shouldReceive('getPdo')->andReturn($pdo);
        $connection->shouldReceive('getDriverName')->andReturn('pgsql');
        $connection->shouldReceive('selectOne')
            ->once()
            ->with('SELECT pg_advisory_lock(?)', [91482011])
            ->andReturnUsing(function () {
                self::$events[] = 'lock';

                return (object) ['pg_advisory_lock' => ''];
            });
        $connection->shouldReceive('selectOne')
            ->once()
            ->with('SELECT pg_advisory_unlock(?)', [91482011])
            ->andThrow(new RuntimeException('Unlock failed after disconnect'));

        DB::shouldReceive('connection')->andReturn($connection);

        $this->artisan('db:auto-migrate', [
            '--path' => $this->migrationDir,
            '--tries' => 1,
            '--sleep' => 0,
        ])
            ->expectsOutputToContain('Simulated migration failure')
            ->assertExitCode(1);

        $this->assertSame(['lock', 'up:failing'], self::$events);
    }

    private function mockPgsqlConnection(int $lockCalls, int $unlockCalls): void
    {
        $pdo = Mockery::mock(PDO::class);
        $connection = Mockery::mock(ConnectionInterface::class);
        $connection->shouldReceive('getPdo')->andReturn($pdo);
        $connection->shouldReceive('getDriverName')->andReturn('pgsql');
        $connection->shouldReceive('selectOne')
            ->times($lockCalls)
            ->with('SELECT pg_advisory_lock(?)', [91482011])
            ->andReturnUsing(function () {
                self::$events[] = 'lock';

                return (object) ['pg_advisory_lock' => ''];
            });
        $connection->shouldReceive('selectOne')
            ->times($unlockCalls)
            ->with('SELECT pg_advisory_unlock(?)', [91482011])
            ->andReturnUsing(function () {
                self::$events[] = 'unlock';

                return (object) ['pg_advisory_unlock' => true];
            });

        DB::shouldReceive('connection')->andReturn($connection);
    }

    /**
     * @param  string[]  $ran
     */
    private function installInMemoryMigrator(bool $exists, array $ran = []): InMemoryMigrationRepository
    {
        $repo = new InMemoryMigrationRepository($exists, $ran);
        $this->app->instance('migration.repository', $repo);
        $this->app->instance(
            'migrator',
            new Migrator($repo, $this->app['db'], $this->app['files'], $this->app['events']),
        );

        return $repo;
    }

    private function writeMigrationFile(string $filename, string $label): void
    {
        $code = <<<PHP
<?php

use Illuminate\Database\Migrations\Migration;
use Tests\Feature\AutoMigrateCommandTest;

return new class extends Migration {
    public \$withinTransaction = false;

    public function up(): void
    {
        AutoMigrateCommandTest::\$events[] = 'up:{$label}';
        AutoMigrateCommandTest::\$executedMigrations[] = '{$label}';
    }
};
PHP;

        file_put_contents($this->migrationDir.'/'.$filename, $code);
    }

    private function writeFailingMigrationFile(string $filename): void
    {
        $code = <<<'PHP'
<?php

use Illuminate\Database\Migrations\Migration;
use Tests\Feature\AutoMigrateCommandTest;

return new class extends Migration {
    public $withinTransaction = false;

    public function up(): void
    {
        AutoMigrateCommandTest::$events[] = 'up:failing';
        throw new RuntimeException('Simulated migration failure');
    }
};
PHP;

        file_put_contents($this->migrationDir.'/'.$filename, $code);
    }
}

class InMemoryMigrationRepository implements MigrationRepositoryInterface
{
    private bool $exists;

    /** @var array<int, array{migration: string, batch: int}> */
    private array $entries = [];

    /**
     * @param  string[]  $ran
     */
    public function __construct(bool $exists, array $ran = [])
    {
        $this->exists = $exists;
        foreach ($ran as $name) {
            $this->entries[] = ['migration' => $name, 'batch' => 1];
        }
    }

    public function getRan()
    {
        return array_column($this->entries, 'migration');
    }

    public function getMigrations($steps)
    {
        return array_map(
            fn (array $entry, int $i): object => (object) [
                'id' => $i + 1,
                'migration' => $entry['migration'],
                'batch' => $entry['batch'],
            ],
            array_slice(array_reverse($this->entries), 0, $steps),
            array_keys(array_slice(array_reverse($this->entries), 0, $steps)),
        );
    }

    public function getMigrationsByBatch($batch)
    {
        $filtered = array_values(array_filter(
            $this->entries,
            fn (array $entry): bool => $entry['batch'] === $batch,
        ));

        return array_map(
            fn (array $entry, int $i): object => (object) [
                'id' => $i + 1,
                'migration' => $entry['migration'],
                'batch' => $entry['batch'],
            ],
            $filtered,
            array_keys($filtered),
        );
    }

    public function getLast()
    {
        if ($this->entries === []) {
            return [];
        }
        $maxBatch = max(array_column($this->entries, 'batch'));

        return $this->getMigrationsByBatch($maxBatch);
    }

    public function getMigrationBatches()
    {
        $batches = [];
        foreach ($this->entries as $entry) {
            $batches[$entry['migration']] = $entry['batch'];
        }

        return $batches;
    }

    public function log($file, $batch)
    {
        $this->entries[] = ['migration' => $file, 'batch' => $batch];
    }

    public function delete($migration)
    {
        $this->entries = array_values(array_filter(
            $this->entries,
            fn (array $entry): bool => $entry['migration'] !== $migration->migration,
        ));
    }

    public function getNextBatchNumber()
    {
        if ($this->entries === []) {
            return 1;
        }

        return max(array_column($this->entries, 'batch')) + 1;
    }

    public function createRepository()
    {
        $this->exists = true;
    }

    public function repositoryExists()
    {
        return $this->exists;
    }

    public function deleteRepository()
    {
        $this->exists = false;
        $this->entries = [];
    }

    public function setSource($name)
    {
        // No-op for in-memory repository.
    }
}
