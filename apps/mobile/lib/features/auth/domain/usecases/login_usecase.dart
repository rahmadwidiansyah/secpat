import '../entities/auth_result.dart';
import '../repositories/auth_repository.dart';

class LoginUseCase {
  final AuthRepository _repository;

  LoginUseCase(this._repository);

  Future<AuthResult> call(
    String username,
    String password, {
    bool rememberMe = false,
  }) async {
    return _repository.login(
      username,
      password,
      rememberMe: rememberMe,
    );
  }
}
