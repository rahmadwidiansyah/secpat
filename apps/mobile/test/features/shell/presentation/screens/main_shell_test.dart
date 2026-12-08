import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:secpat_mobile/features/auth/domain/entities/user.dart';
import 'package:secpat_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:secpat_mobile/features/auth/presentation/bloc/auth_state.dart';
import 'package:secpat_mobile/features/duty/presentation/bloc/duty_bloc.dart';
import 'package:secpat_mobile/features/duty/presentation/bloc/duty_state.dart';
import 'package:secpat_mobile/features/incident/presentation/bloc/incident_bloc.dart';
import 'package:secpat_mobile/features/incident/domain/repositories/incident_repository.dart';
import 'package:secpat_mobile/features/shell/presentation/screens/main_shell.dart';
import 'package:secpat_mobile/features/sync/presentation/bloc/sync_bloc.dart';

class _MockAuthBloc extends Mock implements AuthBloc {}

class _MockDutyBloc extends Mock implements DutyBloc {}

class _MockSyncBloc extends Mock implements SyncBloc {}

class _MockIncidentBloc extends Mock implements IncidentBloc {}

class _MockIncidentRepository extends Mock implements IncidentRepository {}

void main() {
  const user = User(
    id: 'guard-1',
    name: 'Guard Satu',
    username: 'guard1',
    role: 'guard',
    status: 'active',
  );

  late _MockAuthBloc authBloc;
  late _MockDutyBloc dutyBloc;
  late _MockSyncBloc syncBloc;
  late _MockIncidentBloc incidentBloc;
  late _MockIncidentRepository incidentRepository;

  setUp(() {
    authBloc = _MockAuthBloc();
    whenListen(
      authBloc,
      const Stream<AuthState>.empty(),
      initialState: const Authenticated(user: user),
    );

    dutyBloc = _MockDutyBloc();
    whenListen(
      dutyBloc,
      const Stream<DutyState>.empty(),
      initialState: const DutyInitial(),
    );

    syncBloc = _MockSyncBloc();
    whenListen(
      syncBloc,
      const Stream<SyncState>.empty(),
      initialState: const SyncState(),
    );

    incidentBloc = _MockIncidentBloc();
    whenListen(
      incidentBloc,
      Stream<IncidentState>.value(
        const IncidentState(status: IncidentStatus.loaded),
      ),
      initialState: const IncidentState(),
    );

    incidentRepository = _MockIncidentRepository();
    when(() => incidentRepository.getPriorities()).thenAnswer((_) async => []);
    when(() => incidentRepository.getMyIncidents(any()))
        .thenAnswer((_) async => []);
  });

  Widget wrap() {
    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>.value(value: authBloc),
        BlocProvider<DutyBloc>.value(value: dutyBloc),
        BlocProvider<SyncBloc>.value(value: syncBloc),
        BlocProvider<IncidentBloc>.value(value: incidentBloc),
      ],
      child: RepositoryProvider<IncidentRepository>.value(
        value: incidentRepository,
        child: const MaterialApp(home: MainShell()),
      ),
    );
  }

  testWidgets('menampilkan 5 tab navigasi dengan label yang benar',
      (tester) async {
    await tester.pumpWidget(wrap());
    await tester.pump();

    expect(find.text('Tugas'), findsOneWidget);
    expect(find.text('Patroli'), findsOneWidget);
    expect(find.text('Insiden'), findsOneWidget);
    expect(find.text('Inbox'), findsOneWidget);
    expect(find.text('Profil'), findsOneWidget);

    expect(find.byIcon(Icons.badge), findsOneWidget);
    expect(find.byIcon(Icons.route_outlined), findsOneWidget);
    expect(find.byIcon(Icons.report_problem_outlined), findsOneWidget);
    expect(find.byIcon(Icons.mark_email_unread_outlined), findsOneWidget);
    expect(find.byIcon(Icons.person_outline), findsOneWidget);
  });

  testWidgets('tab Profil menampilkan data user dan tombol keluar',
      (tester) async {
    await tester.pumpWidget(wrap());
    await tester.pump();

    await tester.tap(find.text('Profil'));
    await tester.pump();
    await tester.pump();

    expect(find.text('Guard Satu'), findsOneWidget);
    expect(find.text('guard1'), findsOneWidget);
    // Tile "Verifikasi Wajah" membuat tombol keluar berada di bawah fold;
    // gulir daftar profil untuk menampakkannya.
    await tester.dragUntilVisible(
      find.text('Keluar'),
      find.text('Verifikasi Wajah'),
      const Offset(0, -300),
    );
    expect(find.text('Keluar'), findsOneWidget);
  });

  testWidgets('tab Inbox menampilkan empty state insiden urgent',
      (tester) async {
    await tester.pumpWidget(wrap());
    await tester.pump();

    await tester.tap(find.text('Inbox'));
    await tester.pump();
    await tester.pump();

    expect(find.text('Tidak ada insiden urgent'), findsOneWidget);
  });
}
