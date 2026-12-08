import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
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

class MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  late AuthBloc authBloc;
  late MockAuthRepository mockAuthRepository;

  setUp(() {
    mockAuthRepository = MockAuthRepository();
    authBloc = AuthBloc(
      loginUseCase: LoginUseCase(mockAuthRepository),
      logoutUseCase: LogoutUseCase(mockAuthRepository),
      getOfflineTicketUseCase: GetOfflineTicketUseCase(mockAuthRepository),
      getCurrentUserUseCase: GetCurrentUserUseCase(mockAuthRepository),
      refreshTokenUseCase: RefreshTokenUseCase(mockAuthRepository),
    );
  });

  tearDown(() {
    authBloc.close();
  });

  group('AuthBloc', () {
    const testUser = User(
      id: 'user-1',
      name: 'Test Guard',
      username: 'guard1',
      role: 'guard',
      status: 'active',
    );

    blocTest<AuthBloc, AuthState>(
      'emits [Authenticating, Authenticated] on successful login',
      build: () {
        when(() => mockAuthRepository.login(
              'guard1',
              'password123',
              rememberMe: false,
            )).thenAnswer((_) async => AuthenticatedResult(testUser, 'token-123', DateTime.now().add(const Duration(hours: 24))));
        return authBloc;
      },
      act: (bloc) => bloc.add(LoginRequested(username: 'guard1', password: 'password123', rememberMe: false)),
      expect: () => [
        isA<Authenticating>(),
        isA<Authenticated>().having((s) => s.user.id, 'user.id', 'user-1'),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'emits [Authenticating, Unauthenticated] on failed login',
      build: () {
        when(() => mockAuthRepository.login(
              'guard1',
              'wrong',
              rememberMe: false,
            )).thenAnswer((_) async => FailureResult('Invalid credentials'));
        return authBloc;
      },
      act: (bloc) => bloc.add(LoginRequested(username: 'guard1', password: 'wrong', rememberMe: false)),
      expect: () => [
        isA<Authenticating>(),
        isA<Unauthenticated>().having((s) => s.errorMessage, 'errorMessage', 'Invalid credentials'),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'emits Unauthenticated on logout',
      build: () {
        when(() => mockAuthRepository.logout()).thenAnswer((_) async => true);
        return authBloc;
      },
      act: (bloc) => bloc.add(LogoutRequested()),
      expect: () => [isA<Unauthenticated>()],
    );

    blocTest<AuthBloc, AuthState>(
      'loads offline ticket from secure storage when no network',
      build: () {
        when(() => mockAuthRepository.getOfflineTicket())
            .thenAnswer((_) async => ValidOfflineTicket('offline-ticket-123', DateTime.now().add(const Duration(hours: 12))));
        when(() => mockAuthRepository.getCurrentUser())
            .thenAnswer((_) async => testUser);
        return authBloc;
      },
      act: (bloc) => bloc.add(OfflineTicketLoaded()),
      expect: () => [
        isA<Authenticated>()
            .having((s) => s.user.id, 'user.id', 'user-1')
            .having((s) => s.isOfflineMode, 'isOfflineMode', true),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'emits Authenticated (online) when TokenRefreshed succeeds',
      build: () {
        when(() => mockAuthRepository.refreshToken())
            .thenAnswer((_) async => true);
        when(() => mockAuthRepository.getCurrentUser())
            .thenAnswer((_) async => testUser);
        return authBloc;
      },
      act: (bloc) => bloc.add(TokenRefreshed()),
      expect: () => [
        isA<Authenticated>()
            .having((s) => s.user, 'user', testUser)
            .having((s) => s.isOfflineMode, 'isOfflineMode', false),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'keeps current state when TokenRefreshed cannot reach the server',
      build: () {
        when(() => mockAuthRepository.refreshToken())
            .thenAnswer((_) async => false);
        return authBloc;
      },
      act: (bloc) => bloc.add(TokenRefreshed()),
      expect: () => <AuthState>[],
    );

    blocTest<AuthBloc, AuthState>(
      'rejects a valid offline ticket when the cached user is missing',
      build: () {
        when(() => mockAuthRepository.getOfflineTicket())
            .thenAnswer((_) async => ValidOfflineTicket('offline-ticket-123', DateTime.now().add(const Duration(hours: 12))));
        when(() => mockAuthRepository.getCurrentUser())
            .thenAnswer((_) async => null);
        return authBloc;
      },
      act: (bloc) => bloc.add(OfflineTicketLoaded()),
      expect: () => [isA<Unauthenticated>()],
    );

    blocTest<AuthBloc, AuthState>(
      'rejects expired offline ticket',
      build: () {
        when(() => mockAuthRepository.getOfflineTicket())
            .thenAnswer((_) async => const ExpiredOfflineTicket());
        return authBloc;
      },
      act: (bloc) => bloc.add(OfflineTicketLoaded()),
      expect: () => [isA<Unauthenticated>()],
    );
  });
}