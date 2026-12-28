import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/core/theme/app_theme.dart';
import 'package:secpat_mobile/features/shell/presentation/widgets/identity_header.dart';

Widget wrap(Widget child) => MaterialApp(
      theme: buildAppTheme(Brightness.dark),
      home: Scaffold(body: child),
    );

IdentityHeader header({
  required bool presenceOnline,
  String? dutyStatusLabel,
  String? patrolStatusLabel,
  String? checkpointLabel = '2/4',
  int urgentCount = 0,
  VoidCallback? onUrgentTap,
}) =>
    IdentityHeader(
      name: 'Budi',
      role: 'guard',
      presenceOnline: presenceOnline,
      dutyStatusLabel: dutyStatusLabel,
      patrolStatusLabel: patrolStatusLabel,
      checkpointLabel: checkpointLabel,
      urgentCount: urgentCount,
      onUrgentTap: onUrgentTap,
      onOpenDrawer: () {},
      onSyncTap: () {},
    );

void main() {
  testWidgets('online tanpa duty hanya menampilkan presence', (tester) async {
    await tester.pumpWidget(wrap(header(presenceOnline: true)));

    expect(find.text('Online'), findsOneWidget);
    expect(find.text('Sedang bertugas'), findsNothing);
    expect(find.text('Belum mulai tugas'), findsNothing);
  });

  testWidgets('baris checkpoint tidak tampil saat tidak ada patroli', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(header(presenceOnline: true, checkpointLabel: null)),
    );

    expect(find.byIcon(Icons.route_outlined), findsNothing);
    expect(find.text('2/4'), findsNothing);
  });

  testWidgets('duty aktif tetap terlihat saat presence offline', (tester) async {
    await tester.pumpWidget(
      wrap(header(presenceOnline: false, dutyStatusLabel: 'Sedang bertugas')),
    );

    expect(find.text('Offline'), findsOneWidget);
    expect(find.text('Sedang bertugas'), findsOneWidget);
  });

  testWidgets('patroli berjalan ditampilkan terpisah', (tester) async {
    await tester.pumpWidget(
      wrap(
        header(
          presenceOnline: true,
          dutyStatusLabel: 'Sedang bertugas',
          patrolStatusLabel: 'Sedang patroli',
        ),
      ),
    );

    expect(find.text('Online'), findsOneWidget);
    expect(find.text('Sedang bertugas'), findsOneWidget);
    expect(find.text('Sedang patroli'), findsOneWidget);
  });

  testWidgets('pendingServer tidak dikarang sebagai duty aktif atau belum mulai',
      (tester) async {
    await tester.pumpWidget(wrap(header(presenceOnline: true)));

    expect(find.text('Online'), findsOneWidget);
    expect(find.text('Sedang bertugas'), findsNothing);
    expect(find.text('Belum mulai tugas'), findsNothing);
  });

  testWidgets('role guard ditampilkan sebagai Security', (tester) async {
    await tester.pumpWidget(wrap(header(presenceOnline: true)));

    expect(find.text('Security'), findsOneWidget);
    expect(find.text('guard'), findsNothing);
  });

  testWidgets('badge darurat dapat diketuk untuk membuka filter darurat', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      wrap(
        header(
          presenceOnline: true,
          urgentCount: 2,
          onUrgentTap: () => taps++,
        ),
      ),
    );

    expect(find.text('2'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('header-urgent-badge')));
    expect(taps, 1);
  });

  testWidgets('role supervisor ditampilkan sebagai Admin', (tester) async {
    await tester.pumpWidget(
      wrap(
        IdentityHeader(
          name: 'Admin Satu',
          role: 'supervisor',
          presenceOnline: true,
          checkpointLabel: '0/0',
          urgentCount: 0,
          onOpenDrawer: () {},
          onSyncTap: () {},
        ),
      ),
    );

    expect(find.text('Admin'), findsOneWidget);
    expect(find.text('supervisor'), findsNothing);
  });
}
