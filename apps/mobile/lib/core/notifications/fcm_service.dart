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

/// Glue tipis ke Firebase: registrasi token, refresh token, dan routing pesan.
/// Keputusan routing ada di [decideFcmRoute] agar bisa diuji tanpa plugin.
class FcmService {
  FcmService({required this.onRoute, required this.uploadToken});

  final void Function(FcmRoute route, Map<String, dynamic> data) onRoute;
  final Future<void> Function(String token) uploadToken;

  StreamSubscription<String>? _tokenRefresh;
  final List<StreamSubscription<RemoteMessage>> _messages = [];

  /// No-op bila kredensial FCM tidak diberikan saat build.
  Future<void> init() async {
    final options = fcmOptionsFromEnvironment();
    if (options == null) return;

    try {
      await Firebase.initializeApp(options: options);
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission();

      // v17's register()/onRegistered expose the Firebase Installation ID,
      // but FCM HTTP v1 targets registration tokens, so keep getToken().
      // ignore: deprecated_member_use
      final token = await messaging.getToken();
      if (token != null && token.isNotEmpty) {
        await uploadToken(token);
      }
      // ignore: deprecated_member_use
      _tokenRefresh = messaging.onTokenRefresh.listen(uploadToken);

      _messages
        ..add(FirebaseMessaging.onMessage.listen(_dispatch))
        ..add(FirebaseMessaging.onMessageOpenedApp.listen(_dispatch));
    } catch (error) {
      // Push bersifat pelengkap: kegagalan FCM tidak boleh mematikan app.
      debugPrint('FCM init gagal: $error');
    }
  }

  void _dispatch(RemoteMessage message) {
    final route = decideFcmRoute(message.data);
    if (route != FcmRoute.ignore) onRoute(route, message.data);
  }

  Future<void> dispose() async {
    await _tokenRefresh?.cancel();
    for (final subscription in _messages) {
      await subscription.cancel();
    }
  }
}
