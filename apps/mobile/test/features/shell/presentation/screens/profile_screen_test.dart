import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:secpat_mobile/features/auth/domain/entities/user.dart';
import 'package:secpat_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:secpat_mobile/features/auth/presentation/bloc/auth_event.dart';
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

  testWidgets('menampilkan identitas user dan mengirim LogoutRequested',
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
        child: const MaterialApp(home: Scaffold(body: ProfileScreen())),
      ),
    );
    await tester.pump();

    expect(find.text('Guard Satu'), findsOneWidget);
    expect(find.text('guard1'), findsOneWidget);

    await tester.tap(find.text('Keluar'));
    await tester.pump();

    verify(() => authBloc.add(const LogoutRequested())).called(1);
  });
}
