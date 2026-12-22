import '../entities/checklist_item.dart';
import '../entities/patrol_finding.dart';
import '../repositories/patrol_repository.dart';

class RecordFindingUseCase {
  final PatrolRepository _repository;

  RecordFindingUseCase(this._repository);

  Future<PatrolFinding> call({
    required String patrolSessionId,
    String? checkpointId,
    required String note,
    required String urgency,
    required String handlingStatus,
    String? resolutionNote,
    required DateTime occurredAt,
    List<CapturedPhoto> photos = const [],
    List<CapturedPhoto> resolutionPhotos = const [],
  }) {
    return _repository.recordFinding(
      patrolSessionId: patrolSessionId,
      checkpointId: checkpointId,
      note: note,
      urgency: urgency,
      handlingStatus: handlingStatus,
      resolutionNote: resolutionNote,
      occurredAt: occurredAt,
      photos: photos,
      resolutionPhotos: resolutionPhotos,
    );
  }
}
