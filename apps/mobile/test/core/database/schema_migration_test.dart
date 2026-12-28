import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/core/database/app_database.dart';
import 'package:drift/native.dart';

void main() {
  group('AppDatabase schema migration', () {
    late AppDatabase db;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
    });

    tearDown(() async {
      await db.close();
    });

    test('schemaVersion is 12', () {
      expect(db.schemaVersion, 12);
    });

    test('incidents table has reporter_name column', () async {
      final columns = await db.customSelect('PRAGMA table_info(incidents)').get();
      final columnNames = columns.map((c) => c.data['name'] as String).toSet();
      expect(columnNames, contains('reporter_name'));
    });

    test('assignment_routes table exists after migration', () async {
      final tables = await db.customSelect(
        'SELECT name FROM sqlite_master WHERE type="table" AND name="assignment_routes"',
      ).get();
      expect(tables, isNotEmpty);
    });

    test('routes table has selfie_challenges column', () async {
      final columns = await db.customSelect('PRAGMA table_info(routes)').get();
      final columnNames = columns.map((c) => c.data['name'] as String).toSet();
      expect(columnNames, contains('selfie_challenges'));
    });

    test('checkpoint_checklist_items table exists after migration', () async {
      final tables = await db.customSelect(
        'SELECT name FROM sqlite_master WHERE type="table" AND name="checkpoint_checklist_items"',
      ).get();
      expect(tables, isNotEmpty);
    });

    test('outbox_uploads table exists after migration', () async {
      // Verify table exists by querying sqlite_master
      final tables = await db.customSelect(
        'SELECT name FROM sqlite_master WHERE type="table" AND name="outbox_uploads"',
      ).get();
      expect(tables, isNotEmpty);
    });

    test('qr_signing_keys table exists after migration', () async {
      final tables = await db.customSelect(
        'SELECT name FROM sqlite_master WHERE type="table" AND name="qr_signing_keys"',
      ).get();
      expect(tables, isNotEmpty);
    });

    test('checkpoint_qr_codes table exists after migration', () async {
      final tables = await db.customSelect(
        'SELECT name FROM sqlite_master WHERE type="table" AND name="checkpoint_qr_codes"',
      ).get();
      expect(tables, isNotEmpty);
    });

    test('outbox table has new columns', () async {
      final columns = await db.customSelect(
        'PRAGMA table_info(outbox)',
      ).get();
      final columnNames = columns.map((c) => c.data['name'] as String).toSet();
      expect(columnNames, contains('local_sequence'));
      expect(columnNames, contains('payload_hash'));
      expect(columnNames, contains('recorded_at_device'));
      expect(columnNames, contains('device_timezone'));
      expect(columnNames, contains('schema_version'));
      expect(columnNames, contains('sync_batch_id'));
      expect(columnNames, contains('error_code'));
      expect(columnNames, contains('archived_at'));
      expect(columnNames, contains('archive_reason'));
    });

    test('patrol_events table has new columns', () async {
      final columns = await db.customSelect(
        'PRAGMA table_info(patrol_events)',
      ).get();
      final columnNames = columns.map((c) => c.data['name'] as String).toSet();
      expect(columnNames, contains('local_sequence'));
      expect(columnNames, contains('payload_hash'));
      expect(columnNames, contains('recorded_at_device'));
      expect(columnNames, contains('device_timezone'));
      expect(columnNames, contains('face_result'));
      expect(columnNames, contains('face_liveness'));
      expect(columnNames, contains('face_model_version'));
    });

    test('patrol_findings table exists after migration', () async {
      final tables = await db.customSelect(
        'SELECT name FROM sqlite_master WHERE type="table" AND name="patrol_findings"',
      ).get();
      expect(tables, isNotEmpty);
    });

    test('patrol_findings has finding columns', () async {
      final columns = await db.customSelect(
        'PRAGMA table_info(patrol_findings)',
      ).get();
      final columnNames = columns.map((c) => c.data['name'] as String).toSet();
      expect(columnNames, containsAll(<String>[
        'id',
        'patrol_session_id',
        'checkpoint_id',
        'source',
        'note',
        'urgency',
        'handling_status',
        'resolution_note',
        'resolved_at',
        'server_finding_id',
        'sync_status',
        'occurred_at_device',
        'created_at',
      ]));
    });

    test('media_assets table has patrol_finding_id column', () async {
      final columns = await db.customSelect(
        'PRAGMA table_info(media_assets)',
      ).get();
      final columnNames = columns.map((c) => c.data['name'] as String).toSet();
      expect(columnNames, contains('patrol_finding_id'));
    });

    test('sync_state table can store new keys', () async {
      await db.syncStateDao.setSyncState('installation_id', '"test-installation-id"');
      await db.syncStateDao.setSyncState('client_version', '"1.0.0"');
      await db.syncStateDao.setSyncState('last_sync_token', '"token-123"');
      await db.syncStateDao.setSyncState('last_synced_at', '"2026-01-01T00:00:00.000Z"');
      await db.syncStateDao.setSyncState('retry_wait', '300');
      await db.syncStateDao.setSyncState('sync_cursor', '12345');

      final installationId = await db.syncStateDao.getSyncState('installation_id');
      final clientVersion = await db.syncStateDao.getSyncState('client_version');
      final lastSyncToken = await db.syncStateDao.getSyncState('last_sync_token');
      final lastSyncedAt = await db.syncStateDao.getSyncState('last_synced_at');
      final retryWait = await db.syncStateDao.getSyncState('retry_wait');
      final syncCursor = await db.syncStateDao.getSyncState('sync_cursor');

      expect(installationId, '"test-installation-id"');
      expect(clientVersion, '"1.0.0"');
      expect(lastSyncToken, '"token-123"');
      expect(lastSyncedAt, '"2026-01-01T00:00:00.000Z"');
      expect(retryWait, '300');
      expect(syncCursor, '12345');
    });
  });
}