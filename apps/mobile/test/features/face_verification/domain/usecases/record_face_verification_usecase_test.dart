import 'dart:convert';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/core/database/app_database.dart';
import 'package:secpat_mobile/core/sync/local_sequence_generator.dart';
import 'package:secpat_mobile/features/face_verification/domain/entities/face_verification_params.dart';
import 'package:secpat_mobile/features/face_verification/data/repositories/face_verification_repository_impl.dart';
import 'package:secpat_mobile/features/face_verification/domain/repositories/face_verification_repository.dart';
import 'package:secpat_mobile/features/face_verification/domain/usecases/record_face_verification_usecase.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  late AppDatabase db;
  late FaceVerificationRepository repository;
  late RecordFaceVerificationUseCase useCase;

  setUp(() async {
    db = AppDatabase.forTesting();
    repository = FaceVerificationRepositoryImpl(
      db.outboxDao,
      LocalSequenceGenerator(db.syncStateDao),
    );
    useCase = RecordFaceVerificationUseCase(repository);
  });

  tearDown(() async {
    await db.close();
  });

  test('record: enqueue outbox pending, offline-first, tak kirim server',
      () async {
    final performedAt = DateTime.utc(2026, 12, 8, 10, 30);
    final params = FaceVerificationParams(
      purpose: 'manual',
      result: 'unavailable',
      performedAtDevice: performedAt,
    );

    final outboxId = await useCase(params);

    expect(outboxId, isNotEmpty);
    final entry = await db.outboxDao.getOutboxEntry(outboxId);
    expect(entry, isNotNull);
    expect(entry?.eventType, 'face.verification_recorded');
    expect(entry?.status, 'pending');

    final payload = jsonDecode(entry!.payloadJson) as Map<String, dynamic>;
    expect(payload['purpose'], 'manual');
    expect(payload['result'], 'unavailable');
    expect(payload['performed_at_device'], performedAt.toIso8601String());
    expect(payload.containsKey('similarity_score'), isFalse);
    expect(payload['local_sequence'], isA<int>());
    expect(payload['recorded_at_device'], isNotNull);
    expect(payload['device_timezone'], isNotNull);
    expect(payload['schema_version'], 1);
    expect(payload['idempotency_key'], isNotEmpty);
    expect(entry.localSequence, greaterThanOrEqualTo(1));
    // offline-first: record saja tak mengirim ke server (tetap pending).
    expect(entry.status, 'pending');
  });

  test('record: similarityScore hadir -> masuk payload (siap slice model)',
      () async {
    final params = FaceVerificationParams(
      purpose: 'random_selfie',
      result: 'passed',
      livenessResult: 'passed',
      similarityScore: 0.92,
      performedAtDevice: DateTime.utc(2026, 12, 8, 11),
    );

    final outboxId = await useCase(params);
    final entry = await db.outboxDao.getOutboxEntry(outboxId);
    final payload = jsonDecode(entry!.payloadJson) as Map<String, dynamic>;

    expect(payload['similarity_score'], 0.92);
    expect(payload['liveness_result'], 'passed');
    expect(entry.status, 'pending');
  });

  test('onRecorded dipanggil setelah hasil wajah tersimpan', () async {
    var calls = 0;
    final withCallback = RecordFaceVerificationUseCase(
      repository,
      onRecorded: () => calls++,
    );

    await withCallback(FaceVerificationParams(
      purpose: 'manual',
      result: 'unavailable',
      performedAtDevice: DateTime.utc(2026, 12, 8, 12),
    ));

    expect(calls, 1);
  });
}
