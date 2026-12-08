import 'package:secpat_mobile/features/auth/data/datasources/auth_local_datasource.dart';
import 'package:secpat_mobile/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:secpat_mobile/features/auth/domain/entities/auth_result.dart';
import 'package:secpat_mobile/features/auth/domain/entities/offline_ticket.dart';
import 'package:secpat_mobile/features/auth/domain/entities/user.dart';
import 'package:secpat_mobile/features/auth/domain/repositories/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthLocalDataSource _localDataSource;
  final AuthRemoteDataSource _remoteDataSource;
  User? _currentUser;

  AuthRepositoryImpl(
    this._localDataSource,
    this._remoteDataSource,
  );

  @override
  Future<AuthResult> login(
    String username,
    String password, {
    bool rememberMe = false,
  }) async {
    final result = await _remoteDataSource.login(username, password);

    if (result is AuthenticatedResult) {
      _currentUser = result.user;
      await _localDataSource.saveAuthToken(result.token, result.expiry);
      await _localDataSource.saveCachedUser(result.user);

      // The offline ticket gates local access when the server is unreachable.
      // Default 24 hours; remember-me extends it to 30 days.
      final offlineExpiry = rememberMe
          ? DateTime.now().add(const Duration(days: 30))
          : DateTime.now().add(const Duration(hours: 24));
      await _localDataSource.saveOfflineTicket(result.token, offlineExpiry);
    }

    return result;
  }

  @override
  Future<bool> logout() async {
    var success = false;
    try {
      success = await _remoteDataSource.logout();
    } catch (_) {
      // Logout must always clear local state, even with no network.
      success = false;
    }
    _currentUser = null;
    await _localDataSource.clearAuthToken();
    await _localDataSource.clearOfflineTicket();
    await _localDataSource.clearCachedUser();
    return success;
  }

  @override
  Future<bool> isAuthenticated() async {
    final token = await _localDataSource.getAuthToken();
    return token != null;
  }

  @override
  Future<bool> refreshToken() async {
    try {
      final user = await _remoteDataSource.me();
      if (user == null) return false;

      _currentUser = user;
      await _localDataSource.saveCachedUser(user);

      // Background refresh when online: extend offline validity by a day
      // without shortening an existing (remember-me) allowance.
      final token = await _localDataSource.getAuthToken();
      if (token != null && token.isNotEmpty) {
        final currentExpiry = await _localDataSource.getOfflineTicketExpiry();
        final proposedExpiry = DateTime.now().add(const Duration(hours: 24));
        final targetExpiry =
            currentExpiry != null && currentExpiry.isAfter(proposedExpiry)
                ? currentExpiry
                : proposedExpiry;
        await _localDataSource.saveOfflineTicket(token, targetExpiry);
      }

      return true;
    } catch (_) {
      // Offline or revoked session: keep working from cached tickets.
      return false;
    }
  }

  @override
  Future<OfflineTicketResult> getOfflineTicket() async {
    final ticket = await _localDataSource.getOfflineTicket();
    final expiry = await _localDataSource.getOfflineTicketExpiry();
    final now = DateTime.now();

    if (ticket != null) {
      if (expiry != null && !expiry.isAfter(now)) {
        return const ExpiredOfflineTicket();
      }
      return ValidOfflineTicket(
        ticket,
        expiry ?? now.add(const Duration(hours: 24)),
      );
    }

    if (expiry != null) {
      return const ExpiredOfflineTicket();
    }
    return const NoOfflineTicket();
  }

  @override
  Future<void> saveOfflineTicket(String ticket, DateTime expiry) async {
    await _localDataSource.saveOfflineTicket(ticket, expiry);
  }

  @override
  Future<void> clearOfflineTicket() async {
    await _localDataSource.clearOfflineTicket();
  }

  @override
  Future<User?> getCurrentUser() async {
    if (_currentUser != null) return _currentUser;
    _currentUser = await _localDataSource.getCachedUser();
    return _currentUser;
  }
}