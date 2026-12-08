import 'package:secpat_mobile/core/database/dao/sync_state_dao.dart';

/// Generates monotonic local_sequence numbers for outbox events.
/// Uses sync_state table for persistence across app restarts.
class LocalSequenceGenerator {
  final SyncStateDao _syncStateDao;

  LocalSequenceGenerator(this._syncStateDao);

  /// Reserve the next local sequence number.
  Future<int> next() async {
    final raw = await _syncStateDao.getSyncState('local_sequence');
    int current = 0;
    if (raw != null && raw.isNotEmpty) {
      try {
        current = int.parse(raw);
      } catch (_) {
        current = 0;
      }
    }
    current += 1;
    await _syncStateDao.setSyncState('local_sequence', current.toString());
    return current;
  }

  /// Get current sequence without incrementing.
  Future<int> current() async {
    final raw = await _syncStateDao.getSyncState('local_sequence');
    if (raw != null && raw.isNotEmpty) {
      try {
        return int.parse(raw);
      } catch (_) {
        return 0;
      }
    }
    return 0;
  }
}