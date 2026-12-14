import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/core/notifications/urgent_alarm.dart';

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
}
