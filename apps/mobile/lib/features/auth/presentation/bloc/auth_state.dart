import 'package:equatable/equatable.dart';
import 'package:secpat_mobile/features/auth/domain/entities/user.dart';

sealed class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

class Unauthenticated extends AuthState {
  final String? errorMessage;

  const Unauthenticated({this.errorMessage});

  @override
  List<Object?> get props => [errorMessage];
}

/// Startup state while the cached session/offline ticket is being checked.
/// The login form must not flash before this resolves.
class AuthChecking extends AuthState {
  const AuthChecking();
}

class Authenticating extends AuthState {
  const Authenticating();
}

class Authenticated extends AuthState {
  final User user;
  final bool isOfflineMode;

  const Authenticated({
    required this.user,
    this.isOfflineMode = false,
  });

  @override
  List<Object?> get props => [user, isOfflineMode];
}

class AuthError extends AuthState {
  final String message;

  const AuthError(this.message);

  @override
  List<Object?> get props => [message];
}