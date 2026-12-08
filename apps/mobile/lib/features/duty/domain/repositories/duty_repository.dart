import '../entities/duty_assignment.dart';
import '../entities/duty_session.dart';

abstract class DutyRepository {
  Future<DutySession?> getActiveDutySession(String guardUserId);
  Future<List<DutyAssignment>> getTodaySchedules(String guardUserId);
  Future<DutyAssignment?> getAssignment(String assignmentId);
  Future<DutySession> checkIn({
    required String assignmentId,
    required String guardUserId,
    required String deviceId,
    required DateTime checkInAt,
  });
  Future<DutySession> checkOut({
    required String dutySessionId,
    required DateTime checkOutAt,
  });
  Future<void> saveDutySession(DutySession session);
  Future<void> syncDutySession(DutySession session);
  Stream<DutySession?> watchActiveDutySession(String guardUserId);
}