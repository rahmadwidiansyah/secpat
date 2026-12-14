/// What a push payload should do when it arrives.
enum FcmRoute { pullUrgent, openIncident, ignore }

/// Maps an FCM data payload to an app action. Urgent broadcasts pull the
/// inbox; a specific incident opens its detail; anything else is ignored.
FcmRoute decideFcmRoute(Map<String, dynamic> data) {
  if (data['type'] == 'urgent_incident') return FcmRoute.pullUrgent;
  if ((data['incident_id'] ?? '').toString().isNotEmpty) {
    return FcmRoute.openIncident;
  }
  return FcmRoute.ignore;
}
