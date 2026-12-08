import 'dart:async';

class ConnectivitySyncBinder {
  final Stream<bool> _connectedStream;
  final void Function() _requestSync;

  StreamSubscription<bool>? _subscription;
  bool _wasConnected = true;

  ConnectivitySyncBinder({
    required Stream<bool> connectedStream,
    required void Function() requestSync,
  })  : _connectedStream = connectedStream,
        _requestSync = requestSync;

  Future<void> start() async {
    await stop();
    _subscription = _connectedStream.listen((connected) {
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
