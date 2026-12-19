import 'dart:async';

/// Carries incident ids from notification taps to the shell. If no shell is
/// listening yet (cold start before auth, or app closed), the latest id is
/// kept until [takePending] is called.
class IncidentDeepLinks {
  final _controller = StreamController<String>.broadcast();
  String? _pending;

  Stream<String> get stream => _controller.stream;

  void open(String incidentId) {
    final id = incidentId.trim();
    if (id.isEmpty || _controller.isClosed) return;
    if (_controller.hasListener) {
      _controller.add(id);
    } else {
      _pending = id;
    }
  }

  String? takePending() {
    final id = _pending;
    _pending = null;
    return id;
  }

  Future<void> dispose() => _controller.close();
}
