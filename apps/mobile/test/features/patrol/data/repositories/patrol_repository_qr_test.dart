import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:secpat_mobile/core/database/app_database.dart';
import 'package:secpat_mobile/core/database/dao/outbox_dao.dart';
import 'package:secpat_mobile/core/sync/local_sequence_generator.dart';
import 'package:secpat_mobile/features/patrol/data/datasources/patrol_local_datasource.dart';
import 'package:secpat_mobile/features/patrol/data/datasources/patrol_remote_datasource.dart';
import 'package:secpat_mobile/features/patrol/data/repositories/patrol_repository_impl.dart';

class _MockPatrolLocalDataSource extends Mock implements PatrolLocalDataSource {}

class _MockPatrolRemoteDataSource extends Mock
    implements PatrolRemoteDataSource {}

class _MockOutboxDao extends Mock implements OutboxDao {}

void main() {
  late PatrolRepositoryImpl repository;
  late AppDatabase db;
  final algorithm = Ed25519();
  late KeyPair keyPair;
  late String publicKeyBase64;

  setUp(() async {
    db = AppDatabase.forTesting();
    repository = PatrolRepositoryImpl(
      _MockPatrolLocalDataSource(),
      _MockPatrolRemoteDataSource(),
      _MockOutboxDao(),
      LocalSequenceGenerator(db.syncStateDao),
    );
    keyPair = await algorithm.newKeyPair();
    final publicKey = (await keyPair.extractPublicKey()) as SimplePublicKey;
    publicKeyBase64 = base64.encode(publicKey.bytes);
  });

  tearDown(() async {
    await db.close();
  });

  const payload = 'cp-1|CP-01|1733443200000|42';

  Future<String> sign(String message) async {
    final signature = await algorithm.sign(
      utf8.encode(message),
      keyPair: keyPair,
    );
    return base64.encode(signature.bytes);
  }

  group('PatrolRepositoryImpl.validateQrSignature', () {
    test('accepts a valid signature instead of always returning true', () async {
      final signature = await sign(payload);

      final result = await repository.validateQrSignature(
        checkpointId: 'cp-1',
        payload: payload,
        signature: signature,
        publicKey: publicKeyBase64,
      );

      expect(result, isTrue);
    });

    test('rejects an invalid signature', () async {
      final signature = await sign('cp-1|CP-01|1733443200000|99');

      final result = await repository.validateQrSignature(
        checkpointId: 'cp-1',
        payload: payload,
        signature: signature,
        publicKey: publicKeyBase64,
      );

      expect(result, isFalse);
    });
  });
}
