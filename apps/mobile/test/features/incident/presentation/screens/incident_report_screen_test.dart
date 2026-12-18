import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'dart:io';

import 'package:secpat_mobile/features/auth/domain/entities/user.dart';
import 'package:secpat_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:secpat_mobile/features/auth/presentation/bloc/auth_state.dart';
import 'package:secpat_mobile/features/incident/domain/entities/incident.dart';
import 'package:secpat_mobile/features/incident/domain/repositories/incident_repository.dart';
import 'package:secpat_mobile/features/incident/presentation/screens/incident_report_screen.dart';

class _MockAuthBloc extends Mock implements AuthBloc {}

class _MockIncidentRepository extends Mock implements IncidentRepository {}

Incident _makeIncident(String id, String title, String status) {
  return Incident(
    id: id,
    title: title,
    description: 'Deskripsi $title',
    status: status,
    priorityId: 'priority-urgent',
    reporterUserId: 'guard-1',
    reportedAtDevice: DateTime.utc(2026, 12, 8, 9),
    occurredAtDevice: DateTime.utc(2026, 12, 8, 9),
    idempotencyKey: id,
  );
}

void main() {
  const user = User(
    id: 'guard-1',
    name: 'Guard Satu',
    username: 'guard1',
    role: 'guard',
    status: 'active',
  );

  late _MockAuthBloc authBloc;
  late _MockIncidentRepository repository;

  setUpAll(() {
    registerFallbackValue(
      CreateIncidentParams(
        title: 'fallback',
        description: 'fallback',
        priorityId: 'priority-urgent',
        occurredAtDevice: DateTime.utc(2026, 12, 8),
      ),
    );
  });

  setUp(() {
    authBloc = _MockAuthBloc();
    whenListen(
      authBloc,
      const Stream<AuthState>.empty(),
      initialState: const Authenticated(user: user),
    );

    repository = _MockIncidentRepository();
    when(() => repository.getIncidentHistory(
          userId: any(named: 'userId'),
          from: null,
          to: null,
        )).thenAnswer((_) async => []);
    when(() => repository.getPriorities()).thenAnswer((_) async => [
          IncidentPriority(
            id: 'priority-urgent',
            code: 'urgent',
            name: 'Urgent',
            color: '#FF0000',
            sortOrder: 1,
            createdAt: DateTime.utc(2026, 12, 1),
          ),
          IncidentPriority(
            id: 'priority-normal',
            code: 'normal',
            name: 'Normal',
            color: '#00AA00',
            sortOrder: 2,
            createdAt: DateTime.utc(2026, 12, 1),
          ),
        ]);
    when(() => repository.createIncident(any())).thenAnswer(
      (_) async => _makeIncident('inc-new', 'Lampu mati', 'submitted'),
    );
  });

  Widget wrap() {
    return BlocProvider<AuthBloc>.value(
      value: authBloc,
      child: RepositoryProvider<IncidentRepository>.value(
        value: repository,
        child: MaterialApp(
          home: Scaffold(
            body: IncidentReportScreen(captureLocation: () async => null),
          ),
        ),
      ),
    );
  }

  testWidgets('submit laporan memanggil createIncident dengan data form',
      (tester) async {
    await tester.pumpWidget(wrap());
    await tester.pump();
    await tester.pump();

    await tester.tap(find.text('Buat Laporan'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    expect(fields, findsNWidgets(2));
    await tester.enterText(fields.at(0), 'Lampu mati');
    await tester.enterText(fields.at(1), 'Lampu koridor mati sejak pagi');

    await tester.ensureVisible(find.text('Simpan Laporan'));
    await tester.pump();
    await tester.tap(find.text('Simpan Laporan'));
    await tester.pump();
    await tester.pump();

    final captured = verify(
      () => repository.createIncident(captureAny()),
    ).captured;
    expect(captured, hasLength(1));
    final params = captured.single as CreateIncidentParams;
    expect(params.title, 'Lampu mati');
    expect(params.description, 'Lampu koridor mati sejak pagi');
    expect(params.priorityId, 'priority-urgent');
    expect(params.reporterUserId, 'guard-1');

    expect(
      find.text('Laporan tersimpan lokal, akan tersinkron saat online'),
      findsOneWidget,
    );
  });

  testWidgets('validasi: laporan kosong tidak dikirim', (tester) async {
    await tester.pumpWidget(wrap());
    await tester.pump();
    await tester.pump();

    await tester.tap(find.text('Buat Laporan'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Simpan Laporan'));
    await tester.pump();
    await tester.tap(find.text('Simpan Laporan'));
    await tester.pump();

    expect(find.text('Judul wajib diisi'), findsOneWidget);
    expect(find.text('Deskripsi wajib diisi'), findsOneWidget);
    verifyNever(() => repository.createIncident(any()));
  });

  testWidgets('menampilkan riwayat laporan lokal user', (tester) async {
    when(() => repository.getIncidentHistory(
          userId: 'guard-1',
          from: null,
          to: null,
        )).thenAnswer(
      (_) async => [_makeIncident('inc-1', 'Pintu rusak', 'submitted')],
    );

    await tester.pumpWidget(wrap());
    await tester.pump();
    await tester.pump();
    await tester.pump();

    await tester.scrollUntilVisible(
      find.text('RIWAYAT LAPORAN'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('RIWAYAT LAPORAN'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Pintu rusak'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Pintu rusak'), findsOneWidget);
  });

  test('lokasi dicoba untuk laporan tanpa foto', () {
    final source = File(
      'lib/features/incident/presentation/screens/incident_report_screen.dart',
    ).readAsStringSync();

    expect(source, contains('widget.captureLocation?.call() ?? _captureLocation()'));
    expect(source, isNot(contains('_photos.isEmpty ? null')));
  });
}
