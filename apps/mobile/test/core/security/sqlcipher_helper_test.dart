import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:secpat_mobile/core/database/app_database.dart';
import 'package:secpat_mobile/core/security/sqlcipher_helper.dart';

import '../../support/in_memory_secure_storage.dart';

class _RacingSecureStorage extends InMemorySecureStorage {
  final Completer<void> readGate = Completer<void>();
  int encryptionKeyWrites = 0;

  @override
  Future<String?> getEncryptionKey() async {
    final value = await super.getEncryptionKey();
    await readGate.future;
    return value;
  }

  @override
  Future<void> setEncryptionKey(String key) async {
    encryptionKeyWrites++;
    await Future<void>.delayed(const Duration(milliseconds: 10));
    await super.setEncryptionKey(key);
  }
}

void main() {
  group('getOrCreateEncryptionKey', () {
    test('generates a 32 byte key and persists it', () async {
      final storage = InMemorySecureStorage();

      final key = await getOrCreateEncryptionKey(storage);

      expect(base64.decode(key), hasLength(32));
      expect(await storage.getEncryptionKey(), key);
    });

    test('returns the existing key on later calls', () async {
      final storage = InMemorySecureStorage();
      await storage.setEncryptionKey(base64.encode(List.filled(32, 7)));

      final key = await getOrCreateEncryptionKey(storage);

      expect(key, base64.encode(List.filled(32, 7)));
    });

    test('concurrent first-launch calls share one generated key', () async {
      final storage = _RacingSecureStorage();

      final first = getOrCreateEncryptionKey(storage);
      final second = getOrCreateEncryptionKey(storage);
      await Future<void>.delayed(Duration.zero);
      storage.readGate.complete();
      final keys = await Future.wait([first, second]);

      expect(keys[0], keys[1]);
      expect(storage.encryptionKeyWrites, 1);
    });
  });

  group('requireEncryptionKey', () {
    test('throws without creating a key when storage is empty', () async {
      final storage = InMemorySecureStorage();

      await expectLater(
        requireEncryptionKey(storage),
        throwsA(isA<EncryptionKeyMissingException>()),
      );
      expect(await storage.getEncryptionKey(), isNull);
    });

    test('returns the existing key', () async {
      final storage = InMemorySecureStorage();
      await storage.setEncryptionKey('existing-key');

      expect(await requireEncryptionKey(storage), 'existing-key');
    });
  });

  group('encryptedDatabaseFromSecureStorage', () {
    test('does not generate a key when creation is disabled', () async {
      final storage = InMemorySecureStorage();
      final tempDir = await Directory.systemTemp.createTemp(
        'secpat_no_key_test',
      );
      addTearDown(() => tempDir.delete(recursive: true));

      final database = AppDatabase(
        encryptedDatabaseFromSecureStorage(
          storage,
          createKeyIfMissing: false,
          directoryProvider: () async => tempDir,
        ),
      );

      await expectLater(
        database.customSelect('SELECT 1').get(),
        throwsA(isA<EncryptionKeyMissingException>()),
      );
      expect(await storage.getEncryptionKey(), isNull);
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
