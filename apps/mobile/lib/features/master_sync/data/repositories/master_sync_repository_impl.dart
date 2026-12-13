import 'dart:convert';


import 'package:drift/drift.dart';

import 'package:secpat_mobile/core/database/app_database.dart';
import 'package:secpat_mobile/features/master_sync/data/datasources/master_sync_remote_datasource.dart';
import 'package:secpat_mobile/features/master_sync/domain/repositories/master_sync_repository.dart';
import 'package:secpat_mobile/features/sync/data/bootstrap_changes.dart';
import 'package:secpat_mobile/features/sync/data/repositories/sync_pull_processor.dart';

class MasterSyncRepositoryImpl implements MasterSyncRepository {
  final MasterSyncRemoteDataSource _remote;
  final AppDatabase _db;
  final SyncPullProcessor _processor;

  MasterSyncRepositoryImpl(this._remote, this._db, this._processor);

  @override
  Future<void> syncMasterData() async {
    final bootstrap = await _remote.fetchBootstrap();

    // Satu transaksi untuk seluruh entity master. Payload bootstrap mengikuti
    // bentuk change-feed, jadi mapping lokal tetap satu sumber dengan pull.
    await _processor.apply(bootstrapToChanges(bootstrap));

    // Prioritas insiden tidak termasuk payload bootstrap dan endpoint-nya bisa
    // belum tersedia di server. Kegagalan di sini tidak boleh menggagalkan
    // sinkronisasi master yang lain.
    try {
      final priorities = await _remote.fetchPriorities();
      if (priorities.isNotEmpty) {
        await _db.transaction(() async {
          for (final priority in priorities) {
            await _db.incidentPrioritiesDao.insertPriority(
              IncidentPrioritiesCompanion.insert(
                id: priority.id,
                code: priority.code,
                name: priority.name,
                color: Value(priority.color),
                sortOrder: priority.sortOrder,
                createdAt: Value(priority.createdAt),
              ),
            );
          }
        });
      }
    } catch (_) {
      // Best-effort: prioritas akan dicoba lagi pada sync master berikutnya.
    }

    final cursor = bootstrap['initial_change_cursor'];
    if (cursor is num) {
      await _db.syncStateDao.setSyncState(
        'last_pull_cursor',
        jsonEncode(cursor.toInt()),
      );
    }
  }
}
