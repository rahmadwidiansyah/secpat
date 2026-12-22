import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/checkpoint.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/patrol_event.dart'
    as domain;
import 'package:secpat_mobile/features/patrol/domain/entities/patrol_session.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/route_checkpoint.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/scan_result.dart';
import 'package:secpat_mobile/features/patrol/domain/usecases/complete_patrol_usecase.dart';
import 'package:secpat_mobile/features/patrol/domain/usecases/get_active_patrol_session_usecase.dart';
import 'package:secpat_mobile/features/patrol/domain/usecases/get_patrol_events_usecase.dart';
import 'package:secpat_mobile/features/patrol/domain/usecases/get_patrol_findings_usecase.dart';
import 'package:secpat_mobile/features/patrol/domain/usecases/get_route_checkpoints_usecase.dart';
import 'package:secpat_mobile/features/patrol/domain/usecases/record_checklist_usecase.dart';
import 'package:secpat_mobile/features/patrol/domain/usecases/record_finding_usecase.dart';
import 'package:secpat_mobile/features/patrol/domain/usecases/record_patrol_event_usecase.dart';
import 'package:secpat_mobile/features/patrol/domain/usecases/scan_checkpoint_usecase.dart';
import 'package:secpat_mobile/features/patrol/domain/usecases/start_patrol_usecase.dart';
import 'package:secpat_mobile/features/patrol/domain/usecases/take_checkpoint_photo_usecase.dart';
import 'package:secpat_mobile/features/patrol/domain/usecases/take_selfie_usecase.dart';
import 'package:secpat_mobile/features/patrol/domain/usecases/watch_active_patrol_session_usecase.dart';
import 'package:secpat_mobile/features/patrol/presentation/bloc/patrol_bloc.dart';
import 'package:secpat_mobile/features/patrol/presentation/bloc/patrol_event.dart';
import 'package:secpat_mobile/features/patrol/presentation/bloc/patrol_state.dart';

class _MockStartPatrolUseCase extends Mock implements StartPatrolUseCase {}

class _MockCompletePatrolUseCase extends Mock implements CompletePatrolUseCase {}

class _MockRecordPatrolEventUseCase extends Mock
    implements RecordPatrolEventUseCase {}

class _MockGetActivePatrolSessionUseCase extends Mock
    implements GetActivePatrolSessionUseCase {}

class _MockWatchActivePatrolSessionUseCase extends Mock
    implements WatchActivePatrolSessionUseCase {}

class _MockGetRouteCheckpointsUseCase extends Mock
    implements GetRouteCheckpointsUseCase {}

class _MockGetPatrolEventsUseCase extends Mock
    implements GetPatrolEventsUseCase {}

class _MockScanCheckpointUseCase extends Mock
    implements ScanCheckpointUseCase {}

class _MockTakePhotoUseCase extends Mock
    implements TakeCheckpointPhotoUseCase {}

class _MockTakeSelfieUseCase extends Mock implements TakeSelfieUseCase {}

class _MockRecordChecklistUseCase extends Mock
    implements RecordChecklistUseCase {}

class _MockRecordFindingUseCase extends Mock implements RecordFindingUseCase {}

class _MockGetPatrolFindingsUseCase extends Mock
    implements GetPatrolFindingsUseCase {}

void main() {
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

  const checkpoint = Checkpoint(
    id: 'cp-1',
    zoneId: 'zone-1',
    code: 'CP-1',
    name: 'Checkpoint 1',
    requiresPhoto: false,
    isActive: true,
  );

  const routeCheckpoint = RouteCheckpoint(
    id: 'rc-1',
    routeId: 'route-1',
    checkpointId: 'cp-1',
    sequenceOrder: 1,
    isRequired: true,
    photoRequired: false,
  );

  const validScan = ScanValid(
    checkpoint: checkpoint,
    routeCheckpoint: routeCheckpoint,
  );

  final patrolEvent = domain.PatrolEvent(
    id: 'pe-1',
    patrolSessionId: session.id,
    checkpointId: checkpoint.id,
    guardUserId: session.guardUserId,
    sequenceNumber: 1,
    scannedAtDevice: DateTime.utc(2026, 12, 7, 12),
    photoRequired: false,
    status: 'checkpoint',
    idempotencyKey: 'idem-1',
  );

  late _MockStartPatrolUseCase startPatrolUseCase;
  late _MockCompletePatrolUseCase completePatrolUseCase;
  late _MockRecordPatrolEventUseCase recordPatrolEventUseCase;
  late _MockGetActivePatrolSessionUseCase getActivePatrolSessionUseCase;
  late _MockWatchActivePatrolSessionUseCase watchActivePatrolSessionUseCase;
  late _MockGetRouteCheckpointsUseCase getRouteCheckpointsUseCase;
  late _MockGetPatrolEventsUseCase getPatrolEventsUseCase;
  late _MockScanCheckpointUseCase scanCheckpointUseCase;
  late _MockTakePhotoUseCase takePhotoUseCase;
  late _MockTakeSelfieUseCase takeSelfieUseCase;
  late _MockRecordChecklistUseCase recordChecklistUseCase;
  late _MockRecordFindingUseCase recordFindingUseCase;
  late _MockGetPatrolFindingsUseCase getPatrolFindingsUseCase;

  setUpAll(() {
    registerFallbackValue(Uint8List(0));
    registerFallbackValue(DateTime.utc(2026));
  });

  setUp(() {
    startPatrolUseCase = _MockStartPatrolUseCase();
    completePatrolUseCase = _MockCompletePatrolUseCase();
    recordPatrolEventUseCase = _MockRecordPatrolEventUseCase();
    getActivePatrolSessionUseCase = _MockGetActivePatrolSessionUseCase();
    watchActivePatrolSessionUseCase = _MockWatchActivePatrolSessionUseCase();
    getRouteCheckpointsUseCase = _MockGetRouteCheckpointsUseCase();
    getPatrolEventsUseCase = _MockGetPatrolEventsUseCase();
    scanCheckpointUseCase = _MockScanCheckpointUseCase();
    takePhotoUseCase = _MockTakePhotoUseCase();
    takeSelfieUseCase = _MockTakeSelfieUseCase();
    recordChecklistUseCase = _MockRecordChecklistUseCase();
    recordFindingUseCase = _MockRecordFindingUseCase();
    getPatrolFindingsUseCase = _MockGetPatrolFindingsUseCase();
  });

  PatrolBloc buildBloc() {
    return PatrolBloc(
      startPatrolUseCase: startPatrolUseCase,
      completePatrolUseCase: completePatrolUseCase,
      recordPatrolEventUseCase: recordPatrolEventUseCase,
      recordChecklistUseCase: recordChecklistUseCase,
      recordFindingUseCase: recordFindingUseCase,
      getPatrolFindingsUseCase: getPatrolFindingsUseCase,
      getActivePatrolSessionUseCase: getActivePatrolSessionUseCase,
      watchActivePatrolSessionUseCase: watchActivePatrolSessionUseCase,
      getRouteCheckpointsUseCase: getRouteCheckpointsUseCase,
      getPatrolEventsUseCase: getPatrolEventsUseCase,
      scanCheckpointUseCase: scanCheckpointUseCase,
      takePhotoUseCase: takePhotoUseCase,
      takeSelfieUseCase: takeSelfieUseCase,
    );
  }

  test('ScanQrRequested emits scanning then the scan result', () async {
    when(() => scanCheckpointUseCase(
          session: session,
          qrPayload: 'qr-payload',
        )).thenAnswer((_) async => validScan);

    final bloc = buildBloc();
    addTearDown(bloc.close);

    final expectation = expectLater(
      bloc.stream,
      emitsInOrder([
        isA<PatrolScanning>(),
        predicate<PatrolScanResultState>(
          (state) => state.result is ScanValid,
        ),
      ]),
    );

    bloc.add(const ScanQrRequested(
      session: session,
      qrPayload: 'qr-payload',
    ));

    await expectation;
  });

  test('CaptureCheckpointMediaRequested stores media and emits PatrolActive',
      () async {
    when(() => takePhotoUseCase(
          bytes: any(named: 'bytes'),
          latitude: any(named: 'latitude'),
          longitude: any(named: 'longitude'),
          accuracy: any(named: 'accuracy'),
          capturedAt: any(named: 'capturedAt'),
        )).thenAnswer(
      (_) async => const CapturedMedia(
        path: '/tmp/secpat/media/photo.jpg',
        sha256: 'abc123',
        sizeBytes: 4096,
      ),
    );

    when(() => recordPatrolEventUseCase(
          patrolSessionId: any(named: 'patrolSessionId'),
          checkpointId: any(named: 'checkpointId'),
          guardUserId: any(named: 'guardUserId'),
          sequenceNumber: any(named: 'sequenceNumber'),
          scannedAt: any(named: 'scannedAt'),
          photoRequired: any(named: 'photoRequired'),
          photoMediaAssetId: any(named: 'photoMediaAssetId'),
          photoPath: any(named: 'photoPath'),
          photoSha256: any(named: 'photoSha256'),
          photoFileSize: any(named: 'photoFileSize'),
          selfiePath: any(named: 'selfiePath'),
          selfieSha256: any(named: 'selfieSha256'),
          selfieFileSize: any(named: 'selfieFileSize'),
          qrSignature: any(named: 'qrSignature'),
          qrPublicKeyUsed: any(named: 'qrPublicKeyUsed'),
          gpsLatitude: any(named: 'gpsLatitude'),
          gpsLongitude: any(named: 'gpsLongitude'),
          gpsAccuracyM: any(named: 'gpsAccuracyM'),
        )).thenAnswer((_) async => patrolEvent);

    final bloc = buildBloc();
    addTearDown(bloc.close);

    final expectation = expectLater(
      bloc.stream,
      emitsInOrder([
        predicate<PatrolActive>(
          (state) => state.completedEvents.length == 1,
        ),
      ]),
    );

    bloc.add(CaptureCheckpointMediaRequested(
      session: session,
      scan: validScan,
      photoBytes: Uint8List.fromList([1, 2, 3]),
      latitude: -6.2,
      longitude: 106.8,
      accuracy: 4.5,
      qrSignature: 'sig',
      qrPublicKeyUsed: '1',
    ));

    await expectation;

    verify(() => recordPatrolEventUseCase(
          patrolSessionId: session.id,
          checkpointId: checkpoint.id,
          guardUserId: session.guardUserId,
          sequenceNumber: 1,
          scannedAt: any(named: 'scannedAt'),
          photoRequired: false,
          photoMediaAssetId: any(named: 'photoMediaAssetId'),
          photoPath: '/tmp/secpat/media/photo.jpg',
          photoSha256: 'abc123',
          photoFileSize: 4096,
          selfiePath: any(named: 'selfiePath'),
          selfieSha256: any(named: 'selfieSha256'),
          selfieFileSize: any(named: 'selfieFileSize'),
          qrSignature: 'sig',
          qrPublicKeyUsed: '1',
          gpsLatitude: -6.2,
          gpsLongitude: 106.8,
          gpsAccuracyM: 4.5,
        )).called(1);
  });
}
