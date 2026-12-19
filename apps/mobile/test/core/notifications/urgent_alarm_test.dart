import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/core/notifications/urgent_alarm.dart';

class _FakeDriver implements UrgentAlarmDriver {
  int starts = 0;
  int stops = 0;
  Object? startError;

  @override
  Future<void> start() async {
    starts++;
    if (startError != null) throw startError!;
  }

  @override
  Future<void> stop() async {
    stops++;
  }
}

void main() {
  testWidgets('berulang tiap interval lalu berhenti saat batas waktu',
      (tester) async {
    await tester.pumpWidget(const SizedBox());

    var ticks = 0;
    final alarm = UrgentAlarm(
      interval: const Duration(seconds: 1),
      maxDuration: const Duration(seconds: 3),
      onTick: () => ticks++,
    );

    alarm.start();
    await tester.pump(const Duration(milliseconds: 2500));
    expect(ticks, 3, reason: 'tick awal + dua kali berulang');
    expect(alarm.isRunning, isTrue);

    await tester.pump(const Duration(seconds: 2));
    expect(alarm.isRunning, isFalse, reason: 'batas waktu menghentikan alarm');

    final settled = ticks;
    await tester.pump(const Duration(seconds: 5));
    expect(ticks, settled);
  });

  testWidgets('stop menghentikan pengulangan', (tester) async {
    await tester.pumpWidget(const SizedBox());

    var ticks = 0;
    final alarm = UrgentAlarm(
      interval: const Duration(seconds: 1),
      onTick: () => ticks++,
    );

    alarm.start();
    await tester.pump(const Duration(milliseconds: 1500));
    alarm.stop();
    await tester.pump(const Duration(seconds: 5));

    expect(ticks, 2);
  });

  testWidgets('alarm foreground memakai driver native lalu berhenti di batas',
      (tester) async {
    await tester.pumpWidget(const SizedBox());

    final driver = _FakeDriver();
    final alarm = UrgentAlarm(
      driver: driver,
      maxDuration: const Duration(seconds: 3),
    );

    alarm.start();
    await tester.pump();
    expect(driver.starts, 1);
    expect(alarm.isRunning, isTrue);

    await tester.pump(const Duration(seconds: 3));
    expect(alarm.isRunning, isFalse);
    expect(driver.stops, 1);

    alarm.stop();
    await tester.pump();
    expect(driver.stops, 1, reason: 'stop kedua idempoten');
  });

  testWidgets('stop memanggil driver native', (tester) async {
    await tester.pumpWidget(const SizedBox());

    final driver = _FakeDriver();
    final alarm = UrgentAlarm(driver: driver);

    alarm.start();
    await tester.pump();
    alarm.stop();
    await tester.pump();
    expect(driver.stops, 1);
  });

  testWidgets('channel native tidak tersedia jatuh ke tick berkala',
      (tester) async {
    await tester.pumpWidget(const SizedBox());

    final driver = _FakeDriver()..startError = MissingPluginException();
    var ticks = 0;
    final alarm = UrgentAlarm(
      driver: driver,
      interval: const Duration(seconds: 1),
      maxDuration: const Duration(seconds: 3),
      onTick: () => ticks++,
    );

    alarm.start();
    await tester.pump();
    expect(driver.starts, 1);
    expect(ticks, 1);
    await tester.pump(const Duration(milliseconds: 1100));
    expect(ticks, 2);

    await tester.pump(const Duration(seconds: 3));
    expect(alarm.isRunning, isFalse);
  });
}
