import '../../duty/domain/entities/duty_assignment.dart';
import '../../incident/domain/entities/incident.dart';
import '../../tasks/domain/schedule_status.dart';

class AppNotification {
  final String id;
  final String title;
  final String body;
  final DateTime at;
  final bool isRead;

  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.at,
    this.isRead = false,
  });
}

/// Derives the in-app notification list from local state. No push, no network:
/// unread is simply "not in the stored read set".
List<AppNotification> deriveNotifications({
  required List<Incident> urgentIncidents,
  required List<DutyAssignment> schedules,
  required Set<String> readIds,
  required DateTime now,
}) {
  final items = <AppNotification>[];

  for (final incident in urgentIncidents) {
    final id = 'incident:${incident.id}';
    items.add(
      AppNotification(
        id: id,
        title: 'Insiden darurat',
        body: incident.title,
        at: incident.receivedAtServer ?? incident.reportedAtDevice ?? now,
        isRead: readIds.contains(id),
      ),
    );
  }

  for (final schedule in schedules) {
    if (deriveScheduleStatus(schedule, now) != ScheduleStatus.ready) continue;
    final id = 'schedule:${schedule.assignmentId}';
    items.add(
      AppNotification(
        id: id,
        title: 'Jadwal patroli siap',
        body: '${schedule.routeLabel} · ${schedule.shiftName}',
        at: schedule.checkInOpensAt,
        isRead: readIds.contains(id),
      ),
    );
  }

  items.sort((a, b) => b.at.compareTo(a.at));
  return items;
}
