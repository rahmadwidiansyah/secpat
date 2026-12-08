import '../entities/duty_session.dart';
import '../entities/duty_validation_exception.dart';
import '../repositories/duty_repository.dart';

class CheckInUseCase {
  final DutyRepository _repository;

  CheckInUseCase(this._repository);

  Future<DutySession> call({
    required String assignmentId,
    required String guardUserId,
    required String deviceId,
    required DateTime checkInAt,
  }) async {
    final activeSession = await _repository.getActiveDutySession(guardUserId);
    if (activeSession != null && activeSession.status == 'active') {
      throw const DutyValidationException(
        'Anda masih memiliki sesi tugas aktif. Selesaikan check-out terlebih dahulu.',
      );
    }

    final assignment = await _repository.getAssignment(assignmentId);
    if (assignment == null) {
      throw const DutyValidationException('Penugasan tidak ditemukan.');
    }
    if (assignment.assignmentStatus != 'active') {
      throw const DutyValidationException('Penugasan ini tidak aktif.');
    }
    if (assignment.guardUserId != guardUserId) {
      throw const DutyValidationException('Penugasan ini bukan untuk Anda.');
    }
    if (assignment.scheduleStatus != 'published') {
      throw const DutyValidationException('Jadwal belum dipublikasikan.');
    }

    final at = checkInAt.toUtc();
    if (at.isBefore(assignment.checkInOpensAt)) {
      throw const DutyValidationException('Check-in belum dibuka.');
    }
    if (at.isAfter(assignment.checkInClosesAt)) {
      throw const DutyValidationException('Waktu check-in sudah berakhir.');
    }

    return _repository.checkIn(
      assignmentId: assignmentId,
      guardUserId: guardUserId,
      deviceId: deviceId,
      checkInAt: checkInAt,
    );
  }
}
