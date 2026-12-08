import 'dart:convert';

import 'package:drift/drift.dart';

import 'package:secpat_mobile/core/database/app_database.dart';
import 'package:secpat_mobile/features/master_sync/data/datasources/master_sync_remote_datasource.dart';
import 'package:secpat_mobile/features/master_sync/domain/repositories/master_sync_repository.dart';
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
    await _processor.apply(_bootstrapToChanges(bootstrap));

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

  List<Map<String, dynamic>> _bootstrapToChanges(
    Map<String, dynamic> bootstrap,
  ) {
    final changes = <Map<String, dynamic>>[];

    void add(String entityType, Map<String, dynamic> payload) {
      final id = payload['id']?.toString() ?? '';
      changes.add({
        'entity_type': entityType,
        'entity_id': id,
        'operation': 'upsert',
        'payload': payload,
      });
    }

    for (final raw in _list(bootstrap['checkpoints'])) {
      final checkpoint = _map(raw);
      final zone = checkpoint['zone'];
      if (zone is Map) {
        final zoneMap = _map(zone);
        final building = zoneMap['building'];
        if (building is Map) {
          add('building', _map(building));
        }
        add('zone', zoneMap);
      }
      add('checkpoint', checkpoint);
    }

    for (final raw in _list(bootstrap['routes'])) {
      final route = _map(raw);
      add('route', route);
      for (final rc in _list(route['checkpoints'])) {
        add('route_checkpoint', _map(rc));
      }
    }

    for (final raw in _list(bootstrap['assignments'])) {
      final assignment = _map(raw);
      final schedule = assignment['schedule'];
      if (schedule is Map) {
        final scheduleMap = _map(schedule);
        final shift = scheduleMap['shift'];
        if (shift is Map) {
          add('shift', _map(shift));
        }
        add('schedule', scheduleMap);
      }
      add('assignment', assignment);
    }

    for (final raw in _list(bootstrap['qr_keys'])) {
      final key = _map(raw);
      // Bootstrap memakai key_id/valid_from/valid_until; processor memakai
      // id/created_at/not_after.
      key['id'] = key['id'] ?? key['key_id'];
      key['not_after'] = key['not_after'] ?? key['valid_until'];
      key['created_at'] = key['created_at'] ?? key['valid_from'];
      add('qr_key', key);
    }

    return changes;
  }

  static List<dynamic> _list(dynamic value) {
    if (value is List) return value;
    return const [];
  }

  static Map<String, dynamic> _map(dynamic value) {
    if (value is Map) return Map<String, dynamic>.from(value);
    return const {};
  }
}
