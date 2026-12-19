import 'dart:async';

import 'package:flutter/services.dart';

/// Native alarm interface: plays the loud alarm loop and repeating strong
/// vibration on Android while the app is in the foreground.
abstract interface class UrgentAlarmDriver {
  Future<void> start();
  Future<void> stop();
}

class MethodChannelUrgentAlarmDriver implements UrgentAlarmDriver {
  const MethodChannelUrgentAlarmDriver({
    MethodChannel channel =
        const MethodChannel('com.tvri.security/urgent_alarm'),
  }) : _channel = channel;

  final MethodChannel _channel;

  @override
  Future<void> start() => _channel.invokeMethod<void>('start');

  @override
  Future<void> stop() => _channel.invokeMethod<void>('stop');
}

/// Repeats the loud alarm and strong vibration while an urgent incident is not
/// yet opened. Foreground alarms use Android native MediaPlayer + Vibrator via
/// [MethodChannelUrgentAlarmDriver]; if the channel is unavailable (tests or
/// other platforms) it falls back to a periodic alert tick.
class UrgentAlarm {
  UrgentAlarm({
    this.interval = const Duration(milliseconds: 1200),
    this.maxDuration = const Duration(seconds: 90),
    void Function()? onTick,
    UrgentAlarmDriver? driver,
  })  : _onTick = onTick,
        _driver = driver;

  final Duration interval;
  final Duration maxDuration;
  final void Function()? _onTick;
  final UrgentAlarmDriver? _driver;

  Timer? _repeat;
  Timer? _limit;
  bool _running = false;

  bool get isRunning => _running;

  void start() {
    if (_running) return;
    _running = true;
    // Batas waktu mencegah alarm terus berbunyi bila pengguna mengabaikannya.
    _limit = Timer(maxDuration, stop);

    // Mode tick murni untuk test/fallback pemanggil yang menyuntik onTick
    // tanpa driver.
    if (_driver == null && _onTick != null) {
      _startTicks();
      return;
    }

    final driver = _driver ?? const MethodChannelUrgentAlarmDriver();
    unawaited(_startNative(driver));
  }

  Future<void> _startNative(UrgentAlarmDriver driver) async {
    try {
      await driver.start();
      if (!_running) await _stopNative(driver);
    } catch (_) {
      if (_running) _startTicks();
    }
  }

  void _startTicks() {
    final tick = _onTick ?? _defaultTick;
    tick();
    _repeat?.cancel();
    _repeat = Timer.periodic(interval, (_) {
      if (_running) tick();
    });
  }

  void stop() {
    if (!_running) return;
    _running = false;
    _repeat?.cancel();
    _repeat = null;
    _limit?.cancel();
    _limit = null;

    if (_driver != null || _onTick == null) {
      final driver = _driver ?? const MethodChannelUrgentAlarmDriver();
      unawaited(_stopNative(driver));
    }
  }

  Future<void> _stopNative(UrgentAlarmDriver driver) async {
    try {
      await driver.stop();
    } catch (_) {
      // Channel native tidak tersedia: tidak ada yang perlu dihentikan.
    }
  }

  static void _defaultTick() {
    SystemSound.play(SystemSoundType.alert);
    HapticFeedback.heavyImpact();
  }
}
