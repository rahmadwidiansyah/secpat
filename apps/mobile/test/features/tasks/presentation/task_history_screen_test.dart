import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:secpat_mobile/core/theme/app_theme.dart';
import 'package:secpat_mobile/features/tasks/domain/task_history.dart';
import 'package:secpat_mobile/features/tasks/presentation/screens/task_history_screen.dart';

void main() {
  // Fixed local noon so date filtering and status are deterministic (no midnight flake).
  final fixedNow = DateTime(2026, 6, 15, 12);
  final now = fixedNow.toUtc();

  ScheduleTaskEntry schedule({
    String id = 'a-1',
    String status = 'assigned',
    int completed = 0,
    int expected = 2,
    Duration startOffset = const Duration(hours: -1),
    Duration endOffset = const Duration(hours: 4),
  }) =>
      ScheduleTaskEntry(
        assignmentId: id,
        routeName: 'Rute $id',
        shiftName: 'Pagi',
        windowStartAt: now.add(startOffset),
        windowEndAt: now.add(endOffset),
        status: status,
        expectedRounds: expected,
        completedRounds: completed,
      );

  RoundHistoryEntry round({
    String id = 'ps-1',
    String status = 'completed',
    int checkpoints = 3,
    int photos = 2,
  }) =>
      RoundHistoryEntry(
        sessionId: id,
        routeName: 'Rute $id',
        startedAt: now.subtract(const Duration(hours: 2)),
        completedAt: now.subtract(const Duration(hours: 1)),
        status: status,
        checkpointCount: checkpoints,
        photoCount: photos,
      );

  Widget wrap(Widget child) => MaterialApp(
        theme: buildAppTheme(Brightness.dark),
        home: child,
      );

  testWidgets('menampilkan status jadwal dan ringkasan putaran',
      (tester) async {
    await tester.pumpWidget(wrap(
      TaskHistoryScreen(
        now: fixedNow,
        schedules: [
          schedule(id: 'aktif'),
          schedule(id: 'selesai', status: 'completed', completed: 2),
          schedule(
            id: 'terlewat',
            startOffset: const Duration(hours: -6),
            endOffset: const Duration(hours: -2),
          ),
        ],
        rounds: [round()],
        loadRoundCheckpoints: (_) async => const [],
      ),
    ));

    expect(find.text('Aktif'), findsOneWidget);
    expect(find.text('Tidak dikerjakan'), findsOneWidget);
    // Jadwal yang selesai dan putaran yang selesai sama-sama berlabel Selesai.
    expect(find.text('Selesai'), findsNWidgets(2));
    expect(find.text('2 dari 2 putaran selesai'), findsOneWidget);
    expect(find.text('3 checkpoint · 2 foto'), findsOneWidget);
  });

  testWidgets('filter tanggal menampilkan tugas hari ini, besok, dan kemarin',
      (tester) async {
    await tester.pumpWidget(wrap(
      TaskHistoryScreen(
        now: fixedNow,
        schedules: [
          schedule(
            id: 'kemarin',
            startOffset: const Duration(days: -1),
            endOffset: const Duration(days: -1, hours: 4),
          ),
          schedule(id: 'hari-ini'),
          schedule(
            id: 'besok',
            startOffset: const Duration(days: 1),
            endOffset: const Duration(days: 1, hours: 4),
          ),
        ],
        rounds: const [],
        loadRoundCheckpoints: (_) async => const [],
      ),
    ));

    expect(find.text('Rute hari-ini'), findsOneWidget);
    expect(find.text('Rute kemarin'), findsNothing);

    await tester.tap(find.text('Besok'));
    await tester.pump();

    expect(find.text('Rute besok'), findsOneWidget);
    expect(find.text('Rute hari-ini'), findsNothing);
  });

  testWidgets('mengetuk putaran membuka detail checkpoint dan foto',
      (tester) async {
    await tester.pumpWidget(wrap(
      TaskHistoryScreen(
        now: fixedNow,
        schedules: const [],
        rounds: [round()],
        loadRoundCheckpoints: (sessionId) async => [
          RoundCheckpointEntry(
            checkpointName: 'Pos Gerbang',
            checkpointCode: 'CP-1',
            occurredAt: now,
            photoPath: '/tmp/tidak-ada.jpg',
            selfiePath: '/tmp/selfie-tidak-ada.jpg',
          ),
        ],
      ),
    ));

    await tester.tap(find.text('Rute ps-1'));
    await tester.pumpAndSettle();

    expect(find.text('Detail Putaran'), findsOneWidget);
    expect(find.text('Pos Gerbang'), findsOneWidget);
    expect(find.text('CP-1'), findsOneWidget);
    expect(find.text('Foto'), findsOneWidget);
    expect(find.text('Selfie'), findsOneWidget);
  });

  testWidgets('detail kosong menampilkan pesan jujur', (tester) async {
    await tester.pumpWidget(wrap(
      TaskHistoryScreen(
        now: fixedNow,
        schedules: const [],
        rounds: [round()],
        loadRoundCheckpoints: (_) async => const [],
      ),
    ));

    await tester.tap(find.text('Rute ps-1'));
    await tester.pumpAndSettle();

    expect(
      find.text('Belum ada checkpoint tercatat pada putaran ini.'),
      findsOneWidget,
    );
  });

  testWidgets('daftar kosong menampilkan pesan jujur', (tester) async {
    await tester.pumpWidget(wrap(
      TaskHistoryScreen(
        now: fixedNow,
        schedules: const [],
        rounds: const [],
        loadRoundCheckpoints: (_) async => const [],
      ),
    ));

    expect(find.text('Tidak ada jadwal'), findsOneWidget);
    expect(find.text('Belum ada riwayat putaran'), findsOneWidget);
  });
}
