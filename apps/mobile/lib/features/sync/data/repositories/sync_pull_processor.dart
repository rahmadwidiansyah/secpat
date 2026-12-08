import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:secpat_mobile/core/database/app_database.dart';

class SyncPullProcessor {
  final AppDatabase _db;

  SyncPullProcessor(this._db);

  Future<void> apply(List<Map<String, dynamic>> changes) async {
    await _db.transaction(() async {
      for (final change in changes) {
        await applyOne(change);
      }
    });
  }

  Future<void> applyPage(
    List<Map<String, dynamic>> changes, {
    required String cursorKey,
    required int nextCursor,
  }) async {
    await _db.transaction(() async {
      for (final change in changes) {
        await applyOne(change);
      }

      await _db.into(_db.syncState).insertOnConflictUpdate(
            SyncStateCompanion(
              key: Value(cursorKey),
              valueJson: Value(jsonEncode(nextCursor)),
              updatedAt: Value(DateTime.now().toUtc()),
            ),
          );
    });
  }

  Future<void> applyOne(Map<String, dynamic> change) async {
    final type = change['entity_type']?.toString() ?? '';
    final id = change['entity_id']?.toString() ??
        _string(_payload(change)['id']) ??
        '';
    final operation = change['operation']?.toString() ?? 'upsert';
    final payload = _payload(change);

    if (operation == 'delete' || operation == 'deleted') {
      await _delete(type, id);
      return;
    }

    switch (type) {
      case 'building':
        await _applyBuilding(id, payload);
      case 'zone':
        await _applyZone(id, payload);
      case 'checkpoint':
        await _applyCheckpoint(id, payload);
      case 'route':
        await _applyRoute(id, payload);
      case 'patrol_route_checkpoint':
      case 'route_checkpoint':
        await _applyRouteCheckpoint(id, payload);
      case 'shift':
        await _applyShift(id, payload);
      case 'schedule':
        await _applySchedule(id, payload);
      case 'assignment':
        await _applyAssignment(id, payload);
      case 'qr_signing_key':
      case 'qr_key':
        await _applyQrSigningKey(id, payload);
      case 'checkpoint_qr_code':
      case 'qr_code':
        await _applyCheckpointQrCode(id, payload);
      default:
        // Unknown server changes are intentionally ignored; cursor advancement
        // must still be safe, but no local projection exists for this type.
        return;
    }
  }

  Future<void> _applyBuilding(String id, Map<String, dynamic> payload) async {
    final buildingId = _string(payload['id']) ?? id;
    if (buildingId.isEmpty) return;

    await _db.into(_db.buildings).insertOnConflictUpdate(
          BuildingsCompanion.insert(
            id: buildingId,
            code: _string(payload['code']) ?? buildingId,
            name: _string(payload['name']) ?? buildingId,
          ),
        );
  }

  Future<void> _applyZone(String id, Map<String, dynamic> payload) async {
    final zoneId = _string(payload['id']) ?? id;
    if (zoneId.isEmpty) return;

    final existing = await (_db.select(_db.zones)
          ..where((t) => t.id.equals(zoneId)))
        .getSingleOrNull();

    await _db.into(_db.zones).insertOnConflictUpdate(
          ZonesCompanion.insert(
            id: zoneId,
            buildingId: _string(payload['building_id']) ??
                _string(payload['buildingId']) ??
                existing?.buildingId ??
                '',
            code: _string(payload['code']) ?? existing?.code ?? zoneId,
            name: _string(payload['name']) ?? existing?.name ?? zoneId,
          ),
        );
  }

  Future<void> _applyCheckpoint(String id, Map<String, dynamic> payload) async {
    final checkpointId = _string(payload['id']) ?? id;
    if (checkpointId.isEmpty) return;

    final existing = await (_db.select(_db.checkpoints)
          ..where((t) => t.id.equals(checkpointId)))
        .getSingleOrNull();

    await _db.into(_db.checkpoints).insertOnConflictUpdate(
          CheckpointsCompanion.insert(
            id: checkpointId,
            zoneId: _string(payload['zone_id']) ??
                _string(payload['zoneId']) ??
                existing?.zoneId ??
                '',
            code: _string(payload['code']) ?? existing?.code ?? checkpointId,
            name: _string(payload['name']) ?? existing?.name ?? checkpointId,
            requiresPhoto: Value(
              payload.containsKey('requires_photo')
                  ? _bool(payload['requires_photo'])
                  : payload.containsKey('requiresPhoto')
                      ? _bool(payload['requiresPhoto'])
                      : existing?.requiresPhoto ?? false,
            ),
            latitude: Value(_double(payload['latitude']) ?? existing?.latitude),
            longitude:
                Value(_double(payload['longitude']) ?? existing?.longitude),
            gpsRadiusM: Value(
              _double(payload['gps_radius_m']) ??
                  _double(payload['gpsRadiusM']) ??
                  existing?.gpsRadiusM,
            ),
            isActive: Value(
              payload.containsKey('is_active')
                  ? _bool(payload['is_active'])
                  : payload.containsKey('isActive')
                      ? _bool(payload['isActive'])
                      : existing?.isActive ?? true,
            ),
            qrPublicKey: Value(
              _string(payload['qr_public_key']) ??
                  _string(payload['qrPublicKey']) ??
                  existing?.qrPublicKey,
            ),
            qrKeyVersion: Value(
              _int(payload['qr_key_version']) ??
                  _int(payload['qrKeyVersion']) ??
                  existing?.qrKeyVersion,
            ),
            qrValidityDays: Value(
              _int(payload['qr_validity_days']) ??
                  _int(payload['qrValidityDays']) ??
                  existing?.qrValidityDays,
            ),
            qrGraceDays: Value(
              _int(payload['qr_grace_days']) ??
                  _int(payload['qrGraceDays']) ??
                  existing?.qrGraceDays,
            ),
          ),
        );
  }

  Future<void> _applyRoute(String id, Map<String, dynamic> payload) async {
    final routeId = _string(payload['id']) ?? id;
    if (routeId.isEmpty) return;

    final existing = await (_db.select(_db.routes)
          ..where((t) => t.id.equals(routeId)))
        .getSingleOrNull();

    await _db.into(_db.routes).insertOnConflictUpdate(
          RoutesCompanion.insert(
            id: routeId,
            code: _string(payload['code']) ?? existing?.code ?? routeId,
            name: _string(payload['name']) ?? existing?.name ?? routeId,
            sequenceMode: _string(payload['sequence_mode']) ??
                _string(payload['sequenceMode']) ??
                existing?.sequenceMode ??
                'fixed',
            version: Value(
              payload.containsKey('version')
                  ? _int(payload['version']) ?? existing?.version ?? 1
                  : existing?.version ?? 1,
            ),
            selfieMin: Value(
              payload.containsKey('selfie_min')
                  ? _int(payload['selfie_min']) ?? existing?.selfieMin ?? 0
                  : payload.containsKey('selfieMin')
                      ? _int(payload['selfieMin']) ?? existing?.selfieMin ?? 0
                      : existing?.selfieMin ?? 0,
            ),
            selfieMax: Value(
              payload.containsKey('selfie_max')
                  ? _int(payload['selfie_max']) ?? existing?.selfieMax ?? 0
                  : payload.containsKey('selfieMax')
                      ? _int(payload['selfieMax']) ?? existing?.selfieMax ?? 0
                      : existing?.selfieMax ?? 0,
            ),
            createdByUserId: _string(payload['created_by_user_id']) ??
                _string(payload['createdByUserId']) ??
                existing?.createdByUserId ??
                'system',
          ),
        );
  }

  Future<void> _applyRouteCheckpoint(
    String id,
    Map<String, dynamic> payload,
  ) async {
    final rowId = _string(payload['id']) ?? id;
    if (rowId.isEmpty) return;

    final existing = await (_db.select(_db.routeCheckpoints)
          ..where((t) => t.id.equals(rowId)))
        .getSingleOrNull();

    await _db.into(_db.routeCheckpoints).insertOnConflictUpdate(
          RouteCheckpointsCompanion.insert(
            id: rowId,
            routeId: _string(payload['route_id']) ??
                _string(payload['routeId']) ??
                existing?.routeId ??
                '',
            checkpointId: _string(payload['checkpoint_id']) ??
                _string(payload['checkpointId']) ??
                existing?.checkpointId ??
                '',
            sequenceOrder: _int(payload['sequence_order']) ??
                _int(payload['sequenceOrder']) ??
                _int(payload['planned_order']) ??
                _int(payload['plannedOrder']) ??
                existing?.sequenceOrder ??
                0,
            isRequired: Value(
              payload.containsKey('is_required')
                  ? _bool(payload['is_required'])
                  : payload.containsKey('isRequired')
                      ? _bool(payload['isRequired'])
                      : existing?.isRequired ?? true,
            ),
            photoRequired: Value(
              payload.containsKey('photo_required')
                  ? _bool(payload['photo_required'])
                  : payload.containsKey('photoRequired')
                      ? _bool(payload['photoRequired'])
                      : existing?.photoRequired ?? false,
            ),
          ),
        );
  }

  Future<void> _applyShift(String id, Map<String, dynamic> payload) async {
    final shiftId = _string(payload['id']) ?? id;
    if (shiftId.isEmpty) return;

    final existing = await (_db.select(_db.shifts)
          ..where((t) => t.id.equals(shiftId)))
        .getSingleOrNull();

    await _db.into(_db.shifts).insertOnConflictUpdate(
          ShiftsCompanion.insert(
            id: shiftId,
            code: _string(payload['code']) ?? existing?.code ?? shiftId,
            name: _string(payload['name']) ?? existing?.name ?? shiftId,
            startsAt: _string(payload['starts_at']) ??
                _string(payload['startsAt']) ??
                existing?.startsAt ??
                '',
            endsAt: _string(payload['ends_at']) ??
                _string(payload['endsAt']) ??
                existing?.endsAt ??
                '',
          ),
        );
  }

  Future<void> _applySchedule(String id, Map<String, dynamic> payload) async {
    final scheduleId = _string(payload['id']) ?? id;
    if (scheduleId.isEmpty) return;

    final existing = await (_db.select(_db.schedules)
          ..where((t) => t.id.equals(scheduleId)))
        .getSingleOrNull();

    await _db.into(_db.schedules).insertOnConflictUpdate(
          SchedulesCompanion.insert(
            id: scheduleId,
            shiftId: _string(payload['shift_id']) ??
                _string(payload['shiftId']) ??
                existing?.shiftId ??
                '',
            dutyDate: _dateTime(payload['duty_date'] ?? payload['dutyDate']) ??
                existing?.dutyDate ??
                DateTime.now().toUtc(),
            startsAt: _dateTime(payload['starts_at'] ?? payload['startsAt']) ??
                existing?.startsAt ??
                DateTime.now().toUtc(),
            endsAt: _dateTime(payload['ends_at'] ?? payload['endsAt']) ??
                existing?.endsAt ??
                DateTime.now().toUtc(),
            earlyStartMinutes: Value(
              _int(payload['early_start_minutes']) ??
                  _int(payload['earlyStartMinutes']) ??
                  existing?.earlyStartMinutes ??
                  30,
            ),
            lateGraceMinutes: Value(
              _int(payload['late_grace_minutes']) ??
                  _int(payload['lateGraceMinutes']) ??
                  existing?.lateGraceMinutes ??
                  30,
            ),
            status: _string(payload['status']) ?? existing?.status ?? 'draft',
            createdByUserId: _string(payload['created_by_user_id']) ??
                _string(payload['createdByUserId']) ??
                existing?.createdByUserId ??
                'system',
            version: Value(_int(payload['version']) ?? existing?.version ?? 1),
          ),
        );
  }

  Future<void> _applyAssignment(String id, Map<String, dynamic> payload) async {
    final assignmentId = _string(payload['id']) ?? id;
    if (assignmentId.isEmpty) return;

    final existing = await (_db.select(_db.assignments)
          ..where((t) => t.id.equals(assignmentId)))
        .getSingleOrNull();

    await _db.into(_db.assignments).insertOnConflictUpdate(
          AssignmentsCompanion.insert(
            id: assignmentId,
            scheduleId: _string(payload['schedule_id']) ??
                _string(payload['scheduleId']) ??
                existing?.scheduleId ??
                '',
            guardUserId: _string(payload['guard_user_id']) ??
                _string(payload['guardUserId']) ??
                _string(payload['user_id']) ??
                existing?.guardUserId ??
                '',
            routeId: _string(payload['route_id']) ??
                _string(payload['routeId']) ??
                existing?.routeId ??
                '',
            windowStartAt: _dateTime(
                  payload['window_start_at'] ?? payload['windowStartAt'],
                ) ??
                existing?.windowStartAt ??
                DateTime.now().toUtc(),
            windowEndAt: _dateTime(
                  payload['window_end_at'] ?? payload['windowEndAt'],
                ) ??
                existing?.windowEndAt ??
                DateTime.now().toUtc(),
            expectedPatrolCount: Value(
              _int(payload['expected_patrol_count']) ??
                  _int(payload['expectedPatrolCount']) ??
                  _int(payload['repeat_count']) ??
                  existing?.expectedPatrolCount ??
                  1,
            ),
            status: _string(payload['status']) ?? existing?.status ?? 'active',
          ),
        );
  }

  Future<void> _delete(String type, String id) async {
    if (id.isEmpty) return;

    switch (type) {
      case 'building':
        await (_db.delete(_db.buildings)..where((t) => t.id.equals(id))).go();
      case 'zone':
        await (_db.delete(_db.zones)..where((t) => t.id.equals(id))).go();
      case 'checkpoint':
        await (_db.delete(_db.checkpoints)..where((t) => t.id.equals(id)))
            .go();
      case 'route':
        await (_db.delete(_db.routes)..where((t) => t.id.equals(id))).go();
      case 'patrol_route_checkpoint':
      case 'route_checkpoint':
        await (_db.delete(_db.routeCheckpoints)..where((t) => t.id.equals(id)))
            .go();
      case 'shift':
        await (_db.delete(_db.shifts)..where((t) => t.id.equals(id))).go();
      case 'schedule':
        await (_db.delete(_db.schedules)..where((t) => t.id.equals(id))).go();
      case 'assignment':
        await (_db.delete(_db.assignments)..where((t) => t.id.equals(id)))
            .go();
      case 'qr_signing_key':
      case 'qr_key':
        await (_db.delete(_db.qrSigningKeys)..where((t) => t.id.equals(id))).go();
      case 'checkpoint_qr_code':
      case 'qr_code':
        await (_db.delete(_db.checkpointQrCodes)..where((t) => t.id.equals(id)))
            .go();
    }
  }

  Future<void> _applyQrSigningKey(String id, Map<String, dynamic> payload) async {
    final keyId = _string(payload['id']) ?? id;
    if (keyId.isEmpty) return;

    final publicKeyPem = _string(payload['public_key_pem']) ??
        _string(payload['publicKeyPem']) ??
        _string(payload['public_key']) ??
        '';
    if (publicKeyPem.isEmpty) return;

    // Convert PEM to raw 32-byte hex for Ed25519
    final publicKeyRaw = _pemToRawEd25519(publicKeyPem);

    final notAfterStr = _string(payload['not_after']) ??
        _string(payload['notAfter']) ??
        _string(payload['expires_at']) ??
        _string(payload['expiresAt']);
    final notAfter = _dateTime(notAfterStr) ?? DateTime.now().toUtc().add(const Duration(days: 365));

    await _db.into(_db.qrSigningKeys).insertOnConflictUpdate(
          QrSigningKeysCompanion.insert(
            id: keyId,
            publicKeyPem: publicKeyPem,
            publicKeyRaw: Value(publicKeyRaw),
            algorithm: Value(_string(payload['algorithm']) ?? 'Ed25519'),
            notAfter: notAfter,
            createdAt: DateTime.now().toUtc(),
            isActive: const Value(true),
          ),
        );
  }

  Future<void> _applyCheckpointQrCode(String id, Map<String, dynamic> payload) async {
    final qrCodeId = _string(payload['id']) ?? id;
    if (qrCodeId.isEmpty) return;

    final checkpointId = _string(payload['checkpoint_id']) ??
        _string(payload['checkpointId']);
    final keyId = _string(payload['key_id']) ??
        _string(payload['keyId']);
    final payloadJson = _string(payload['payload']);
    final signature = _string(payload['signature']);
    final version = _int(payload['version']) ?? 1;

    if (checkpointId == null || keyId == null || payloadJson == null || signature == null) {
      return;
    }

    // Parse not_after from payload JSON
    DateTime? notAfter;
    try {
      final payloadMap = jsonDecode(payloadJson);
      final notAfterStr = payloadMap['not_after']?.toString() ??
          payloadMap['notAfter']?.toString();
      if (notAfterStr != null) {
        notAfter = _dateTime(notAfterStr);
      }
    } catch (_) {
      notAfter = DateTime.now().toUtc().add(const Duration(days: 365));
    }
    notAfter ??= DateTime.now().toUtc().add(const Duration(days: 365));

    await _db.into(_db.checkpointQrCodes).insertOnConflictUpdate(
          CheckpointQrCodesCompanion.insert(
            id: qrCodeId,
            checkpointId: checkpointId,
            keyId: keyId,
            payload: payloadJson,
            signature: signature,
            version: version,
            notAfter: notAfter,
            createdAt: DateTime.now().toUtc(),
          ),
        );
  }

  /// Converts PEM format Ed25519 public key to raw 32-byte hex string.
  /// Supports PKCS#8 SubjectPublicKeyInfo format.
  static String? _pemToRawEd25519(String pem) {
    try {
      // Remove PEM headers/footers and whitespace
      final base64 = pem
          .replaceAll('-----BEGIN PUBLIC KEY-----', '')
          .replaceAll('-----END PUBLIC KEY-----', '')
          .replaceAll('\n', '')
          .replaceAll('\r', '')
          .replaceAll(' ', '')
          .trim();

      if (base64.isEmpty) return null;

      // Decode base64
      final bytes = base64Decode(base64);

      // PKCS#8 SubjectPublicKeyInfo for Ed25519:
      // SEQUENCE {
      //   algorithm SEQUENCE { OID id-Ed25519 },
      //   subjectPublicKey BIT STRING (32 bytes)
      // }
      // OID for Ed25519: 1.3.101.112 (0x30 0x2a 0x30 0x05 0x06 0x03 0x2b 0x65 0x70 0x03 0x21 0x00)
      // Total prefix is typically 12 bytes before the 32-byte key

      // Find the BIT STRING tag (0x03) followed by length (0x21 or 0x22) and 0x00
      for (var i = 0; i < bytes.length - 33; i++) {
        if (bytes[i] == 0x03 && (bytes[i + 1] == 0x21 || bytes[i + 1] == 0x22)) {
          final offset = i + 2;
          if (bytes[offset] == 0x00 && bytes.length - offset - 1 >= 32) {
            final rawKey = bytes.sublist(offset + 1, offset + 33);
            return rawKey.map((b) => b.toRadixString(16).padLeft(2, '0')).join('');
          }
        }
      }

      // Fallback: if it's exactly 32 bytes, assume it's already raw
      if (bytes.length == 32) {
        return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join('');
      }

      return null;
    } catch (_) {
      return null;
    }
  }

  static Map<String, dynamic> _payload(Map<String, dynamic> change) {
    final payload = change['payload'];
    if (payload is Map) return Map<String, dynamic>.from(payload);
    return const {};
  }

  static String? _string(dynamic value) {
    if (value == null) return null;
    final text = value.toString();
    return text.isEmpty ? null : text;
  }

  static int? _int(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString());
  }

  static double? _double(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }

  static bool _bool(dynamic value) {
    if (value is bool) return value;
    return value?.toString() == 'true' || value == 1;
  }

  static DateTime? _dateTime(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value.toUtc();
    if (value is! String || value.isEmpty) return null;
    return DateTime.tryParse(value)?.toUtc();
  }
}
