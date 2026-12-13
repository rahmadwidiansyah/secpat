import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/incident.dart';
import '../../domain/usecases/acknowledge_incident_usecase.dart';
import '../../domain/usecases/get_urgent_incidents_usecase.dart';
import '../../domain/usecases/pull_urgent_incidents_usecase.dart';

part 'incident_event.dart';
part 'incident_state.dart';

class IncidentBloc extends Bloc<IncidentEvent, IncidentState> {
  final PullUrgentIncidentsUseCase _pullUrgentIncidentsUseCase;
  final AcknowledgeIncidentUseCase _acknowledgeIncidentUseCase;
  final GetUrgentIncidentsUseCase _getUrgentIncidentsUseCase;

  IncidentBloc({
    required PullUrgentIncidentsUseCase pullUrgentIncidentsUseCase,
    required AcknowledgeIncidentUseCase acknowledgeIncidentUseCase,
    required GetUrgentIncidentsUseCase getUrgentIncidentsUseCase,
  }) : _pullUrgentIncidentsUseCase = pullUrgentIncidentsUseCase,
       _acknowledgeIncidentUseCase = acknowledgeIncidentUseCase,
       _getUrgentIncidentsUseCase = getUrgentIncidentsUseCase,
       super(const IncidentState()) {
    on<LoadUrgentIncidents>(_onLoadUrgentIncidents);
    on<RefreshUrgentIncidents>(_onRefreshUrgentIncidents);
    on<AcknowledgeIncident>(_onAcknowledgeIncident);
  }

  Future<List<Incident>> _loadLocal() async {
    return _getUrgentIncidentsUseCase();
  }

  Future<void> _onLoadUrgentIncidents(
    LoadUrgentIncidents event,
    Emitter<IncidentState> emit,
  ) async {
    // Offline-first: tampilkan data lokal dulu, pull sebagai enhancement.
    var localIncidents = await _loadLocal();
    emit(
      state.copyWith(
        status: IncidentStatus.loaded,
        urgentIncidents: localIncidents,
      ),
    );
    await _pullAndReload(emit);
  }

  Future<void> _onRefreshUrgentIncidents(
    RefreshUrgentIncidents event,
    Emitter<IncidentState> emit,
  ) async {
    emit(state.copyWith(status: IncidentStatus.loading, errorMessage: null));
    await _pullAndReload(emit);
  }

  Future<void> _pullAndReload(Emitter<IncidentState> emit) async {
    String? errorMessage;
    try {
      await _pullUrgentIncidentsUseCase();
    } catch (e) {
      // Pull gagal (offline). Data lokal tetap tampil; pull berikutnya
      // akan melanjutkan lewat sync flow.
      errorMessage = e.toString();
    }
    final localIncidents = await _loadLocal();
    emit(
      state.copyWith(
        status: IncidentStatus.loaded,
        urgentIncidents: localIncidents,
        errorMessage: errorMessage,
      ),
    );
  }

  Future<void> _onAcknowledgeIncident(
    AcknowledgeIncident event,
    Emitter<IncidentState> emit,
  ) async {
    try {
      await _acknowledgeIncidentUseCase(event.incidentId);
    } catch (_) {
      // Local-first: update lokal + outbox sudah selesai di use case.
      // Kegagalan remote tidak memblokir UI (akan di-push saat sync).
    }
    final localIncidents = await _loadLocal();
    emit(
      state.copyWith(
        status: IncidentStatus.loaded,
        urgentIncidents: localIncidents,
      ),
    );
  }
}
