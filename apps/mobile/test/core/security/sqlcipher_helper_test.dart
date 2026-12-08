import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:secpat_mobile/core/database/app_database.dart';
import 'package:secpat_mobile/core/security/secure_storage.dart';
import 'package:secpat_mobile/core/security/sqlcipher_helper.dart';

class _InMemorySecureStorage implements SecureStorage {
  final Map<String, String> _values = {};

  @override
  Future<void> clearAuth() async {
    _values.removeWhere((key, _) => !key.startsWith('sqlcipher_'));
  }

  @override
  Future<String?> getAuthToken() async => _values['auth_token'];

  @override
  Future<String?> getCsrfToken() async => _values['csrf_token'];

  @override
  Future<String?> getCachedUserJson() async => _values['cached_user'];

  @override
  Future<String> getOrCreateDeviceUuid() async {
    return _values.putIfAbsent('device_uuid', () => 'test-device-uuid');
  }

  @override
  Future<String?> getServerDeviceId() async => _values['server_device_id'];

  @override
  Future<void> setServerDeviceId(String id) async {
    _values['server_device_id'] = id;
  }

  @override
  Future<void> setCachedUserJson(String json) async {
    _values['cached_user'] = json;
  }

  @override
  Future<String?> getEncryptionKey() async => _values['sqlcipher_encryption_key'];

  @override
  Future<String?> getOfflineTicket() async => _values['offline_ticket'];

  @override
  Future<DateTime?> getOfflineTicketExpiry() async {
    final value = _values['offline_ticket_expiry'];
    return value == null ? null : DateTime.tryParse(value);
  }

  @override
  Future<void> clearOfflineTicket() async {
    _values.remove('offline_ticket');
    _values.remove('offline_ticket_expiry');
  }

  @override
  Future<void> setAuthToken(String token, DateTime expiry) async {
    _values['auth_token'] = token;
  }

  @override
  Future<void> setCsrfToken(String token) async {
    _values['csrf_token'] = token;
  }

  @override
  Future<void> setEncryptionKey(String key) async {
    _values['sqlcipher_encryption_key'] = key;
  }

  @override
  Future<void> setOfflineTicket(String ticket, DateTime expiry) async {
    _values['offline_ticket'] = ticket;
  }
}

void main() {
  group('getOrCreateEncryptionKey', () {
    test('generates a 32 byte key and persists it', () async {
      final storage = _InMemorySecureStorage();

      final key = await getOrCreateEncryptionKey(storage);

      expect(base64.decode(key), hasLength(32));
      expect(await storage.getEncryptionKey(), key);
    });

    test('returns the existing key on later calls', () async {
      final storage = _InMemorySecureStorage();
      await storage.setEncryptionKey(base64.encode(List.filled(32, 7)));

      final key = await getOrCreateEncryptionKey(storage);

      expect(key, base64.encode(List.filled(32, 7)));
    });
  });

  group('openEncryptedDatabase', () {
    late Directory tempDir;
    late File databaseFile;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('secpat_sqlcipher_test');
      databaseFile = File(p.join(tempDir.path, 'secpat.db'));
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('opens a database and keeps data across reopen', () async {
      final key = base64.encode(List.filled(32, 3));

      final first = AppDatabase(
        openEncryptedDatabase(file: databaseFile, key: key),
      );
      await first.customStatement('CREATE TABLE probe (value TEXT)');
      await first.customStatement("INSERT INTO probe VALUES ('ok')");
      await first.close();

      final second = AppDatabase(
        openEncryptedDatabase(file: databaseFile, key: key),
      );
      final rows = await second.customSelect('SELECT value FROM probe').get();
      await second.close();

      expect(rows, hasLength(1));
      expect(rows.single.read<String>('value'), 'ok');
    });

    test('enables foreign key enforcement', () async {
      final db = AppDatabase(
        openEncryptedDatabase(
          file: databaseFile,
          key: base64.encode(List.filled(32, 3)),
        ),
      );

      final rows = await db.customSelect('PRAGMA foreign_keys').get();
      await db.close();

      expect(rows.single.read<int>('foreign_keys'), 1);
    });
  });
}
