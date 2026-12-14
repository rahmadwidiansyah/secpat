import 'dart:math' as math;

const double _earthRadiusM = 6371000;

double _radians(double degrees) => degrees * math.pi / 180;

/// Great-circle distance in metres between two WGS84 points.
double distanceMeters(double lat1, double lon1, double lat2, double lon2) {
  final phi1 = _radians(lat1);
  final phi2 = _radians(lat2);
  final dPhi = _radians(lat2 - lat1);
  final dLambda = _radians(lon2 - lon1);
  final sinDPhi = math.sin(dPhi / 2);
  final sinDLambda = math.sin(dLambda / 2);

  final a = sinDPhi * sinDPhi +
      math.cos(phi1) * math.cos(phi2) * sinDLambda * sinDLambda;

  return 2 * _earthRadiusM * math.atan2(math.sqrt(a), math.sqrt(1 - a));
}

/// User-facing warning when the device is clearly outside a checkpoint's
/// radius, or null when the scan may proceed. A missing GPS fix is not
/// decided here: the server rejects it only when the checkpoint requires GPS.
String? geofenceIssue({
  required double? checkpointLat,
  required double? checkpointLon,
  required double? radiusM,
  required double? gpsLat,
  required double? gpsLon,
  double? accuracyM,
}) {
  if (radiusM == null ||
      checkpointLat == null ||
      checkpointLon == null ||
      gpsLat == null ||
      gpsLon == null) {
    return null;
  }

  final distance = distanceMeters(gpsLat, gpsLon, checkpointLat, checkpointLon);
  // Batasi toleransi agar fix GPS buruk tidak membuat radius tak terbatas.
  final tolerance = math.min(accuracyM ?? 0, 30);
  if (distance <= radiusM + tolerance) return null;

  return 'Anda di luar radius checkpoint '
      '(${distance.round()} m, maks ${radiusM.round()} m).';
}
