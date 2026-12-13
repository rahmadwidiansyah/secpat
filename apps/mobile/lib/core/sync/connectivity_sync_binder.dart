import 'dart:async';

class ConnectivitySyncBinder {
  final Stream<bool> _connectedStream;
  final void Function() _requestSync;
  final void Function(bool connected)? _onConnectionChanged;

  StreamSubscription<bool>? _subscription;
  bool _wasConnected = true;

  ConnectivitySyncBinder({
    required Stream<bool> connectedStream,
    required void Function() requestSync,
    void Function(bool connected)? onConnectionChanged,
  })  : _connectedStream = connectedStream,
        _requestSync = requestSync,
        _onConnectionChanged = onConnectionChanged;

  Future<void> start() async {
    await stop();
    _subscription = _connectedStream.listen((connected) {
      _onConnectionChanged?.call(connected);
      if (connected && !_wasConnected) {
        _requestSync();
      }
      _wasConnected = connected;
    });
  }

  Future<void> stop() async {
    await _subscription?.cancel();
    _subscription = null;
  }
}
