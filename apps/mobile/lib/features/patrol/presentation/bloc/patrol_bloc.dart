import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/patrol_session.dart';
import 'package:secpat_mobile/features/patrol/domain/entities/patrol_event.dart' as domain;
import 'package:secpat_mobile/features/patrol/domain/entities/route_checkpoint.dart';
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
import 'patrol_event.dart';
import 'patrol_state.dart';

class PatrolBloc extends Bloc<PatrolEvent, PatrolState> {
  final StartPatrolUseCase _startPatrolUseCase;
  final CompletePatrolUseCase _completePatrolUseCase;
  final RecordPatrolEventUseCase _recordPatrolEventUseCase;
  final RecordChecklistUseCase _recordChecklistUseCase;
  final RecordFindingUseCase _recordFindingUseCase;
  final GetActivePatrolSessionUseCase _getActivePatrolSessionUseCase;
  final WatchActivePatrolSessionUseCase _watchActivePatrolSessionUseCase;
  final GetRouteCheckpointsUseCase _getRouteCheckpointsUseCase;
  final GetPatrolEventsUseCase _getPatrolEventsUseCase;
  final GetPatrolFindingsUseCase _getPatrolFindingsUseCase;
  final ScanCheckpointUseCase _scanCheckpointUseCase;
  final TakeCheckpointPhotoUseCase _takePhotoUseCase;
  final TakeSelfieUseCase _takeSelfieUseCase;

  StreamSubscription<PatrolSession?>? _activePatrolSubscription;
  List<RouteCheckpoint> _cachedRouteCheckpoints = [];
  List<domain.PatrolEvent> _cachedEvents = [];

  PatrolBloc({
    required StartPatrolUseCase startPatrolUseCase,
    required CompletePatrolUseCase completePatrolUseCase,
    required RecordPatrolEventUseCase recordPatrolEventUseCase,
    required RecordChecklistUseCase recordChecklistUseCase,
    required RecordFindingUseCase recordFindingUseCase,
    required GetActivePatrolSessionUseCase getActivePatrolSessionUseCase,
    required WatchActivePatrolSessionUseCase watchActivePatrolSessionUseCase,
    required GetRouteCheckpointsUseCase getRouteCheckpointsUseCase,
    required GetPatrolEventsUseCase getPatrolEventsUseCase,
    required GetPatrolFindingsUseCase getPatrolFindingsUseCase,
    required ScanCheckpointUseCase scanCheckpointUseCase,
    required TakeCheckpointPhotoUseCase takePhotoUseCase,
    required TakeSelfieUseCase takeSelfieUseCase,
  })  : _startPatrolUseCase = startPatrolUseCase,
        _completePatrolUseCase = completePatrolUseCase,
        _recordPatrolEventUseCase = recordPatrolEventUseCase,
        _recordChecklistUseCase = recordChecklistUseCase,
        _recordFindingUseCase = recordFindingUseCase,
        _getActivePatrolSessionUseCase = getActivePatrolSessionUseCase,
        _watchActivePatrolSessionUseCase = watchActivePatrolSessionUseCase,
        _getRouteCheckpointsUseCase = getRouteCheckpointsUseCase,
        _getPatrolEventsUseCase = getPatrolEventsUseCase,
        _getPatrolFindingsUseCase = getPatrolFindingsUseCase,
        _scanCheckpointUseCase = scanCheckpointUseCase,
        _takePhotoUseCase = takePhotoUseCase,
        _takeSelfieUseCase = takeSelfieUseCase,
        super(const PatrolInitial()) {
    on<StartPatrolRequested>(_onStartPatrolRequested);
    on<CompletePatrolRequested>(_onCompletePatrolRequested);
    on<RecordPatrolEventRequested>(_onRecordPatrolEventRequested);
    on<RecordChecklistRequested>(_onRecordChecklistRequested);
    on<RecordFindingRequested>(_onRecordFindingRequested);
    on<ScanQrRequested>(_onScanQrRequested);
    on<CaptureCheckpointMediaRequested>(_onCaptureCheckpointMediaRequested);
    on<ActivePatrolSessionLoaded>(_onActivePatrolSessionLoaded);
    on<ActivePatrolSessionSubscriptionRequested>(_onActivePatrolSessionSubscriptionRequested);
    on<RouteCheckpointsLoaded>(_onRouteCheckpointsLoaded);
  }

  Future<void> _onStartPatrolRequested(
    StartPatrolRequested event,
    Emitter<PatrolState> emit,
  ) async {
    emit(const PatrolStartProgress());
    try {
      final patrolSession = await _startPatrolUseCase(
        dutySessionId: event.dutySessionId,
        guardUserId: event.guardUserId,
        assignmentId: event.assignmentId,
        routeId: event.routeId,
        routeVersion: event.routeVersion,
        sequenceMode: event.sequenceMode,
      );

      // Load route checkpoints
      final routeCheckpoints = await _getRouteCheckpointsUseCase(event.routeId);
      _cachedRouteCheckpoints = routeCheckpoints;

      emit(PatrolActive(
        patrolSession: patrolSession,
        routeCheckpoints: routeCheckpoints,
        completedEvents: [],
      ));
    } catch (e) {
      emit(PatrolError('Memulai patroli gagal: $e'));
    }
  }

  Future<void> _onCompletePatrolRequested(
    CompletePatrolRequested event,
    Emitter<PatrolState> emit,
  ) async {
    if (state is! PatrolActive) return;
    
    emit(const PatrolCompleteProgress());
    try {
      final patrolSession = await _completePatrolUseCase(event.patrolSessionId);
      emit(PatrolCompleted(patrolSession));
    } catch (e) {
      emit(PatrolError('Menyelesaikan patroli gagal: $e'));
    }
  }

  Future<void> _onRecordPatrolEventRequested(
    RecordPatrolEventRequested event,
    Emitter<PatrolState> emit,
  ) async {
    try {
      final patrolEvent = await _recordPatrolEventUseCase(
        patrolSessionId: event.patrolSessionId,
        checkpointId: event.checkpointId,
        guardUserId: event.guardUserId,
        sequenceNumber: event.sequenceNumber,
        scannedAt: event.scannedAt,
        photoRequired: event.photoRequired,
        photoMediaAssetId: event.photoMediaAssetId,
        photoPath: event.photoPath,
        photoSha256: event.photoSha256,
        photoFileSize: event.photoFileSize,
        photoUnavailableReason: event.photoUnavailableReason,
        selfiePath: event.selfiePath,
        selfieSha256: event.selfieSha256,
        selfieFileSize: event.selfieFileSize,
        selfieUnavailableReason: event.selfieUnavailableReason,
        qrSignature: event.qrSignature,
        qrPublicKeyUsed: event.qrPublicKeyUsed,
        gpsLatitude: event.gpsLatitude,
        gpsLongitude: event.gpsLongitude,
        gpsAccuracyM: event.gpsAccuracyM,
        dwellSeconds: event.dwellSeconds,
        extraPhotos: event.extraPhotos,
      );

      _cachedEvents = [..._cachedEvents, patrolEvent];
      _emitActiveIfPossible(emit);
    } catch (e) {
      emit(PatrolError('Mencatat kejadian patroli gagal: $e'));
    }
  }

  Future<void> _onRecordChecklistRequested(
    RecordChecklistRequested event,
    Emitter<PatrolState> emit,
  ) async {
    try {
      await _recordChecklistUseCase(
        patrolSessionId: event.patrolSessionId,
        checkpointId: event.checkpointId,
        results: event.results,
        checkedAt: event.checkedAt,
      );
    } catch (e) {
      emit(PatrolError('Menyimpan checklist gagal: $e'));
    }
  }

  Future<void> _onRecordFindingRequested(
    RecordFindingRequested event,
    Emitter<PatrolState> emit,
  ) async {
    try {
      final finding = await _recordFindingUseCase(
        patrolSessionId: event.patrolSessionId,
        checkpointId: event.checkpointId,
        note: event.note,
        urgency: event.urgency,
        handlingStatus: event.handlingStatus,
        resolutionNote: event.resolutionNote,
        occurredAt: event.occurredAt,
        photos: event.photos,
        resolutionPhotos: event.resolutionPhotos,
      );
      final current = state;
      if (current is PatrolActive) {
        emit(PatrolActive(
          patrolSession: current.patrolSession,
          routeCheckpoints: current.routeCheckpoints,
          completedEvents: current.completedEvents,
          findings: [...current.findings, finding],
        ));
      }
    } catch (e) {
      emit(PatrolError('Menyimpan temuan gagal: $e'));
    }
  }

  Future<void> _onScanQrRequested(
    ScanQrRequested event,
    Emitter<PatrolState> emit,
  ) async {
    emit(const PatrolScanning());
    try {
      final result = await _scanCheckpointUseCase(
        session: event.session,
        qrPayload: event.qrPayload,
      );
      emit(PatrolScanResultState(
        result: result,
        session: event.session,
        routeCheckpoints: List.from(_cachedRouteCheckpoints),
        completedEvents: List.from(_cachedEvents),
      ));
    } catch (e) {
      emit(PatrolError('Gagal memindai QR: $e'));
    }
  }

  Future<void> _onCaptureCheckpointMediaRequested(
    CaptureCheckpointMediaRequested event,
    Emitter<PatrolState> emit,
  ) async {
    try {
      final capturedAt = DateTime.now();
      CapturedMedia? photo;
      CapturedMedia? selfie;

      if (event.photoBytes != null) {
        photo = await _takePhotoUseCase(
          bytes: Uint8List.fromList(event.photoBytes!),
          latitude: event.latitude ?? 0,
          longitude: event.longitude ?? 0,
          accuracy: event.accuracy,
          capturedAt: capturedAt,
        );
      }

      if (event.selfieBytes != null) {
        selfie = await _takeSelfieUseCase(
          bytes: Uint8List.fromList(event.selfieBytes!),
          latitude: event.latitude ?? 0,
          longitude: event.longitude ?? 0,
          accuracy: event.accuracy,
          capturedAt: capturedAt,
        );
      }

      final patrolEvent = await _recordPatrolEventUseCase(
        patrolSessionId: event.session.id,
        checkpointId: event.scan.checkpoint.id,
        guardUserId: event.session.guardUserId,
        sequenceNumber: event.scan.routeCheckpoint.sequenceOrder,
        scannedAt: capturedAt,
        photoRequired: event.scan.routeCheckpoint.photoRequired,
        photoPath: photo?.path,
        photoSha256: photo?.sha256,
        photoFileSize: photo?.sizeBytes,
        selfiePath: selfie?.path,
        selfieSha256: selfie?.sha256,
        selfieFileSize: selfie?.sizeBytes,
        qrSignature: event.qrSignature,
        qrPublicKeyUsed: event.qrPublicKeyUsed,
        gpsLatitude: event.latitude,
        gpsLongitude: event.longitude,
        gpsAccuracyM: event.accuracy,
      );

      _cachedEvents = [..._cachedEvents, patrolEvent];
      emit(PatrolActive(
        patrolSession: event.session,
        routeCheckpoints: _cachedRouteCheckpoints,
        completedEvents: List.from(_cachedEvents),
      ));
    } catch (e) {
      emit(PatrolError('Gagal menyimpan foto checkpoint: $e'));
    }
  }

  void _emitActiveIfPossible(Emitter<PatrolState> emit) {
    final current = state;
    if (current is PatrolActive) {
      emit(PatrolActive(
        patrolSession: current.patrolSession,
        routeCheckpoints: current.routeCheckpoints,
        completedEvents: List.from(_cachedEvents),
        findings: current.findings,
      ));
    } else if (current is PatrolScanResultState) {
      emit(PatrolActive(
        patrolSession: current.session,
        routeCheckpoints: current.routeCheckpoints,
        completedEvents: List.from(_cachedEvents),
      ));
    }
  }

  Future<void> _onActivePatrolSessionLoaded(
    ActivePatrolSessionLoaded event,
    Emitter<PatrolState> emit,
  ) async {
    emit(const PatrolLoading());
    try {
      final patrolSession = await _getActivePatrolSessionUseCase(event.guardUserId);
      if (patrolSession == null) {
        emit(const PatrolNotStarted());
      } else if (patrolSession.status == 'completed') {
        emit(PatrolCompleted(patrolSession));
      } else {
        // Load route checkpoints and existing events
        final routeCheckpoints = await _getRouteCheckpointsUseCase(patrolSession.routeId);
        _cachedRouteCheckpoints = routeCheckpoints;
        _cachedEvents = await _getPatrolEventsUseCase(patrolSession.id);
        final findings = await _getPatrolFindingsUseCase(patrolSession.id);

        emit(PatrolActive(
          patrolSession: patrolSession,
          routeCheckpoints: routeCheckpoints,
          completedEvents: List.from(_cachedEvents),
          findings: findings,
        ));
      }
    } catch (e) {
      emit(PatrolError('Gagal memuat sesi patroli: $e'));
    }
  }

  Future<void> _onActivePatrolSessionSubscriptionRequested(
    ActivePatrolSessionSubscriptionRequested event,
    Emitter<PatrolState> emit,
  ) async {
    await _activePatrolSubscription?.cancel();
    // Never emit from a stream listener: the event handler has already
    // completed by then. Re-dispatch and let the loaded handler emit.
    _activePatrolSubscription = _watchActivePatrolSessionUseCase(event.guardUserId).listen(
      (_) => add(ActivePatrolSessionLoaded(event.guardUserId)),
      onError: (_) {},
    );
  }

  Future<void> _onRouteCheckpointsLoaded(
    RouteCheckpointsLoaded event,
    Emitter<PatrolState> emit,
  ) async {
    try {
      final routeCheckpoints = await _getRouteCheckpointsUseCase(event.routeId);
      _cachedRouteCheckpoints = routeCheckpoints;
      emit(RouteCheckpointsLoadedState(routeCheckpoints));
    } catch (e) {
      emit(PatrolError('Gagal memuat checkpoint rute: $e'));
    }
  }

  @override
  Future<void> close() {
    _activePatrolSubscription?.cancel();
    return super.close();
  }
}