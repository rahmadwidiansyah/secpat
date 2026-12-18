import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/core/database/app_database.dart';

/// Simulates a v6 database whose assignments still carry one route each.
/// Opening AppDatabase must create assignment_routes and backfill it.
void main() {
  test('migrasi v6 ke v7 menyalin rute assignment lama', () async {
    final executor = NativeDatabase.memory(
      setup: (raw) {
        raw.execute('''
          CREATE TABLE routes (
            id TEXT NOT NULL PRIMARY KEY,
            name TEXT NOT NULL
          )
        ''');
        raw.execute('''
          CREATE TABLE assignments (
            id TEXT NOT NULL PRIMARY KEY,
            route_id TEXT NOT NULL,
            expected_patrol_count INTEGER NOT NULL DEFAULT 1
          )
        ''');
        raw.execute("INSERT INTO routes (id, name) VALUES ('route-1', 'Rute Utama')");
        raw.execute('''
          INSERT INTO assignments (id, route_id, expected_patrol_count)
          VALUES ('assignment-1', 'route-1', 3)
        ''');
        raw.execute('PRAGMA user_version = 6');
      },
    );

    final database = AppDatabase(executor);
    addTearDown(database.close);

    final rows = await database.select(database.assignmentRoutes).get();
    expect(rows, hasLength(1));
    expect(rows.single.assignmentId, 'assignment-1');
    expect(rows.single.routeId, 'route-1');
    expect(rows.single.routeName, 'Rute Utama');
    expect(rows.single.expectedPatrolCount, 3);
    expect(rows.single.sortOrder, 0);
  });
}
