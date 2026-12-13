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
import 'package:secpat_mobile/features/auth/presentation/bloc/auth_state.dart';
import 'package:secpat_mobile/features/shell/presentation/screens/profile_screen.dart';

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

  testWidgets('hides the theme switch when no scope is provided',
      (tester) async {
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
}
