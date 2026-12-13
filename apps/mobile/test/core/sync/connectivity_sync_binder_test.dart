import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/core/sync/connectivity_sync_binder.dart';

void main() {
  test('requests sync only when connectivity is restored', () async {
    final controller = StreamController<bool>();
    var calls = 0;
    final binder = ConnectivitySyncBinder(
      connectedStream: controller.stream,
      requestSync: () => calls++,
    );

    await binder.start();
    controller.add(true);
    await pumpEventQueue();
    expect(calls, 0); // already assumed online until disconnected

    controller.add(false);
    await pumpEventQueue();
    expect(calls, 0);

    controller.add(true);
    await pumpEventQueue();
    expect(calls, 1);

    controller.add(true);
    await pumpEventQueue();
    expect(calls, 1); // no disconnected in between

    controller.add(false);
    controller.add(true);
    await pumpEventQueue();
    expect(calls, 2);

    await binder.stop();
    await controller.close();
  });

  test('reports every connectivity change, including disconnect', () async {
    final controller = StreamController<bool>();
    final changes = <bool>[];
    final binder = ConnectivitySyncBinder(
      connectedStream: controller.stream,
      requestSync: () {},
      onConnectionChanged: changes.add,
    );

    await binder.start();
    controller.add(false);
    await pumpEventQueue();
    controller.add(true);
    await pumpEventQueue();

    expect(changes, [false, true]);

    await binder.stop();
    await controller.close();
  });
}
