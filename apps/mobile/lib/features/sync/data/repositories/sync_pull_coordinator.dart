import 'dart:convert';

import 'package:secpat_mobile/core/database/dao/sync_state_dao.dart';

import '../bootstrap_changes.dart';
import '../datasources/sync_remote_datasource.dart';
import 'sync_pull_processor.dart';

class SyncPullCoordinator {
  final SyncRemoteDataSource _remoteDataSource;
  final SyncStateDao _syncStateDao;
  final SyncPullProcessor _processor;

  SyncPullCoordinator({
    required SyncRemoteDataSource remoteDataSource,
    required SyncStateDao syncStateDao,
    required SyncPullProcessor processor,
  })  : _remoteDataSource = remoteDataSource,
        _syncStateDao = syncStateDao,
        _processor = processor;

  Future<int> syncPull({
    int limit = 200,
    Future<void> Function()? recoverFromExpiredCursor,
  }) async {
    var cursor = await _readInt('last_pull_cursor');
    var attemptedRecovery = false;

    while (true) {
      SyncPullResponse page;
      try {
        page = await _remoteDataSource.pull(cursor: cursor, limit: limit);
      } catch (e) {
        if (_isCursorExpired(e) && recoverFromExpiredCursor != null && !attemptedRecovery) {
          attemptedRecovery = true;
          await recoverFromExpiredCursor();
          // Recovery applied the bootstrap dump and advanced the cursor;
          // restart from there instead of replaying the whole change log.
          cursor = await _readInt('last_pull_cursor');
          continue;
        }
        if (_isCursorExpired(e)) throw const SyncCursorExpiredException();
        rethrow;
      }

      // Local projections + cursor advance commit in one transaction.
      await _processor.applyPage(
        page.changes,
        cursorKey: 'last_pull_cursor',
        nextCursor: page.nextCursor,
      );
      cursor = page.nextCursor;

      if (!page.hasMore) return cursor;
    }
  }

  /// Recovers from CURSOR_EXPIRED by calling bootstrap endpoint.
  /// Returns the new cursor position after applying bootstrap changes.
  Future<int> recoverFromExpiredCursor() async {
    final bootstrap = await _remoteDataSource.bootstrap();

    final changes = bootstrap.raw.isEmpty
        ? bootstrap.changes
        : bootstrapToChanges(bootstrap.raw);

    // Apply bootstrap changes (full state dump) before advancing the cursor.
    if (changes.isNotEmpty) {
      await _processor.apply(changes);
    }

    // Save new cursor and sync token
    await _syncStateDao.setSyncState('last_pull_cursor', jsonEncode(bootstrap.cursor));
    if (bootstrap.syncToken.isNotEmpty) {
      await _syncStateDao.setSyncState('sync_token', bootstrap.syncToken);
    }

    return bootstrap.cursor;
  }

  Future<int> _readInt(String key) async {
    final raw = await _syncStateDao.getSyncState(key);
    if (raw == null || raw.isEmpty) return 0;
    try {
      final decoded = jsonDecode(raw);
      return decoded is num ? decoded.toInt() : int.tryParse(raw) ?? 0;
    } on FormatException {
      return int.tryParse(raw) ?? 0;
    }
  }

  static bool _isCursorExpired(Object error) {
    return error is SyncCursorExpiredException;
  }
}
