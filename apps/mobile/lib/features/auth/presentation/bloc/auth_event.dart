import 'package:equatable/equatable.dart';

sealed class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

class LoginRequested extends AuthEvent {
  final String username;
  final String password;
  final bool rememberMe;

  const LoginRequested({
    required this.username,
    required this.password,
    this.rememberMe = false,
  });

  @override
  List<Object?> get props => [username, password, rememberMe];
}

class LogoutRequested extends AuthEvent {
  const LogoutRequested();
}

class OfflineTicketLoaded extends AuthEvent {
  const OfflineTicketLoaded();
}

class TokenRefreshed extends AuthEvent {
  const TokenRefreshed();
}

class AuthStateChanged extends AuthEvent {
  final bool isAuthenticated;
  final bool isOfflineMode;

  const AuthStateChanged({
    required this.isAuthenticated,
    required this.isOfflineMode,
  });

  @override
  List<Object?> get props => [isAuthenticated, isOfflineMode];
}