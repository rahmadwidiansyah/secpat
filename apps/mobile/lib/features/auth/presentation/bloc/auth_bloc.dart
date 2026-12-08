import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:secpat_mobile/features/auth/domain/entities/auth_result.dart';
import 'package:secpat_mobile/features/auth/domain/entities/offline_ticket.dart';
import 'package:secpat_mobile/features/auth/domain/usecases/get_current_user_usecase.dart';
import 'package:secpat_mobile/features/auth/domain/usecases/get_offline_ticket_usecase.dart';
import 'package:secpat_mobile/features/auth/domain/usecases/login_usecase.dart';
import 'package:secpat_mobile/features/auth/domain/usecases/logout_usecase.dart';
import 'package:secpat_mobile/features/auth/domain/usecases/refresh_token_usecase.dart';
import 'auth_event.dart';
import 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final LoginUseCase _loginUseCase;
  final LogoutUseCase _logoutUseCase;
  final GetOfflineTicketUseCase _getOfflineTicketUseCase;
  final GetCurrentUserUseCase _getCurrentUserUseCase;
  final RefreshTokenUseCase _refreshTokenUseCase;

  AuthBloc({
    required LoginUseCase loginUseCase,
    required LogoutUseCase logoutUseCase,
    required GetOfflineTicketUseCase getOfflineTicketUseCase,
    required GetCurrentUserUseCase getCurrentUserUseCase,
    required RefreshTokenUseCase refreshTokenUseCase,
  })  : _loginUseCase = loginUseCase,
        _logoutUseCase = logoutUseCase,
        _getOfflineTicketUseCase = getOfflineTicketUseCase,
        _getCurrentUserUseCase = getCurrentUserUseCase,
        _refreshTokenUseCase = refreshTokenUseCase,
        super(const Unauthenticated()) {
    on<LoginRequested>(_onLoginRequested);
    on<LogoutRequested>(_onLogoutRequested);
    on<OfflineTicketLoaded>(_onOfflineTicketLoaded);
    on<TokenRefreshed>(_onTokenRefreshed);
    on<AuthStateChanged>(_onAuthStateChanged);
  }

  Future<void> _onLoginRequested(
    LoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const Authenticating());

    final result = await _loginUseCase(
      event.username,
      event.password,
      rememberMe: event.rememberMe,
    );

    switch (result) {
      case AuthenticatedResult():
        emit(Authenticated(user: result.user, isOfflineMode: false));
      case FailureResult():
        emit(Unauthenticated(errorMessage: result.message));
    }
  }

  Future<void> _onLogoutRequested(
    LogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    await _logoutUseCase();
    emit(const Unauthenticated());
  }

  Future<void> _onOfflineTicketLoaded(
    OfflineTicketLoaded event,
    Emitter<AuthState> emit,
  ) async {
    final result = await _getOfflineTicketUseCase();

    switch (result) {
      case ValidOfflineTicket():
        final user = await _getCurrentUserUseCase();
        if (user == null) {
          emit(const Unauthenticated());
        } else {
          emit(Authenticated(user: user, isOfflineMode: true));
        }
      case ExpiredOfflineTicket():
      case NoOfflineTicket():
        emit(const Unauthenticated());
    }
  }

  Future<void> _onTokenRefreshed(
    TokenRefreshed event,
    Emitter<AuthState> emit,
  ) async {
    final refreshed = await _refreshTokenUseCase();
    if (!refreshed) return;

    final user = await _getCurrentUserUseCase();
    if (user == null) return;

    emit(Authenticated(user: user, isOfflineMode: false));
  }

  Future<void> _onAuthStateChanged(
    AuthStateChanged event,
    Emitter<AuthState> emit,
  ) async {
    if (!event.isAuthenticated) {
      emit(const Unauthenticated());
    }
  }
}