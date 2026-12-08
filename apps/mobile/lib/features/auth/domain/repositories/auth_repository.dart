import '../entities/auth_result.dart';
import '../entities/offline_ticket.dart';
import '../entities/user.dart';

abstract class AuthRepository {
  Future<AuthResult> login(String username, String password,
      {bool rememberMe = false});
  Future<bool> logout();
  Future<bool> isAuthenticated();
  Future<bool> refreshToken();
  Future<OfflineTicketResult> getOfflineTicket();
  Future<void> saveOfflineTicket(String ticket, DateTime expiry);
  Future<void> clearOfflineTicket();
  Future<User?> getCurrentUser();
}