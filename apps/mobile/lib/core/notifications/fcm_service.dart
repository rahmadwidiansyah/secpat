import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import 'fcm_route.dart';

/// FirebaseOptions dari dart-define, sehingga build tetap jalan tanpa file
/// google-services.json (yang berisi kunci klien dan tidak di-commit).
/// Mengembalikan null bila kredensial belum diberikan.
FirebaseOptions? fcmOptionsFromEnvironment() {
  const apiKey = String.fromEnvironment('SECPAT_FCM_API_KEY');
  const appId = String.fromEnvironment('SECPAT_FCM_APP_ID');
  const senderId = String.fromEnvironment('SECPAT_FCM_SENDER_ID');
  const projectId = String.fromEnvironment('SECPAT_FCM_PROJECT_ID');
  const storageBucket = String.fromEnvironment('SECPAT_FCM_STORAGE_BUCKET');

  if (apiKey.isEmpty || appId.isEmpty || senderId.isEmpty || projectId.isEmpty) {
    return null;
  }

  return FirebaseOptions(
    apiKey: apiKey,
    appId: appId,
    messagingSenderId: senderId,
    projectId: projectId,
    storageBucket: storageBucket.isEmpty ? null : storageBucket,
  );
}

/// Thin seam over Firebase Messaging so [FcmService] is testable without
/// plugin channels.
abstract interface class FcmClient {
  Future<void> initialize();
  Future<void> requestPermission();
  Future<String?> getToken();
  Stream<String> get onTokenRefresh;
  Stream<Map<String, dynamic>> get onMessage;
  Stream<Map<String, dynamic>> get onMessageOpenedApp;
  Future<Map<String, dynamic>?> getInitialMessage();
  Future<void> dispose();
}

class FirebaseFcmClient implements FcmClient {
  FirebaseFcmClient(this.options);

  final FirebaseOptions options;
  late final FirebaseMessaging _messaging;

  @override
  Future<void> initialize() async {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(options: options);
    }
    _messaging = FirebaseMessaging.instance;
  }

  @override
  Future<void> requestPermission() async {
    await _messaging.requestPermission();
  }

  // v17's register()/onRegistered expose the Firebase Installation ID, but FCM
  // HTTP v1 targets registration tokens, so keep getToken().
  @override
  Future<String?> getToken() async {
    // ignore: deprecated_member_use
    return _messaging.getToken();
  }

  @override
  Stream<String> get onTokenRefresh {
    // ignore: deprecated_member_use
    return _messaging.onTokenRefresh;
  }

  @override
  Stream<Map<String, dynamic>> get onMessage =>
      FirebaseMessaging.onMessage.map((message) => message.data);

  @override
  Stream<Map<String, dynamic>> get onMessageOpenedApp =>
      FirebaseMessaging.onMessageOpenedApp.map((message) => message.data);

  @override
  Future<Map<String, dynamic>?> getInitialMessage() async {
    final message = await _messaging.getInitialMessage();
    return message?.data;
  }

  @override
  Future<void> dispose() async {}
}

/// Glue tipis ke Firebase: registrasi token, refresh token, dan routing pesan.
/// Keputusan routing ada di [decideFcmRoute] agar bisa diuji tanpa plugin.
class FcmService {
  FcmService({
    required this.onRoute,
    required this.uploadToken,
    FcmClient? client,
  }) : _injectedClient = client;

  final void Function(FcmRoute route, Map<String, dynamic> data) onRoute;
  final Future<void> Function(String token) uploadToken;
  final FcmClient? _injectedClient;

  FcmClient? _client;
  StreamSubscription<String>? _tokenRefresh;
  final List<StreamSubscription<Map<String, dynamic>>> _messages = [];
  String? _pendingToken;
  bool _initialized = false;
  bool _disposed = false;

  /// Token terakhir yang gagal diunggah (mis. sebelum login), atau null bila
  /// sudah tersinkron ke server.
  String? get pendingToken => _pendingToken;

  /// No-op bila kredensial FCM tidak diberikan saat build.
  Future<void> init() async {
    if (_initialized || _disposed) return;
    FcmClient? client = _injectedClient;
    if (client == null) {
      final options = fcmOptionsFromEnvironment();
      if (options == null) return;
      client = FirebaseFcmClient(options);
    }
    _initialized = true;
    _client = client;

    try {
      await client.initialize();
    } catch (error) {
      // Push bersifat pelengkap: kegagalan FCM tidak boleh mematikan app.
      debugPrint('FCM init gagal: $error');
      return;
    }
    try {
      await client.requestPermission();
    } catch (error) {
      debugPrint('FCM permission gagal: $error');
    }

    // Listener dipasang sebelum upload token: kegagalan upload (mis. 401
    // sebelum login) tidak boleh membuat notifikasi berhenti dirutekan.
    _tokenRefresh = client.onTokenRefresh.listen(_uploadSafely);
    _messages
      ..add(client.onMessage.listen((data) => _dispatchData(data)))
      ..add(
        client.onMessageOpenedApp.listen(
          (data) => _dispatchData(data, openedFromNotification: true),
        ),
      );

    try {
      final initial = await client.getInitialMessage();
      if (initial != null) {
        _dispatchData(initial, openedFromNotification: true);
      }
    } catch (error) {
      debugPrint('FCM initial message gagal: $error');
    }

    try {
      final token = await client.getToken();
      if (token != null && token.isNotEmpty) {
        await _uploadSafely(token);
      }
    } catch (error) {
      debugPrint('FCM token gagal: $error');
    }
  }

  /// Coba unggah ulang token tertunda (dipanggil setelah login sukses).
  Future<void> retryUpload() async {
    if (_disposed) return;
    var token = _pendingToken;
    if (token == null) {
      try {
        token = await _client?.getToken();
      } catch (error) {
        debugPrint('FCM token refresh gagal: $error');
      }
    }
    if (token != null && token.isNotEmpty) {
      await _uploadSafely(token);
    }
  }

  Future<void> _uploadSafely(String token) async {
    if (_disposed) return;
    final trimmed = token.trim();
    if (trimmed.isEmpty) return;
    _pendingToken = trimmed;
    try {
      await uploadToken(trimmed);
      if (_pendingToken == trimmed) _pendingToken = null;
    } catch (error) {
      debugPrint('FCM token upload gagal: $error');
    }
  }

  void _dispatchData(
    Map<String, dynamic> data, {
    bool openedFromNotification = false,
  }) {
    final route = decideFcmRoute(
      data,
      openedFromNotification: openedFromNotification,
    );
    if (route != FcmRoute.ignore) onRoute(route, data);
  }

  Future<void> dispose() async {
    _disposed = true;
    await _tokenRefresh?.cancel();
    _tokenRefresh = null;
    for (final subscription in _messages) {
      await subscription.cancel();
    }
    _messages.clear();
    await _client?.dispose();
    _client = null;
  }
}
