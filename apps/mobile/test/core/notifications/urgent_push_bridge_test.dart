import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/core/notifications/urgent_push_bridge.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('com.tvri.security/urgent_push');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
  });

  test('cold start membaca incident tertunda dari native', () async {
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'takePendingIncident') {
        return {'incident_id': 'inc-cold', 'report_number': 'INC-1'};
      }
      return null;
    });

    final opened = <String>[];
    final bridge = UrgentPushBridge(channel: channel);
    await bridge.start(onOpenIncident: opened.add);

    expect(opened, ['inc-cold']);
    bridge.dispose();
  });

  test('tap notifikasi saat app hidup memanggil callback', () async {
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'takePendingIncident') return null;
      return null;
    });

    final opened = <String>[];
    final bridge = UrgentPushBridge(channel: channel);
    await bridge.start(onOpenIncident: opened.add);

    await messenger.handlePlatformMessage(
      'com.tvri.security/urgent_push',
      const StandardMethodCodec().encodeMethodCall(
        const MethodCall('openIncident', {
          'incident_id': 'inc-warm',
          'report_number': 'INC-2',
        }),
      ),
      (_) {},
    );
    await pumpEventQueue();
    expect(opened, ['inc-warm']);
    bridge.dispose();
  });

  test('bridge native tidak tersedia tidak melempar error', () async {
    final opened = <String>[];
    final bridge = UrgentPushBridge(channel: channel);
    await bridge.start(onOpenIncident: opened.add);
    expect(opened, isEmpty);
    bridge.dispose();
  });
}
