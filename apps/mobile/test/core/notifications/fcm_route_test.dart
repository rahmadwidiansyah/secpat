import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/core/notifications/fcm_route.dart';

void main() {
  test('payload urgent memicu pull, payload insiden membuka detail', () {
    expect(decideFcmRoute({'type': 'urgent_incident'}), FcmRoute.pullUrgent);
    expect(decideFcmRoute({'incident_id': 'abc'}), FcmRoute.openIncident);
    expect(decideFcmRoute({}), FcmRoute.ignore);
  });
}
