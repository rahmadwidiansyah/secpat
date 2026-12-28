import 'dart:async';

import 'package:flutter/material.dart';

/// Alarm + satu popup. Push beruntun tidak menumpuk popup.
class UrgentAlert {
  UrgentAlert({
    required this.navigatorKey,
    required this.startSound,
    required this.stopSound,
    required this.openIncident,
  });

  final GlobalKey<NavigatorState> navigatorKey;
  final VoidCallback startSound;
  final VoidCallback stopSound;
  final ValueChanged<String> openIncident;

  Route<void>? _route;
  Timer? _timeout;
  String _incidentId = '';

  void show(String incidentId) {
    if (incidentId.isNotEmpty) _incidentId = incidentId;
    startSound();
    _timeout?.cancel();
    _timeout = Timer(const Duration(seconds: 60), stopSound);

    final navigator = navigatorKey.currentState;
    if (navigator == null || _route != null) return;
    final route = DialogRoute<void>(
      context: navigator.context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.sos, size: 48, color: Colors.red),
        title: const Text('SOS: butuh bantuan'),
        content: const Text('Ada petugas yang meminta bantuan.'),
        actions: [
          TextButton(onPressed: stopSound, child: const Text('Matikan suara')),
          FilledButton(
            onPressed: () {
              final id = _incidentId;
              dismiss();
              openIncident(id);
            },
            child: const Text('Lihat'),
          ),
        ],
      ),
    );
    _route = route;
    navigator.push(route).whenComplete(() {
      if (_route == route) _close();
    });
  }

  void dismiss() {
    final route = _route;
    _close();
    if (route != null && route.isActive) {
      navigatorKey.currentState?.removeRoute(route);
    }
  }

  void _close() {
    _route = null;
    _incidentId = '';
    _timeout?.cancel();
    stopSound();
  }
}
