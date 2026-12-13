import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:secpat_mobile/core/theme/app_theme.dart';
import 'package:secpat_mobile/core/theme/theme_mode_scope.dart';
import 'package:secpat_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:secpat_mobile/features/auth/presentation/bloc/auth_event.dart';
import 'package:secpat_mobile/features/auth/presentation/bloc/auth_state.dart';
import 'package:secpat_mobile/features/settings/presentation/screens/settings_screen.dart';

class _MockAuthBloc extends Mock implements AuthBloc {}

void main() {
  late _MockAuthBloc authBloc;

  setUp(() {
    authBloc = _MockAuthBloc();
    whenListen(
      authBloc,
      const Stream<AuthState>.empty(),
      initialState: const Unauthenticated(),
    );
  });

  Widget harness({ThemeMode mode = ThemeMode.dark, ValueChanged<ThemeMode>? onChanged}) =>
      BlocProvider<AuthBloc>.value(
        value: authBloc,
        child: MaterialApp(
          theme: mode == ThemeMode.dark
              ? buildAppTheme(Brightness.dark)
              : buildAppTheme(Brightness.light),
          home: ThemeModeScope(
            themeMode: mode,
            onChanged: onChanged ?? (_) {},
            child: const SettingsScreen(),
          ),
        ),
      );

  testWidgets('pengaturan mengganti tema dan menjelaskan mode offline',
      (tester) async {
    ThemeMode? changed;
    await tester.pumpWidget(harness(onChanged: (mode) => changed = mode));

    expect(find.text('Mode gelap'), findsOneWidget);
    expect(find.textContaining('tetap tersimpan di perangkat'), findsOneWidget);
    expect(find.text('Keluar'), findsOneWidget);

    await tester.tap(find.byType(Switch));
    await tester.pump();
    expect(changed, ThemeMode.light);
  });

  testWidgets('tombol keluar mengirim LogoutRequested', (tester) async {
    await tester.pumpWidget(harness());

    await tester.tap(find.text('Keluar'));
    await tester.pump();

    verify(() => authBloc.add(const LogoutRequested())).called(1);
  });
}
