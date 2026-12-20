import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:secpat_mobile/core/database/database_bootstrap.dart';

import '../../support/in_memory_secure_storage.dart';

void main() {
  group('bootstrapDatabase', () {
    late Directory tempDir;
    late File databaseFile;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('secpat_bootstrap_test');
      databaseFile = File(p.join(tempDir.path, 'secpat.db'));
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test(
      'quarantines an unreadable database and starts fresh with a notice',
      () async {
        final storage = InMemorySecureStorage();
        await databaseFile.writeAsBytes(
          List<int>.generate(4096, (index) => index % 251),
        );
        final walFile = File('${databaseFile.path}-wal');
        await walFile.writeAsBytes([1, 2, 3]);

        final result = await bootstrapDatabase(
          storage,
          directoryProvider: () async => tempDir,
        );
        addTearDown(result.database.close);

        final rows = await result.database.customSelect('SELECT 1 AS ok').get();
        expect(rows.single.read<int>('ok'), 1);
        expect(result.recoveryNotice, isNotNull);

        final quarantined = tempDir
            .listSync()
            .whereType<File>()
            .map((file) => p.basename(file.path))
            .where((name) => name.startsWith('secpat.db.corrupt-'))
            .toList();
        expect(quarantined.where((name) => !name.endsWith('-wal')).length, 1);
        final remainingWal = await walFile.exists()
            ? await walFile.readAsBytes()
            : const <int>[];
        expect(remainingWal, isNot([1, 2, 3]));
      },
    );

    test('keeps data when the database is readable', () async {
      final storage = InMemorySecureStorage();
      final first = await bootstrapDatabase(
        storage,
        directoryProvider: () async => tempDir,
      );
      await first.database.customStatement('CREATE TABLE probe (value TEXT)');
      await first.database.customStatement("INSERT INTO probe VALUES ('kept')");
      await first.database.close();

      final second = await bootstrapDatabase(
        storage,
        directoryProvider: () async => tempDir,
      );
      addTearDown(second.database.close);

      final rows = await second.database
          .customSelect('SELECT value FROM probe')
          .get();
      expect(rows.single.read<String>('value'), 'kept');
      expect(second.recoveryNotice, isNull);
    });
  });
}
