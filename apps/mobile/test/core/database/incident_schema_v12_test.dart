import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/core/database/app_database.dart' hide Incident;

/// Simulates a v11 database whose incidents table has no reporter_name column.
/// Opening AppDatabase must run the v12 migration and keep the existing row.
void main() {
  test('migrasi v11 ke v12 menambah reporter_name tanpa kehilangan baris', () async {
    final executor = NativeDatabase.memory(
      setup: (raw) {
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
            building_id TEXT NULL,
            zone_id TEXT NULL,
            room_id TEXT NULL,
            occurred_at_device INTEGER NULL,
            reported_at_device INTEGER NULL,
            received_at_server INTEGER NULL,
            latitude REAL NULL,
            longitude REAL NULL,
            gps_accuracy_m REAL NULL,
            resolved_at INTEGER NULL,
            closed_at INTEGER NULL,
            acknowledgement_state TEXT NOT NULL DEFAULT 'none',
            can_acknowledge INTEGER NOT NULL DEFAULT 0,
            acknowledged_at_device INTEGER NULL,
            acknowledgement_error TEXT NULL
          )
        ''');
        raw.execute('''
          INSERT INTO incidents (id, title, description, status, reporter_user_id)
          VALUES ('old', 'Laporan lama', 'Deskripsi', 'submitted', 'guard-1')
        ''');
        raw.execute('PRAGMA user_version = 11');
      },
    );

    final database = AppDatabase(executor);
    addTearDown(database.close);

    final row = await database.incidentsDao.getIncident('old');
    expect(row, isNotNull);
    expect(row!.title, 'Laporan lama');
    expect(row.reporterName, isNull);

    await (database.update(database.incidents)
          ..where((t) => t.id.equals('old')))
        .write(const IncidentsCompanion(
      reporterName: Value('Budi Santoso'),
    ));

    final updated = await database.incidentsDao.getIncident('old');
    expect(updated?.reporterName, 'Budi Santoso');
  });
}
