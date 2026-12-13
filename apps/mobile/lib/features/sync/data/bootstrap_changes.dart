/// Converts the bootstrap entity dump into change-feed entries so the same
/// [SyncPullProcessor] can apply both. Shared by master sync and cursor-expiry
/// recovery.
List<Map<String, dynamic>> bootstrapToChanges(Map<String, dynamic> bootstrap) {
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

  // Order matters: the local database enforces foreign keys, so a checkpoint
  // with a room_id needs its building, zone, floor, and room to exist first.
  final checkpoints = <Map<String, dynamic>>[];
  for (final raw in _list(bootstrap['checkpoints'])) {
    final checkpoint = _map(raw);
    checkpoints.add(checkpoint);
    final zone = checkpoint['zone'];
    if (zone is Map) {
      final zoneMap = _map(zone);
      final building = zoneMap['building'];
      if (building is Map) {
        add('building', _map(building));
      }
      add('zone', zoneMap);
    }
  }

  for (final raw in _list(bootstrap['floors'])) {
    add('floor', _map(raw));
  }

  for (final raw in _list(bootstrap['rooms'])) {
    add('room', _map(raw));
  }

  for (final checkpoint in checkpoints) {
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

List<dynamic> _list(dynamic value) {
  if (value is List) return value;
  return const [];
}

Map<String, dynamic> _map(dynamic value) {
  if (value is Map) return Map<String, dynamic>.from(value);
  return const {};
}
