import 'package:flutter/services.dart';

/// Receives incident ids from native urgent notifications. The Android
/// background service posts data-only urgent alerts itself; taps or "Lihat"
/// actions reach Flutter through this channel, both on warm and cold start.
class UrgentPushBridge {
  UrgentPushBridge({
    MethodChannel channel = const MethodChannel(
      'com.tvri.security/urgent_push',
    ),
  }) : _channel = channel;

  final MethodChannel _channel;
  void Function(String incidentId)? _onOpenIncident;
  bool _listening = false;

  Future<void> start({
    required void Function(String incidentId) onOpenIncident,
  }) async {
    _onOpenIncident = onOpenIncident;
    if (!_listening) {
      _channel.setMethodCallHandler(_handle);
      _listening = true;
    }
    try {
      final pending = await _channel.invokeMapMethod<String, dynamic>(
        'takePendingIncident',
      );
      final id = (pending?['incident_id'] ?? '').toString().trim();
      if (id.isNotEmpty) _onOpenIncident?.call(id);
    } on MissingPluginException {
      // Tidak ada native bridge (mis. test atau platform lain).
    } on PlatformException {
      // Kegagalan native tidak boleh memblokir startup aplikasi.
    }
  }

  Future<dynamic> _handle(MethodCall call) async {
    if (call.method == 'openIncident') {
      final args = call.arguments;
      final id = args is Map
          ? (args['incident_id'] ?? '').toString().trim()
          : '';
      if (id.isNotEmpty) _onOpenIncident?.call(id);
    }
    return null;
  }

  void dispose() {
    _onOpenIncident = null;
    if (_listening) {
      _channel.setMethodCallHandler(null);
      _listening = false;
    }
  }
}
