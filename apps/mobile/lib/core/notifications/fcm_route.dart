/// What a push payload should do when it arrives.
enum FcmRoute { pullUrgent, openIncident, ignore }

/// Maps an FCM data payload to an app action. A tap on a specific incident
/// opens its detail; an urgent broadcast arriving/received without opening
/// pulls the inbox and sounds the foreground alarm; anything else is ignored.
FcmRoute decideFcmRoute(
  Map<String, dynamic> data, {
  bool openedFromNotification = false,
}) {
  final incidentId = (data['incident_id'] ?? '').toString().trim();
  final urgent = data['type'] == 'urgent_incident';
  if (openedFromNotification && incidentId.isNotEmpty) {
    return FcmRoute.openIncident;
  }
  if (urgent) return FcmRoute.pullUrgent;
  if (incidentId.isNotEmpty) return FcmRoute.openIncident;
  return FcmRoute.ignore;
}
