import 'package:equatable/equatable.dart';
import 'user.dart';

sealed class AuthResult extends Equatable {
  const AuthResult();

  @override
  List<Object?> get props => [];
}

class AuthenticatedResult extends AuthResult {
  final User user;
  final String token;
  final DateTime expiry;

  const AuthenticatedResult(this.user, this.token, this.expiry);

  @override
  List<Object?> get props => [user, token, expiry];
}

class FailureResult extends AuthResult {
  final String message;

  const FailureResult(this.message);

  @override
  List<Object?> get props => [message];
}

// Convenience constructors
extension AuthResultConstructors on AuthResult {
  static AuthResult authenticated(User user, String token, DateTime expiry) =>
      AuthenticatedResult(user, token, expiry);

  static AuthResult failure(String message) => FailureResult(message);
}