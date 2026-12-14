import 'dart:async';

import 'package:flutter/services.dart';

/// Repeats the alert tone and heavy haptics while an urgent incident is not yet
/// opened. Background notifications are owned by the Android channel, which
/// cannot loop a sound, so this covers the foreground case.
class UrgentAlarm {
  UrgentAlarm({
    this.interval = const Duration(milliseconds: 1200),
    this.maxDuration = const Duration(seconds: 90),
    void Function()? onTick,
  }) : _onTick = onTick ?? _defaultTick;

  final Duration interval;
  final Duration maxDuration;
  final void Function() _onTick;

  Timer? _repeat;
  Timer? _limit;

  bool get isRunning => _repeat != null;

  void start() {
    if (_repeat != null) return;
    _onTick();
    _repeat = Timer.periodic(interval, (_) => _onTick());
    // Batas waktu mencegah alarm terus berbunyi bila pengguna mengabaikannya.
    _limit = Timer(maxDuration, stop);
  }

  void stop() {
    _repeat?.cancel();
    _limit?.cancel();
    _repeat = null;
    _limit = null;
  }

  static void _defaultTick() {
    SystemSound.play(SystemSoundType.alert);
    HapticFeedback.heavyImpact();
  }
}
