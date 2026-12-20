import 'dart:io';

import 'package:sqlcipher_flutter_libs/sqlcipher_flutter_libs.dart';
import 'package:sqlite3/open.dart';
import 'package:workmanager/workmanager.dart';

import '../../features/sync/data/datasources/sync_remote_datasource.dart';
import '../../features/sync/data/repositories/media_upload_coordinator.dart';
import '../../features/sync/data/repositories/sync_pull_coordinator.dart';
import '../../features/sync/data/repositories/sync_pull_processor.dart';
import '../../features/sync/data/repositories/sync_repository_impl.dart';
import '../../features/sync/domain/repositories/sync_repository.dart';
import '../database/app_database.dart';
import '../network/api_client.dart';
import '../security/secure_storage.dart';
import '../security/sqlcipher_helper.dart';

const syncPeriodicTaskName = 'periodic-sync';
const syncTaskName = 'syncTask';
const syncOneOffTaskName = 'sync-once';

bool shouldScheduleBackgroundSync({
  required bool authenticated,
  required int pendingCount,
}) =>
    authenticated && pendingCount > 0;

/// Reads the real backlog from SQLite. The bloc's pending count can lag by a
/// frame, which is exactly when the app is backgrounded.
Future<bool> hasPendingWork(AppDatabase database) async {
  if (await database.outboxDao.getPendingCount() > 0) return true;
  final uploads = await database.outboxUploadsDao.getPendingUploads(limit: 1);
  return uploads.isNotEmpty;
}

/// One-off sync for when the app leaves the foreground. Android's periodic
/// work is floored at 15 minutes, but one-off work can run as soon as the
/// network constraint is met.
Future<void> registerOneTimeSync() async {
  if (!Platform.isAndroid) return;

  await Workmanager().registerOneOffTask(
    syncOneOffTaskName,
    syncTaskName,
    constraints: Constraints(networkType: NetworkType.connected),
    existingWorkPolicy: ExistingWorkPolicy.replace,
    backoffPolicy: BackoffPolicy.exponential,
    backoffPolicyDelay: const Duration(minutes: 1),
  );
}

Future<bool> runSyncOnce(SyncRepository repository) async {
  try {
    final result = await repository.syncAll();
    return result.retryable == 0 && !result.pullFailed;
  } catch (_) {
    return false;
  }
}

@pragma('vm:entry-point')
void syncWorkmanagerDispatcher() {
  Workmanager().executeTask((taskName, inputData) async {
    final isSyncTask =
        taskName == syncTaskName || taskName == syncPeriodicTaskName;
    if (!isSyncTask) return true;

    if (Platform.isAndroid) {
      open.overrideFor(OperatingSystem.android, openCipherOnAndroid);
      await applyWorkaroundToOpenSqlCipherOnOldAndroidVersions();
    }

    final secureStorage = SecureStorageImpl();
    try {
      await requireEncryptionKey(secureStorage);
    } on EncryptionKeyMissingException {
      // The main isolate owns first-launch key creation. Skip this run if the
      // app has not finished bootstrapping yet.
      return true;
    }
    if (!await (await appDatabaseFile()).exists()) {
      return true;
    }

    final database = AppDatabase(
      AppDatabase.encryptedConnection(secureStorage, createKeyIfMissing: false),
    );
    try {
      final apiClient = ApiClient(secureStorage: secureStorage);
      final remoteDataSource = SyncRemoteDataSourceImpl(apiClient);
      final repository = SyncRepositoryImpl(
        outboxDao: database.outboxDao,
        syncStateDao: database.syncStateDao,
        remoteDataSource: remoteDataSource,
        deviceIdProvider: secureStorage.getServerDeviceId,
        pullCoordinator: SyncPullCoordinator(
          remoteDataSource: remoteDataSource,
          syncStateDao: database.syncStateDao,
          processor: SyncPullProcessor(database),
        ),
        mediaUploadCoordinator: MediaUploadCoordinator(
          db: database,
          remoteDataSource: remoteDataSource,
        ),
      );
      return await runSyncOnce(repository);
    } catch (_) {
      return false;
    } finally {
      try {
        await database.close();
      } catch (_) {
        // The database may not have opened if the background run failed.
      }
    }
  });
}

Future<void> registerSyncWorkManager() async {
  if (!Platform.isAndroid) return;

  await Workmanager().initialize(syncWorkmanagerDispatcher);
  await Workmanager().registerPeriodicTask(
    syncPeriodicTaskName,
    syncTaskName,
    frequency: const Duration(minutes: 15),
    constraints: Constraints(networkType: NetworkType.connected),
    existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
    backoffPolicy: BackoffPolicy.exponential,
    backoffPolicyDelay: const Duration(minutes: 1),
  );
}

Future<void> cancelSyncWorkManager() async {
  if (!Platform.isAndroid) return;

  await Workmanager().cancelByUniqueName(syncPeriodicTaskName);
  await Workmanager().cancelByUniqueName(syncOneOffTaskName);
}
