import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:secpat_mobile/core/crypto/qr_signature_verifier.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/checkpoint.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/patrol_event.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/patrol_session.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/route.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/route_checkpoint.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/scan_result.dart';
import 'package:secpat_mobile/features/patrol/domain/repositories/patrol_repository.dart';
import 'package:secpat_mobile/features/patrol/domain/usecases/scan_checkpoint_usecase.dart';

class _MockPatrolRepository extends Mock implements PatrolRepository {}

void main() {
  final algorithm = Ed25519();
  late _MockPatrolRepository repository;
  late KeyPair keyPair;
  late String publicKeyBase64;
  final now = DateTime.utc(2026, 12, 7, 12);

  const session = PatrolSession(
    id: 'ps-1',
    dutySessionId: 'ds-1',
    guardUserId: 'user-1',
    assignmentId: 'assignment-1',
    routeId: 'route-1',
    routeVersionSnapshot: 1,
    runNumber: 1,
    sequenceModeSnapshot: 'fixed',
    status: 'active',
  );

  PatrolSession sessionWithMode(String mode) => session.copyWith(
        sequenceModeSnapshot: mode,
      );

  Route routeWith({int selfieMin = 0, List<String> selfieChallenges = const []}) => Route(
        id: 'route-1',
        code: 'R-1',
        name: 'Rute 1',
        sequenceMode: session.sequenceModeSnapshot,
        selfieMin: selfieMin,
        selfieMax: 2,
        version: 1,
        createdByUserId: 'admin',
        selfieChallengeCheckpointIds: selfieChallenges,
      );

  Checkpoint checkpointWith({
    int? validityDays = 1,
    int? graceDays = 0,
    bool includeQrPublicKey = true,
  }) =>
      Checkpoint(
        id: 'cp-1',
        zoneId: 'zone-1',
        code: 'CP-1',
        name: 'Checkpoint 1',
        requiresPhoto: false,
        isActive: true,
        qrPublicKey: includeQrPublicKey ? publicKeyBase64 : null,
        qrKeyVersion: 1,
        qrValidityDays: validityDays,
        qrGraceDays: graceDays,
      );

  final routeCheckpoints = [
    const RouteCheckpoint(
      id: 'rc-1',
      routeId: 'route-1',
      checkpointId: 'cp-1',
      sequenceOrder: 1,
      isRequired: true,
      photoRequired: false,
    ),
    const RouteCheckpoint(
      id: 'rc-2',
      routeId: 'route-1',
      checkpointId: 'cp-2',
      sequenceOrder: 2,
      isRequired: true,
      photoRequired: false,
    ),
  ];

  Future<String> buildQr({
    String checkpointId = 'cp-1',
    DateTime? issuedAt,
    String publicKeyId = '1',
    bool tamperAfterSigning = false,
  }) async {
    final signingMap = <String, dynamic>{
      'checkpoint_id': checkpointId,
      'version': 1,
      'issued_at': (issuedAt ?? now.subtract(const Duration(hours: 1)))
          .toUtc()
          .toIso8601String(),
      'public_key_id': publicKeyId,
    };
    final canonical = QrSignatureVerifier.canonicalize(signingMap);
    final signature = await algorithm.sign(
      utf8.encode(canonical),
      keyPair: keyPair,
    );

    return jsonEncode({
      ...signingMap,
      'signature': base64.encode(signature.bytes),
      if (tamperAfterSigning) 'version': 2,
    });
  }

  Future<String> buildV2Qr({
    String checkpointId = 'cp-1',
    DateTime? notAfter,
    String keyId = 'test-key',
    bool tamperAfterSigning = false,
  }) async {
    final fields = <String, dynamic>{
      'v': 2,
      'site_id': 'BLD-A',
      'checkpoint_id': checkpointId,
      'checkpoint_code': 'CP-1',
      'key_id': keyId,
      if (notAfter != null) 'not_after': notAfter.toUtc().toIso8601String(),
    };
    final canonical = QrSignatureVerifier.canonicalize(fields);
    final signature = await algorithm.sign(utf8.encode(canonical), keyPair: keyPair);
    final payload = <String, dynamic>{
      ...fields,
      'signature': base64.encode(signature.bytes),
    };
    if (tamperAfterSigning) payload['checkpoint_code'] = 'CP-X';
    return jsonEncode(payload);
  }

  PatrolEvent eventFor(String checkpointId) => PatrolEvent(
        id: 'pe-$checkpointId',
        patrolSessionId: session.id,
        checkpointId: checkpointId,
        guardUserId: session.guardUserId,
        sequenceNumber: 1,
        scannedAtDevice: now,
        photoRequired: false,
        status: 'checkpoint',
        idempotencyKey: 'idem-$checkpointId',
      );

  ScanCheckpointUseCase useCase({
    int selfieMin = 0,
    List<String> selfieChallenges = const [],
    List<PatrolEvent> events = const [],
    bool includeQrPublicKey = true,
    Future<String?> Function(String keyId)? publicKeyLookup,
  }) {
    when(() => repository.getRouteCheckpoints('route-1'))
        .thenAnswer((_) async => routeCheckpoints);
    when(() => repository.getCheckpoint(any()))
        .thenAnswer((_) async => checkpointWith(includeQrPublicKey: includeQrPublicKey));
    when(() => repository.getPatrolEvents(session.id))
        .thenAnswer((_) async => events);
    when(() => repository.getChecklistItems(any()))
        .thenAnswer((_) async => const []);
    when(() => repository.getRoute('route-1'))
        .thenAnswer((_) async => routeWith(selfieMin: selfieMin, selfieChallenges: selfieChallenges));

    return ScanCheckpointUseCase(
      repository,
      now: () => now,
      publicKeyLookup: publicKeyLookup,
    );
  }

  setUp(() async {
    repository = _MockPatrolRepository();
    keyPair = await algorithm.newKeyPair();
    final publicKey = (await keyPair.extractPublicKey()) as SimplePublicKey;
    publicKeyBase64 = base64.encode(publicKey.bytes);
  });

  group('ScanCheckpointUseCase', () {
    test('validates Ed25519 signature using cached public key', () async {
      final qr = await buildQr();
      final scanner = useCase();

      final result = await scanner(
        session: session,
        qrPayload: qr,
      );

      expect(result, isA<ScanValid>());
      expect((result as ScanValid).checkpoint.id, 'cp-1');
    });

    test('validates the server v2 payload with the synced signing key', () async {
      final qr = await buildV2Qr(notAfter: now.add(const Duration(days: 1)));
      final scanner = useCase(
        includeQrPublicKey: false,
        publicKeyLookup: (keyId) async =>
            keyId == 'test-key' ? publicKeyBase64 : null,
      );

      final result = await scanner(session: session, qrPayload: qr);

      expect(result, isA<ScanValid>());
      expect((result as ScanValid).checkpoint.id, 'cp-1');
    });

    test('rejects a v2 payload whose key is not cached', () async {
      final qr = await buildV2Qr();
      final scanner = useCase(
        includeQrPublicKey: false,
        publicKeyLookup: (_) async => null,
      );

      final result = await scanner(session: session, qrPayload: qr);

      expect(result, isA<ScanInvalid>());
      expect((result as ScanInvalid).reason, contains('Kunci publik'));
    });

    test('rejects an expired v2 payload', () async {
      final qr = await buildV2Qr(notAfter: now.subtract(const Duration(hours: 1)));
      final scanner = useCase(
        includeQrPublicKey: false,
        publicKeyLookup: (_) async => publicKeyBase64,
      );

      final result = await scanner(session: session, qrPayload: qr);

      expect(result, isA<ScanInvalid>());
      expect((result as ScanInvalid).reason, contains('kedaluwarsa'));
    });

    test('rejects a tampered v2 payload', () async {
      final qr = await buildV2Qr(tamperAfterSigning: true);
      final scanner = useCase(
        includeQrPublicKey: false,
        publicKeyLookup: (_) async => publicKeyBase64,
      );

      final result = await scanner(session: session, qrPayload: qr);

      expect(result, isA<ScanInvalid>());
      expect((result as ScanInvalid).reason, contains('signature'));
    });

    test('rejects a tampered QR payload', () async {
      final qr = await buildQr(tamperAfterSigning: true);
      final scanner = useCase();

      final result = await scanner(session: session, qrPayload: qr);

      expect(result, isA<ScanInvalid>());
      expect((result as ScanInvalid).reason, contains('signature'));
    });

    test('rejects QR with expired validity (issued_at + validity_days)',
        () async {
      final qr = await buildQr(
        issuedAt: now.subtract(const Duration(days: 3)),
      );
      final scanner = useCase();

      final result = await scanner(session: session, qrPayload: qr);

      expect(result, isA<ScanInvalid>());
      expect((result as ScanInvalid).reason, contains('kedaluwarsa'));
    });

    test('fixed route: rejects out-of-sequence scan', () async {
      final qr = await buildQr(checkpointId: 'cp-2');
      when(() => repository.getCheckpoint('cp-2'))
          .thenAnswer((_) async => checkpointWith());
      final scanner = useCase();

      final result = await scanner(session: session, qrPayload: qr);

      expect(result, isA<ScanOutOfSequence>());
      expect((result as ScanOutOfSequence).expected, 1);
      expect(result.actual, 2);
    });

    test('flexible route: accepts any required checkpoint order', () async {
      final qr = await buildQr(checkpointId: 'cp-2');
      when(() => repository.getCheckpoint('cp-2'))
          .thenAnswer((_) async => checkpointWith());
      final scanner = useCase();

      final result = await scanner(
        session: sessionWithMode('flexible'),
        qrPayload: qr,
      );

      expect(result, isA<ScanValid>());
    });

    test('rejects a checkpoint that was already scanned', () async {
      final qr = await buildQr();
      final scanner = useCase(events: [eventFor('cp-1')]);

      final result = await scanner(session: session, qrPayload: qr);

      expect(result, isA<ScanDuplicate>());
      expect((result as ScanDuplicate).checkpointId, 'cp-1');
    });

    test('requires a selfie only for checkpoints in the server challenge plan', () async {
      final qr = await buildQr();
      final scanner = useCase(selfieChallenges: ['cp-1']);

      final result = await scanner(session: session, qrPayload: qr);

      expect(result, isA<ScanValid>());
      expect((result as ScanValid).selfieRequired, isTrue);
    });

    test('does not require a selfie for a checkpoint outside the challenge plan', () async {
      final qr = await buildQr();
      final scanner = useCase(selfieChallenges: ['cp-2']);

      final result = await scanner(session: session, qrPayload: qr);

      expect(result, isA<ScanValid>());
      expect((result as ScanValid).selfieRequired, isFalse);
    });
  });
}
