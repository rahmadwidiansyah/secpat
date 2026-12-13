import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/core/database/app_database.dart' hide Incident;

/// Simulates a v4 database: only the incidents table exists, in its pre-v5
/// shape, with one row and `user_version = 4`. Opening AppDatabase must run the
/// v5 migration and keep the row.
void main() {
  test('migrasi v4 ke v5 menambah kolom tanpa kehilangan baris', () async {
    final executor = NativeDatabase.memory(
      setup: (raw) {
        raw.execute('''
          CREATE TABLE checkpoints (
            id TEXT NOT NULL PRIMARY KEY
          )
        ''');
        raw.execute('''
          CREATE TABLE incidents (
            id TEXT NOT NULL PRIMARY KEY,
            report_number TEXT NULL,
            title TEXT NOT NULL,
            description TEXT NOT NULL,
            status TEXT NOT NULL,
            priority_id TEXT NULL,
            category_id TEXT NULL,
            reporter_user_id TEXT NOT NULL,
            duty_session_id TEXT NULL,
            patrol_session_id TEXT NULL,
            checkpoint_id TEXT NULL,
            occurred_at_device INTEGER NULL,
            reported_at_device INTEGER NULL,
            received_at_server INTEGER NULL,
            latitude REAL NULL,
            longitude REAL NULL,
            gps_accuracy_m REAL NULL,
            resolved_at INTEGER NULL,
            closed_at INTEGER NULL
          )
        ''');
        raw.execute('''
          INSERT INTO incidents (id, title, description, status, reporter_user_id)
          VALUES ('old', 'Laporan lama', 'Deskripsi', 'submitted', 'guard-1')
        ''');
        raw.execute('PRAGMA user_version = 4');
      },
    );

    final database = AppDatabase(executor);
    addTearDown(database.close);

    final row = await database.incidentsDao.getIncident('old');
    expect(row, isNotNull);
    expect(row!.title, 'Laporan lama');
    expect(row.buildingId, isNull);
    expect(row.zoneId, isNull);

    await (database.update(database.incidents)
          ..where((t) => t.id.equals('old')))
        .write(const IncidentsCompanion(
      buildingId: Value('b1'),
      zoneId: Value('z1'),
    ));

    final updated = await database.incidentsDao.getIncident('old');
    expect(updated?.buildingId, 'b1');
    expect(updated?.zoneId, 'z1');
  });
}
