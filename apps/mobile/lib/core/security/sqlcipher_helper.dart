import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:secpat_mobile/core/security/secure_storage.dart';

const _encryptionKeyLengthBytes = 32;
const appDatabaseFileName = 'secpat.db';

class EncryptionKeyMissingException implements Exception {
  const EncryptionKeyMissingException();

  @override
  String toString() =>
      'EncryptionKeyMissingException: no SQLCipher key is stored';
}

final Expando<Future<String>> _pendingKeyCreations = Expando<Future<String>>();

/// Returns the SQLCipher key stored in [storage], generating and persisting a
/// new random 256-bit key on first launch.
///
/// Concurrent calls in the same isolate share one creation future, so they
/// cannot generate competing keys for the same database.
Future<String> getOrCreateEncryptionKey(SecureStorage storage) {
  final pending = _pendingKeyCreations[storage];
  if (pending != null) return pending;

  final future = _createOrLoadEncryptionKey(storage);
  _pendingKeyCreations[storage] = future;
  return future.whenComplete(() {
    if (identical(_pendingKeyCreations[storage], future)) {
      _pendingKeyCreations[storage] = null;
    }
  });
}

Future<String> _createOrLoadEncryptionKey(SecureStorage storage) async {
  final existing = await storage.getEncryptionKey();
  if (existing != null && existing.isNotEmpty) {
    return existing;
  }

  final random = Random.secure();
  final bytes = List<int>.generate(
    _encryptionKeyLengthBytes,
    (_) => random.nextInt(256),
  );
  final key = base64.encode(bytes);
  await storage.setEncryptionKey(key);
  return key;
}

/// Reads an existing SQLCipher key without ever creating one.
///
/// Background isolates must use this so they cannot race the main isolate
/// while it generates the first-launch key.
Future<String> requireEncryptionKey(SecureStorage storage) async {
  final existing = await storage.getEncryptionKey();
  if (existing == null || existing.isEmpty) {
    throw const EncryptionKeyMissingException();
  }
  return existing;
}

Future<File> appDatabaseFile({
  Future<Directory> Function()? directoryProvider,
}) async {
  final directory =
      await (directoryProvider ?? getApplicationDocumentsDirectory)();
  return File(p.join(directory.path, appDatabaseFileName));
}

/// Must run AFTER `PRAGMA key` on an encrypted database.
///
/// WAL lets the UI read while sync push/pull write; the busy timeout turns
/// transient SQLITE_BUSY contention into a short wait instead of an error.
void applySqlitePragmas(dynamic database) {
  // Wait for locks before WAL itself needs one: concurrent isolates can open
  // the same database while another writes.
  database.execute('PRAGMA busy_timeout = 5000');
  database.execute('PRAGMA journal_mode = WAL');
  database.execute('PRAGMA synchronous = NORMAL');
}

/// Opens a SQLCipher encrypted database at [file] using [key].
QueryExecutor openEncryptedDatabase({
  required File file,
  required String key,
}) {
  return NativeDatabase(
    file,
    setup: (database) {
      // The key must be the first pragma on an encrypted database.
      database.execute("PRAGMA key = '$key'");
      database.execute('PRAGMA foreign_keys = ON');
      applySqlitePragmas(database);
    },
  );
}

/// Lazily opens the app database in the application documents directory,
/// fetching or creating the SQLCipher key from [storage] on first use.
QueryExecutor encryptedDatabaseFromSecureStorage(
  SecureStorage storage, {
  bool createKeyIfMissing = true,
  Future<Directory> Function()? directoryProvider,
}) {
  return LazyDatabase(() async {
    final key = createKeyIfMissing
        ? await getOrCreateEncryptionKey(storage)
        : await requireEncryptionKey(storage);
    final file = await appDatabaseFile(directoryProvider: directoryProvider);

    return openEncryptedDatabase(file: file, key: key);
  });
}
