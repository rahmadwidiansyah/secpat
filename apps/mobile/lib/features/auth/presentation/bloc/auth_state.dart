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