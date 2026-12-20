import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:secpat_mobile/app.dart';
import 'package:secpat_mobile/core/database/app_database.dart' show AppDatabase;
import 'package:secpat_mobile/core/security/secure_storage.dart';
import 'package:secpat_mobile/features/auth/domain/entities/auth_result.dart';
import 'package:secpat_mobile/features/auth/domain/entities/offline_ticket.dart';
import 'package:secpat_mobile/features/auth/domain/entities/user.dart';
import 'package:secpat_mobile/features/auth/domain/repositories/auth_repository.dart';
import 'package:secpat_mobile/features/auth/domain/usecases/get_current_user_usecase.dart';
import 'package:secpat_mobile/features/auth/domain/usecases/get_offline_ticket_usecase.dart';
import 'package:secpat_mobile/features/auth/domain/usecases/login_usecase.dart';
import 'package:secpat_mobile/features/auth/domain/usecases/logout_usecase.dart';
import 'package:secpat_mobile/features/auth/domain/usecases/refresh_token_usecase.dart';
import 'package:secpat_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:secpat_mobile/features/auth/presentation/bloc/auth_event.dart';
import 'package:secpat_mobile/features/auth/presentation/bloc/auth_state.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

class _InMemorySecureStorage implements SecureStorage {
  final Map<String, String> _values = {};

  @override
  Future<void> clearAuth() async => _values.clear();

  @override
  Future<String?> getAuthToken() async => _values['auth_token'];

  @override
  Future<String?> getCsrfToken() async => _values['csrf_token'];

  @override
  Future<String?> getCachedUserJson() async => _values['cached_user'];

  @override
  Future<String> getOrCreateDeviceUuid() async {
    return _values.putIfAbsent('device_uuid', () => 'test-device-uuid');
  }

  @override
  Future<String?> getServerDeviceId() async => _values['server_device_id'];

  @override
  Future<void> setServerDeviceId(String id) async {
    _values['server_device_id'] = id;
  }

  @override
  Future<void> setCachedUserJson(String json) async {
    _values['cached_user'] = json;
  }

  @override
  Future<String?> getEncryptionKey() async => _values['sqlcipher_encryption_key'];

  @override
  Future<String?> getOfflineTicket() async => _values['offline_ticket'];

  @override
  Future<DateTime?> getOfflineTicketExpiry() async {
    final value = _values['offline_ticket_expiry'];
    return value == null ? null : DateTime.tryParse(value);
  }

  @override
  Future<void> clearOfflineTicket() async {
    _values.remove('offline_ticket');
    _values.remove('offline_ticket_expiry');
  }

  @override
  Future<void> setAuthToken(String token, DateTime expiry) async {
    _values['auth_token'] = token;
  }

  @override
  Future<void> setCsrfToken(String token) async {
    _values['csrf_token'] = token;
  }

  @override
  Future<void> setEncryptionKey(String key) async {
    _values['sqlcipher_encryption_key'] = key;
  }

  @override
  Future<void> setOfflineTicket(String ticket, DateTime expiry) async {
    _values['offline_ticket'] = ticket;
  }
}

void main() {
  late _MockAuthRepository repository;
  late AuthBloc authBloc;

  setUp(() {
    repository = _MockAuthRepository();
    authBloc = AuthBloc(
      loginUseCase: LoginUseCase(repository),
      logoutUseCase: LogoutUseCase(repository),
      getOfflineTicketUseCase: GetOfflineTicketUseCase(repository),
      getCurrentUserUseCase: GetCurrentUserUseCase(repository),
      refreshTokenUseCase: RefreshTokenUseCase(repository),
    );
  });

  tearDown(() async {
    await authBloc.close();
  });

  const user = User(
    id: 'user-1',
    name: 'Test Guard',
    username: 'guard1',
    role: 'guard',
    status: 'active',
  );

  testWidgets('AuthGate shows LoginScreen while unauthenticated', (tester) async {
    when(() => repository.getOfflineTicket())
        .thenAnswer((_) async => const NoOfflineTicket());
    await tester.pumpWidget(
      BlocProvider<AuthBloc>.value(
        value: authBloc,
        child: const MaterialApp(home: AuthGate()),
      ),
    );

    authBloc.add(const OfflineTicketLoaded());
    await tester.runAsync(() async {
      await authBloc.stream.firstWhere((state) => state is Unauthenticated);
    });
    await tester.pump();

    expect(find.text('Aplikasi Patroli Keamanan'), findsOneWidget);
  });

  testWidgets('AuthGate shows the authenticated surface after login',
      (tester) async {
    when(() => repository.login(any(), any())).thenAnswer(
      (_) async => AuthenticatedResult(
        user,
        'token-123',
        DateTime.now().add(const Duration(hours: 24)),
      ),
    );

    await tester.pumpWidget(
      BlocProvider<AuthBloc>.value(
        value: authBloc,
        child: MaterialApp(
          home: AuthGate(
            authenticatedBuilder: (_) => const Text('SHELL'),
          ),
        ),
      ),
    );

    authBloc.add(
      const LoginRequested(username: 'guard1', password: 'password123'),
    );
    await tester.pump();
    await tester.runAsync(() async {
      if (authBloc.state is! Authenticated) {
        await authBloc.stream.firstWhere((state) => state is Authenticated);
      }
    });
    await tester.pumpAndSettle();

    expect(authBloc.state, isA<Authenticated>());
    expect(find.text('SHELL'), findsOneWidget);
  });

  testWidgets('SecPatApp restores an unexpired offline ticket on start',
      (tester) async {
    final database = AppDatabase.forTesting();
    addTearDown(database.close);
    final secureStorage = _InMemorySecureStorage();
    secureStorage._values['offline_ticket'] = 'cached-token';
    secureStorage._values['offline_ticket_expiry'] =
        DateTime.now().add(const Duration(hours: 12)).toIso8601String();
    secureStorage._values['cached_user'] = jsonEncode({
      'id': 'user-1',
      'name': 'Test Guard',
      'username': 'guard1',
      'email': null,
      'phone': null,
      'role': 'guard',
      'status': 'active',
    });

    await tester.pumpWidget(
      SecPatApp(
        database: database,
        secureStorage: secureStorage,
        autoSync: false,
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Aplikasi Patroli Keamanan'), findsNothing);
    expect(find.text('Peta'), findsOneWidget);
    expect(find.text('Tugas'), findsOneWidget);

    // Unmount the shell and let drift's stream-cancel timers drain before the
    // test's pending-timer invariant runs.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('SecPatApp rejects an expired offline ticket on start',
      (tester) async {
    final database = AppDatabase.forTesting();
    addTearDown(database.close);
    final secureStorage = _InMemorySecureStorage();
    secureStorage._values['offline_ticket'] = 'cached-token';
    secureStorage._values['offline_ticket_expiry'] =
        DateTime.now().subtract(const Duration(hours: 1)).toIso8601String();
    secureStorage._values['cached_user'] = jsonEncode({
      'id': 'user-1',
      'name': 'Test Guard',
      'username': 'guard1',
      'role': 'guard',
      'status': 'active',
    });

    await tester.pumpWidget(
      SecPatApp(database: database, secureStorage: secureStorage),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Aplikasi Patroli Keamanan'), findsOneWidget);
  });

  testWidgets('SecPatApp shows a notice when the local database was reset',
      (tester) async {
    final database = AppDatabase.forTesting();
    addTearDown(database.close);

    await tester.pumpWidget(
      SecPatApp(
        database: database,
        secureStorage: _InMemorySecureStorage(),
        autoSync: false,
        startupNotice: 'Database lokal telah diatur ulang.',
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Database lokal telah diatur ulang.'), findsOneWidget);

    await tester.tap(find.text('Mengerti'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Database lokal telah diatur ulang.'), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('SecPatApp boots into the login screen without plugin crashes',
      (tester) async {
    final database = AppDatabase.forTesting();
    addTearDown(database.close);

    await tester.pumpWidget(
      SecPatApp(
        database: database,
        secureStorage: _InMemorySecureStorage(),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Aplikasi Patroli Keamanan'), findsOneWidget);
  });
}
