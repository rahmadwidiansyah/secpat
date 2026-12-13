import '../entities/checklist_item.dart';
import '../repositories/patrol_repository.dart';

class RecordChecklistUseCase {
  final PatrolRepository _repository;

  RecordChecklistUseCase(this._repository);

  Future<void> call({
    required String patrolSessionId,
    required String checkpointId,
    required List<ChecklistResult> results,
    required DateTime checkedAt,
  }) {
    return _repository.recordChecklistResults(
      patrolSessionId: patrolSessionId,
      checkpointId: checkpointId,
      results: results,
      checkedAt: checkedAt,
    );
  }
}
