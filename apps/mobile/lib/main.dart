import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sqlcipher_flutter_libs/sqlcipher_flutter_libs.dart';
import 'package:sqlite3/open.dart';

import 'app.dart';
import 'core/background/sync_worker.dart';
import 'core/database/app_database.dart';
import 'core/security/secure_storage.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (Platform.isAndroid) {
    open.overrideFor(OperatingSystem.android, openCipherOnAndroid);
  }
  await applyWorkaroundToOpenSqlCipherOnOldAndroidVersions();

  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  final secureStorage = SecureStorageImpl();
  final database = AppDatabase(
    AppDatabase.encryptedConnection(secureStorage),
  );

  runApp(SecPatApp(database: database, secureStorage: secureStorage));

  if (Platform.isAndroid) {
    await registerSyncWorkManager();
  }
}
