import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/core/database/app_database.dart';

/// Simulates a v7 database whose incidents table has no acknowledgement
/// columns. Opening AppDatabase must run the v8 migration without losing rows.
void main() {
  test('migrasi v7 ke v8 memisahkan acknowledgement dari status', () async {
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
            closed_at INTEGER NULL
          )
        ''');
        raw.execute('''
          CREATE TABLE outbox (
            id TEXT NOT NULL PRIMARY KEY,
            event_type TEXT NOT NULL,
            payload_json TEXT NOT NULL,
            status TEXT NOT NULL,
            last_error TEXT NULL,
            created_at INTEGER NOT NULL
          )
        ''');
        raw.execute('''
          INSERT INTO incidents (id, title, description, status, reporter_user_id)
          VALUES
            ('old-ack', 'Ack lama', 'Deskripsi', 'acknowledged', 'guard-1'),
            ('old-normal', 'Normal', 'Deskripsi', 'submitted', 'guard-1'),
            ('ack-pending', 'Ack pending', 'Deskripsi', 'acknowledged', 'guard-1'),
            ('ack-synced', 'Ack synced', 'Deskripsi', 'acknowledged', 'guard-1'),
            ('ack-rejected', 'Ack rejected', 'Deskripsi', 'acknowledged', 'guard-1')
        ''');
        raw.execute('''
          INSERT INTO outbox (id, event_type, payload_json, status, last_error, created_at)
          VALUES
            ('o1', 'incident.acknowledged', '{"incident_id":"ack-pending"}', 'pending', NULL, 1),
            ('o2', 'incident.acknowledged', '{"incident_id":"ack-synced"}', 'synced', NULL, 2),
            ('o3', 'incident.acknowledged', '{"incident_id":"ack-rejected"}', 'rejected', 'Hanya penerima', 3)
        ''');
        raw.execute('PRAGMA user_version = 7');
      },
    );

    final database = AppDatabase(executor);
    addTearDown(database.close);

    final ack = await database.incidentsDao.getIncident('old-ack');
    expect(ack!.status, 'submitted');
    expect(ack.acknowledgementState, 'none');

    final normal = await database.incidentsDao.getIncident('old-normal');
    expect(normal!.status, 'submitted');
    expect(normal.acknowledgementState, 'none');

    expect((await database.incidentsDao.getIncident('ack-pending'))!.acknowledgementState, 'syncing');
    expect((await database.incidentsDao.getIncident('ack-synced'))!.acknowledgementState, 'acknowledged');

    final rejected = await database.incidentsDao.getIncident('ack-rejected');
    expect(rejected!.acknowledgementState, 'rejected');
    expect(rejected.acknowledgementError, 'Hanya penerima');

    final count = await database.customSelect('SELECT COUNT(*) AS c FROM incidents').getSingle();
    expect(count.data['c'], 5);
  });
}
