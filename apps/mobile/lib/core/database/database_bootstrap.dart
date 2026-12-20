import 'dart:io';

import 'package:secpat_mobile/core/database/app_database.dart';
import 'package:secpat_mobile/core/security/secure_storage.dart';
import 'package:secpat_mobile/core/security/sqlcipher_helper.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite3;

const databaseRecoveryNotice =
    'Database lokal sebelumnya tidak dapat dibuka dan telah dipindahkan ke '
    'berkas cadangan. Aplikasi membuat database baru; data yang belum '
    'tersinkron perlu diambil ulang dari server.';

class DatabaseBootstrapResult {
  const DatabaseBootstrapResult({required this.database, this.recoveryNotice});

  final AppDatabase database;
  final String? recoveryNotice;
}

/// Opens the encrypted database, creating the key on first launch.
///
/// If the file cannot be decrypted with the stored key (SQLITE_NOTADB or
/// SQLITE_CORRUPT), the old file and its WAL/SHM sidecars are renamed aside
/// and a fresh database is created instead of leaving the app permanently
/// unable to start.
Future<DatabaseBootstrapResult> bootstrapDatabase(
  SecureStorage storage, {
  Future<Directory> Function()? directoryProvider,
}) async {
  final file = await appDatabaseFile(directoryProvider: directoryProvider);
  final key = await getOrCreateEncryptionKey(storage);

  String? notice;
  if (await file.exists() && await _isUnreadable(file: file, key: key)) {
    await _quarantine(file);
    notice = databaseRecoveryNotice;
  }

  final database = AppDatabase(openEncryptedDatabase(file: file, key: key));
  await database.customSelect('SELECT 1').get();
  return DatabaseBootstrapResult(database: database, recoveryNotice: notice);
}

Future<bool> _isUnreadable({required File file, required String key}) async {
  sqlite3.Database? database;
  try {
    database = sqlite3.sqlite3.open(file.path);
    database.execute("PRAGMA key = '$key'");
    database.execute('PRAGMA busy_timeout = 5000');
    database.select('SELECT count(*) FROM sqlite_master');
    return false;
  } on sqlite3.SqliteException catch (error) {
    if (error.resultCode == 26 || error.resultCode == 11) {
      return true;
    }
    rethrow;
  } finally {
    database?.dispose();
  }
}

Future<void> _quarantine(File file) async {
  final stamp = DateTime.now().toUtc().microsecondsSinceEpoch;
  for (final suffix in const ['-wal', '-shm', '']) {
    final source = File('${file.path}$suffix');
    if (await source.exists()) {
      await source.rename('${file.path}.corrupt-$stamp$suffix');
    }
  }
}
