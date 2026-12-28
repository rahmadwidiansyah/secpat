import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:secpat_mobile/core/theme/app_theme.dart';
import 'package:secpat_mobile/core/theme/theme_mode_scope.dart';
import 'package:secpat_mobile/core/widgets/primitives.dart';
import 'package:secpat_mobile/features/auth/domain/entities/user.dart';
import 'package:secpat_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:secpat_mobile/features/auth/presentation/bloc/auth_event.dart';
import 'package:secpat_mobile/features/auth/presentation/bloc/auth_state.dart';
import 'package:secpat_mobile/features/shell/presentation/screens/profile_screen.dart';
import 'package:secpat_mobile/features/update/data/update_service.dart';
import 'package:secpat_mobile/features/update/domain/update_check_result.dart';

import '../../../update/update_test_support.dart';

class _MockAuthBloc extends Mock implements AuthBloc {}

void main() {
  const user = User(
    id: 'guard-1',
    name: 'Guard Satu',
    username: 'guard1',
    role: 'guard',
    status: 'active',
  );

  testWidgets('the dark-mode switch overrides the app theme', (tester) async {
    final authBloc = _MockAuthBloc();
    whenListen(
      authBloc,
      const Stream<AuthState>.empty(),
      initialState: const Authenticated(user: user),
    );
    ThemeMode? changed;

    await tester.pumpWidget(
      BlocProvider<AuthBloc>.value(
        value: authBloc,
        child: ThemeModeScope(
          themeMode: ThemeMode.system,
          onChanged: (mode) => changed = mode,
          child: MaterialApp(
            theme: buildAppTheme(Brightness.light),
            home: const Scaffold(body: ProfileScreen()),
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.byType(GlassSwitch));
    expect(changed, ThemeMode.dark);
  });

  testWidgets('hides the theme switch when no scope is provided', (
    tester,
  ) async {
    final authBloc = _MockAuthBloc();
    whenListen(
      authBloc,
      const Stream<AuthState>.empty(),
      initialState: const Authenticated(user: user),
    );

    await tester.pumpWidget(
      BlocProvider<AuthBloc>.value(
        value: authBloc,
        child: MaterialApp(
          theme: buildAppTheme(Brightness.light),
          home: const Scaffold(body: ProfileScreen()),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(GlassSwitch), findsNothing);
  });

  testWidgets('role guard ditampilkan sebagai Security', (tester) async {
    final authBloc = _MockAuthBloc();
    whenListen(
      authBloc,
      const Stream<AuthState>.empty(),
      initialState: const Authenticated(
        user: User(
          id: 'guard-2',
          name: 'Security Satu',
          username: 'security1',
          role: 'guard',
          status: 'active',
        ),
      ),
    );

    await tester.pumpWidget(
      BlocProvider<AuthBloc>.value(
        value: authBloc,
        child: MaterialApp(
          theme: buildAppTheme(Brightness.light),
          home: const Scaffold(body: ProfileScreen()),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Security'), findsOneWidget);
    expect(find.text('Satpam'), findsNothing);
  });

  testWidgets('role supervisor ditampilkan sebagai Admin', (tester) async {
    final authBloc = _MockAuthBloc();
    whenListen(
      authBloc,
      const Stream<AuthState>.empty(),
      initialState: const Authenticated(
        user: User(
          id: 'admin-1',
          name: 'Admin Satu',
          username: 'admin1',
          role: 'supervisor',
          status: 'active',
        ),
      ),
    );

    await tester.pumpWidget(
      BlocProvider<AuthBloc>.value(
        value: authBloc,
        child: MaterialApp(
          theme: buildAppTheme(Brightness.light),
          home: const Scaffold(body: ProfileScreen()),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Admin'), findsOneWidget);
    expect(find.text('Supervisor'), findsNothing);
  });

  testWidgets(
    'manual update check reports up to date and shows runtime version',
    (tester) async {
      final authBloc = _MockAuthBloc();
      whenListen(
        authBloc,
        const Stream<AuthState>.empty(),
        initialState: const Authenticated(user: user),
      );
      final gateway = FakeUpdateGateway()
        ..checkResult = UpToDate(
          latest: testUpdateInfo(version: '0.2.2', versionCode: 2002),
        );

      await tester.pumpWidget(
        RepositoryProvider<UpdateGateway>.value(
          value: gateway,
          child: BlocProvider<AuthBloc>.value(
            value: authBloc,
            child: MaterialApp(
              theme: buildAppTheme(Brightness.light),
              home: const Scaffold(body: ProfileScreen()),
            ),
          ),
        ),
      );
      await tester.pump();

      await tester.scrollUntilVisible(
        find.text('Cek Pembaruan'),
        120,
        scrollable: find.byType(Scrollable),
      );
      expect(find.text('Cek Pembaruan'), findsOneWidget);
      expect(find.text('Versi 0.2.2 • ketuk untuk memeriksa'), findsOneWidget);

      await tester.tap(find.text('Cek Pembaruan'));
      await tester.pumpAndSettle();

      expect(gateway.checkCalls, 1);
      expect(gateway.lastForce, isTrue);
      expect(
        find.text('Aplikasi sudah versi terbaru (0.2.2).'),
        findsOneWidget,
      );
    },
  );

  testWidgets('manual update check opens update dialog when update exists', (
    tester,
  ) async {
    final authBloc = _MockAuthBloc();
    whenListen(
      authBloc,
      const Stream<AuthState>.empty(),
      initialState: const Authenticated(user: user),
    );
    final gateway = FakeUpdateGateway()
      ..checkResult = UpdateAvailable(info: testUpdateInfo(), fromCache: false);

    await tester.pumpWidget(
      RepositoryProvider<UpdateGateway>.value(
        value: gateway,
        child: BlocProvider<AuthBloc>.value(
          value: authBloc,
          child: MaterialApp(
            theme: buildAppTheme(Brightness.light),
            home: const Scaffold(body: ProfileScreen()),
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.scrollUntilVisible(
      find.text('Cek Pembaruan'),
      120,
      scrollable: find.byType(Scrollable),
    );
    await tester.tap(find.text('Cek Pembaruan'));
    await tester.pumpAndSettle();

    expect(find.text('Pembaruan Tersedia'), findsOneWidget);
    expect(find.text('Unduh Pembaruan'), findsOneWidget);
  });

  testWidgets('manual update check shows failure message', (tester) async {
    final authBloc = _MockAuthBloc();
    whenListen(
      authBloc,
      const Stream<AuthState>.empty(),
      initialState: const Authenticated(user: user),
    );
    final gateway = FakeUpdateGateway()
      ..checkResult = const UpdateCheckFailed(
        message: 'Tidak dapat terhubung ke server pembaruan.',
      );

    await tester.pumpWidget(
      RepositoryProvider<UpdateGateway>.value(
        value: gateway,
        child: BlocProvider<AuthBloc>.value(
          value: authBloc,
          child: MaterialApp(
            theme: buildAppTheme(Brightness.light),
            home: const Scaffold(body: ProfileScreen()),
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.scrollUntilVisible(
      find.text('Cek Pembaruan'),
      120,
      scrollable: find.byType(Scrollable),
    );
    await tester.tap(find.text('Cek Pembaruan'));
    await tester.pumpAndSettle();

    expect(
      find.text('Tidak dapat terhubung ke server pembaruan.'),
      findsOneWidget,
    );
  });

  testWidgets('tombol keluar tetap terlihat dan berfungsi di layar pendek', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final authBloc = _MockAuthBloc();
    whenListen(
      authBloc,
      const Stream<AuthState>.empty(),
      initialState: const Authenticated(user: user),
    );

    await tester.pumpWidget(
      BlocProvider<AuthBloc>.value(
        value: authBloc,
        child: MaterialApp(
          theme: buildAppTheme(Brightness.dark),
          home: const ProfileScreen(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Keluar').hitTestable(), findsOneWidget);
    await tester.tap(find.text('Keluar'));
    verify(() => authBloc.add(const LogoutRequested())).called(1);
  });
}
