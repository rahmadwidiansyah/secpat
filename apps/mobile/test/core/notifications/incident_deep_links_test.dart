import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/core/notifications/incident_deep_links.dart';

void main() {
  test('deep-link sebelum shell terpasang disimpan untuk diambil sekali', () {
    final links = IncidentDeepLinks();
    addTearDown(links.dispose);

    links.open('inc-1');
    expect(links.takePending(), 'inc-1');
    expect(links.takePending(), isNull);

    links.open('   ');
    expect(links.takePending(), isNull);
  });

  test('deep-link saat shell mendengarkan langsung diteruskan', () async {
    final links = IncidentDeepLinks();
    addTearDown(links.dispose);

    final received = <String>[];
    final subscription = links.stream.listen(received.add);
    addTearDown(subscription.cancel);

    links.open('inc-2');
    await Future<void>.delayed(Duration.zero);

    expect(received, ['inc-2']);
    expect(links.takePending(), isNull);
  });
}
