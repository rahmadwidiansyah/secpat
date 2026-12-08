import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import 'package:secpat_mobile/core/database/app_database.dart' as db;
import 'package:secpat_mobile/core/database/dao/outbox_dao.dart';
import 'package:secpat_mobile/core/sync/local_sequence_generator.dart';
import 'package:secpat_mobile/features/face_verification/domain/entities/face_verification_params.dart';
import 'package:secpat_mobile/features/face_verification/domain/repositories/face_verification_repository.dart';

/// Implementasi offline-first: menulis hasil verifikasi ke outbox lokal.
/// Pengiriman ke server dilakukan dispatcher sinkron (bukan di sini).
class FaceVerificationRepositoryImpl implements FaceVerificationRepository {
  final OutboxDao _outboxDao;
  final LocalSequenceGenerator _sequenceGenerator;
  final Uuid _uuid;

  FaceVerificationRepositoryImpl(
    this._outboxDao,
    this._sequenceGenerator, {
    Uuid uuid = const Uuid(),
  }) : _uuid = uuid;

  @override
  Future<String> record(FaceVerificationParams params) async {
    final now = DateTime.now().toUtc();
    final localSequence = await _sequenceGenerator.next();
    final idempotencyKey = _uuid.v7();

    final fullPayload = {
      ...params.toPayload(),
      'local_sequence': localSequence,
      'recorded_at_device': now.toIso8601String(),
      'device_timezone': now.timeZoneName,
      'schema_version': 1,
      'idempotency_key': idempotencyKey,
    };

    final payloadJson = jsonEncode(fullPayload);
    final payloadHash = sha256.convert(utf8.encode(payloadJson)).toString();

    final outboxId = _uuid.v7();
    await _outboxDao.insertOutbox(db.OutboxCompanion.insert(
      id: outboxId,
      eventType: 'face.verification_recorded',
      payloadJson: payloadJson,
      idempotencyKey: idempotencyKey,
      status: const Value('pending'),
      attempts: const Value(0),
      createdAt: now,
      localSequence: Value(localSequence),
      payloadHash: Value(payloadHash),
      recordedAtDevice: Value(now),
      deviceTimezone: Value(now.timeZoneName),
      schemaVersion: const Value(1),
    ));
    return outboxId;
  }
}
