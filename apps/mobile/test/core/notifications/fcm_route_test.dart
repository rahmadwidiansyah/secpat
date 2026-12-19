import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/core/notifications/fcm_route.dart';

void main() {
  test('payload urgent memicu pull, payload insiden membuka detail', () {
    expect(decideFcmRoute({'type': 'urgent_incident'}), FcmRoute.pullUrgent);
    expect(decideFcmRoute({'incident_id': 'abc'}), FcmRoute.openIncident);
    expect(decideFcmRoute({}), FcmRoute.ignore);
  });

  test('pesan foreground urgent tetap pull walau ada incident_id', () {
    expect(
      decideFcmRoute({'type': 'urgent_incident', 'incident_id': 'inc-1'}),
      FcmRoute.pullUrgent,
    );
  });

  test('tap notifikasi urgent dengan incident_id membuka detail', () {
    expect(
      decideFcmRoute(
        {'type': 'urgent_incident', 'incident_id': 'inc-1'},
        openedFromNotification: true,
      ),
      FcmRoute.openIncident,
    );
    expect(
      decideFcmRoute(
        {'type': 'urgent_incident', 'incident_id': '   '},
        openedFromNotification: true,
      ),
      FcmRoute.pullUrgent,
    );
    expect(
      decideFcmRoute(
        {'type': 'urgent_incident'},
        openedFromNotification: true,
      ),
      FcmRoute.pullUrgent,
    );
  });
}
