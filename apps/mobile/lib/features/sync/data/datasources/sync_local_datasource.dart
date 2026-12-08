import 'dart:convert';

import 'package:secpat_mobile/core/database/app_database.dart';
import 'package:secpat_mobile/core/database/dao/outbox_dao.dart';
import 'package:secpat_mobile/core/database/dao/sync_state_dao.dart';

class SyncLocalDataSource {
  final OutboxDao outboxDao;
  final SyncStateDao syncStateDao;

  SyncLocalDataSource({required this.outboxDao, required this.syncStateDao});

  Future<List<OutboxData>> getPending({int limit = 50}) async {
    return outboxDao.getPendingOutbox(limit: limit);
  }

  Future<void> markSynced(String id, DateTime sentAt) async {
    await outboxDao.markOutboxSynced(id, sentAt);
  }

  Future<void> markRetry(String id, String error) async {
    await outboxDao.incrementAttempts(id, error);
  }

  Future<void> markRejected(String id, String error) async {
    await outboxDao.markOutboxRejected(id, error);
  }

  Future<int> getPendingCount() async {
    return outboxDao.getPendingCount();
  }

  Future<Map<String, String>> readStringMap(String key) async {
    final raw = await syncStateDao.getSyncState(key);
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return {};
      return decoded.map(
        (key, value) => MapEntry(key.toString(), value.toString()),
      );
    } on FormatException {
      return {};
    }
  }

  Future<void> writeStringMap(String key, Map<String, String> value) async {
    await syncStateDao.setSyncState(key, jsonEncode(value));
  }

  Future<int> readInt(String key) async {
    final raw = await syncStateDao.getSyncState(key);
    if (raw == null || raw.isEmpty) return 0;
    final decoded = jsonDecode(raw);
    return decoded is num ? decoded.toInt() : int.tryParse(raw) ?? 0;
  }

  Future<void> writeInt(String key, int value) async {
    await syncStateDao.setSyncState(key, jsonEncode(value));
  }
}
