import 'dart:convert';

import 'package:secpat_mobile/core/security/secure_storage.dart';
import 'package:secpat_mobile/features/auth/domain/entities/user.dart';

abstract class AuthLocalDataSource {
  Future<String?> getAuthToken();
  Future<void> saveAuthToken(String token, DateTime expiry);
  Future<void> clearAuthToken();
  Future<String?> getOfflineTicket();
  Future<DateTime?> getOfflineTicketExpiry();
  Future<void> saveOfflineTicket(String ticket, DateTime expiry);
  Future<void> clearOfflineTicket();
  Future<void> saveCachedUser(User user);
  Future<User?> getCachedUser();
  Future<void> clearCachedUser();
}

class AuthLocalDataSourceImpl implements AuthLocalDataSource {
  final SecureStorage _secureStorage;

  AuthLocalDataSourceImpl(this._secureStorage);

  @override
  Future<String?> getAuthToken() async {
    return _secureStorage.getAuthToken();
  }

  @override
  Future<void> saveAuthToken(String token, DateTime expiry) async {
    await _secureStorage.setAuthToken(token, expiry);
  }

  @override
  Future<void> clearAuthToken() async {
    await _secureStorage.clearAuth();
  }

  @override
  Future<String?> getOfflineTicket() async {
    return _secureStorage.getOfflineTicket();
  }

  @override
  Future<DateTime?> getOfflineTicketExpiry() async {
    return _secureStorage.getOfflineTicketExpiry();
  }

  @override
  Future<void> saveOfflineTicket(String ticket, DateTime expiry) async {
    await _secureStorage.setOfflineTicket(ticket, expiry);
  }

  @override
  Future<void> clearOfflineTicket() async {
    await _secureStorage.clearOfflineTicket();
  }

  @override
  Future<void> saveCachedUser(User user) async {
    await _secureStorage.setCachedUserJson(jsonEncode(user.toJson()));
  }

  @override
  Future<User?> getCachedUser() async {
    final json = await _secureStorage.getCachedUserJson();
    if (json == null || json.isEmpty) return null;
    try {
      return User.fromJson(jsonDecode(json) as Map<String, dynamic>);
    } on FormatException {
      return null;
    }
  }

  @override
  Future<void> clearCachedUser() async {
    await _secureStorage.setCachedUserJson('');
  }
}