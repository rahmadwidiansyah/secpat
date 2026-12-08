import 'dart:io';

import 'package:sqlcipher_flutter_libs/sqlcipher_flutter_libs.dart';
import 'package:sqlite3/open.dart';
import 'package:workmanager/workmanager.dart';

import '../../features/sync/data/datasources/sync_remote_datasource.dart';
import '../../features/sync/data/repositories/sync_pull_coordinator.dart';
import '../../features/sync/data/repositories/sync_pull_processor.dart';
import '../../features/sync/data/repositories/sync_repository_impl.dart';
import '../../features/sync/domain/repositories/sync_repository.dart';
import '../database/app_database.dart';
import '../network/api_client.dart';
import '../security/secure_storage.dart';

const syncPeriodicTaskName = 'periodic-sync';
const syncTaskName = 'syncTask';

Future<bool> runSyncOnce(SyncRepository repository) async {
  try {
    final result = await repository.syncAll();
    return result.retryable == 0;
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
    final database = AppDatabase(AppDatabase.encryptedConnection(secureStorage));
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
      );
      return await runSyncOnce(repository);
    } catch (_) {
      return false;
    } finally {
      await database.close();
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
}
