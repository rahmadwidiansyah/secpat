import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/features/patrol/domain/geo_guard.dart';

void main() {
  test('menolak ketika di luar radius', () {
    final issue = geofenceIssue(
      checkpointLat: -7.05,
      checkpointLon: 110.4,
      radiusM: 50,
      gpsLat: -7.0510,
      gpsLon: 110.4,
      accuracyM: 5,
    );

    expect(issue, contains('di luar radius'));
  });

  test('menerima ketika di dalam radius', () {
    expect(
      geofenceIssue(
        checkpointLat: -7.05,
        checkpointLon: 110.4,
        radiusM: 50,
        gpsLat: -7.0501,
        gpsLon: 110.4,
        accuracyM: 5,
      ),
      isNull,
    );
  });

  test('tanpa fix GPS tidak memutuskan; server yang menolak bila wajib', () {
    expect(
      geofenceIssue(
        checkpointLat: -7.05,
        checkpointLon: 110.4,
        radiusM: 50,
        gpsLat: null,
        gpsLon: null,
      ),
      isNull,
    );
  });

  test('checkpoint tanpa radius tidak dibatasi', () {
    expect(
      geofenceIssue(
        checkpointLat: -7.05,
        checkpointLon: 110.4,
        radiusM: null,
        gpsLat: -7.9,
        gpsLon: 110.4,
      ),
      isNull,
    );
  });
}
