import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/core/notifications/fcm_route.dart';
import 'package:secpat_mobile/core/notifications/fcm_service.dart';

class _FakeFcmClient implements FcmClient {
  final messageController = StreamController<Map<String, dynamic>>.broadcast();
  final openedController = StreamController<Map<String, dynamic>>.broadcast();
  final refreshController = StreamController<String>.broadcast();

  bool initialized = false;
  bool permissionRequested = false;
  bool disposed = false;
  String? token = 'tok-initial';
  Map<String, dynamic>? initialMessage;

  @override
  Future<void> initialize() async {
    initialized = true;
  }

  @override
  Future<void> requestPermission() async {
    permissionRequested = true;
  }

  @override
  Future<String?> getToken() async => token;

  @override
  Stream<String> get onTokenRefresh => refreshController.stream;

  @override
  Stream<Map<String, dynamic>> get onMessage => messageController.stream;

  @override
  Stream<Map<String, dynamic>> get onMessageOpenedApp => openedController.stream;

  @override
  Future<Map<String, dynamic>?> getInitialMessage() async => initialMessage;

  @override
  Future<void> dispose() async {
    disposed = true;
    await messageController.close();
    await openedController.close();
    await refreshController.close();
  }
}

void main() {
  test('upload token gagal tidak memutus listener, lalu bisa diulang', () async {
    final client = _FakeFcmClient();
    final routes = <(FcmRoute, Map<String, dynamic>)>[];
    var failUpload = true;
    var attempts = 0;

    final service = FcmService(
      client: client,
      onRoute: (route, data) => routes.add((route, data)),
      uploadToken: (token) async {
        attempts++;
        if (failUpload) throw Exception('401 unauthenticated');
      },
    );

    await service.init();
    expect(client.initialized, isTrue);
    expect(client.permissionRequested, isTrue);
    expect(attempts, 1, reason: 'upload awal dicoba');

    // Listener tetap terpasang meski upload token gagal (mis. sebelum login).
    // Pesan foreground urgent harus memicu alarm (pullUrgent), bukan buka detail.
    client.messageController.add({
      'type': 'urgent_incident',
      'incident_id': 'inc-1',
    });
    await pumpEventQueue();
    expect(routes, hasLength(1));
    expect(routes.single.$1, FcmRoute.pullUrgent);
    expect(routes.single.$2['incident_id'], 'inc-1');

    failUpload = false;
    await service.retryUpload();
    expect(attempts, 2);
    expect(service.pendingToken, isNull);

    await service.dispose();
    expect(client.disposed, isTrue);
  });

  test('pesan pembuka aplikasi dari notifikasi ikut dirutekan', () async {
    final client = _FakeFcmClient()
      ..initialMessage = {
        'type': 'urgent_incident',
        'incident_id': 'cold-1',
      };
    final routes = <FcmRoute>[];

    final service = FcmService(
      client: client,
      onRoute: (route, _) => routes.add(route),
      uploadToken: (_) async {},
    );
    await service.init();

    expect(routes, [FcmRoute.openIncident]);
    await service.dispose();
  });

  test('token refresh diunggah dan tap background dirutekan', () async {
    final client = _FakeFcmClient();
    final uploaded = <String>[];
    final routes = <FcmRoute>[];

    final service = FcmService(
      client: client,
      onRoute: (route, _) => routes.add(route),
      uploadToken: (token) async => uploaded.add(token),
    );
    await service.init();
    expect(uploaded, ['tok-initial']);

    client.token = 'tok-refreshed';
    client.refreshController.add('tok-refreshed');
    await pumpEventQueue();
    expect(uploaded, ['tok-initial', 'tok-refreshed']);

    client.openedController.add({
      'type': 'urgent_incident',
      'incident_id': 'tap-2',
    });
    await pumpEventQueue();
    expect(routes, [FcmRoute.openIncident]);

    await service.dispose();
  });
}
