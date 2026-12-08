import 'dart:async';

import 'package:flutter/foundation.dart';

/// FCM placeholder untuk Phase 2.
///
/// Phase 3 menggantikan [init] dengan registrasi
/// `FirebaseMessaging.onMessage` / `onMessageOpenedApp` dan meneruskan payload
/// ke [dispatch]. Sampai saat itu, insiden urgent masuk lewat pull fallback
/// di flow sync (lihat `SyncRepositoryImpl.urgentIncidentPuller`).
class FcmPlaceholder {
  static final StreamController<Map<String, dynamic>> _controller =
      StreamController.broadcast();

  /// Titik registrasi listener FCM sesungguhnya (Phase 3).
  static void init() {
    // Phase 3: FirebaseMessaging.instance.requestPermission(),
    // FirebaseMessaging.onMessage.listen((message) => dispatch(message.data ?? {}));
  }

  /// Menerima payload pesan push. Stream [messages] kosong sampai FCM
  /// sesungguhnya terpasang di Phase 3.
  static void dispatch(Map<String, dynamic> message) {
    if (kDebugMode) {
      debugPrint('FCM placeholder message: $message');
    }
    if (!_controller.isClosed) {
      _controller.add(message);
    }
  }

  /// Stream payload FCM (kosong sampai Phase 3).
  static Stream<Map<String, dynamic>> get messages => _controller.stream;

  static Future<void> dispose() => _controller.close();
}
