import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:uuid/uuid.dart';

abstract class SecureStorage {
  Future<String?> getEncryptionKey();
  Future<void> setEncryptionKey(String key);
  Future<String?> getAuthToken();
  Future<void> setAuthToken(String token, DateTime expiry);
  Future<void> clearAuth();
  Future<String?> getOfflineTicket();
  Future<DateTime?> getOfflineTicketExpiry();
  Future<void> setOfflineTicket(String ticket, DateTime expiry);
  Future<void> clearOfflineTicket();
  Future<String?> getCsrfToken();
  Future<void> setCsrfToken(String token);
  Future<String?> getCachedUserJson();
  Future<void> setCachedUserJson(String json);
  Future<String> getOrCreateDeviceUuid();
  Future<String?> getServerDeviceId();
  Future<void> setServerDeviceId(String id);
}

class SecureStorageImpl implements SecureStorage {
  static const _keyEncryptionKey = 'sqlcipher_encryption_key';
  static const _keyAuthToken = 'auth_token';
  static const _keyAuthExpiry = 'auth_expiry';
  static const _keyOfflineTicket = 'offline_ticket';
  static const _keyOfflineTicketExpiry = 'offline_ticket_expiry';
  static const _keyCsrfToken = 'csrf_token';
  static const _keyCachedUser = 'cached_user';
  static const _keyDeviceUuid = 'device_uuid';
  static const _keyServerDeviceId = 'server_device_id';

  final FlutterSecureStorage _storage;

  SecureStorageImpl({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage(
          aOptions: AndroidOptions(
            encryptedSharedPreferences: true,
            keyCipherAlgorithm: KeyCipherAlgorithm.RSA_ECB_OAEPwithSHA_256andMGF1Padding,
          ),
          iOptions: IOSOptions(
            accessibility: KeychainAccessibility.first_unlock_this_device,
          ),
        );

  @override
  Future<String?> getEncryptionKey() async {
    return _storage.read(key: _keyEncryptionKey);
  }

  @override
  Future<void> setEncryptionKey(String key) async {
    await _storage.write(key: _keyEncryptionKey, value: key);
  }

  @override
  Future<String?> getAuthToken() async {
    return _storage.read(key: _keyAuthToken);
  }

  @override
  Future<void> setAuthToken(String token, DateTime expiry) async {
    await Future.wait([
      _storage.write(key: _keyAuthToken, value: token),
      _storage.write(key: _keyAuthExpiry, value: expiry.toIso8601String()),
    ]);
  }

  @override
  Future<void> clearAuth() async {
    await Future.wait([
      _storage.delete(key: _keyAuthToken),
      _storage.delete(key: _keyAuthExpiry),
      _storage.delete(key: _keyOfflineTicket),
      _storage.delete(key: _keyOfflineTicketExpiry),
      _storage.delete(key: _keyCsrfToken),
      _storage.delete(key: _keyCachedUser),
    ]);
  }

  @override
  Future<String?> getOfflineTicket() async {
    final expiryStr = await _storage.read(key: _keyOfflineTicketExpiry);
    if (expiryStr != null) {
      final expiry = DateTime.parse(expiryStr);
      if (expiry.isAfter(DateTime.now())) {
        return _storage.read(key: _keyOfflineTicket);
      }
    }
    return null;
  }

  @override
  Future<DateTime?> getOfflineTicketExpiry() async {
    final expiryStr = await _storage.read(key: _keyOfflineTicketExpiry);
    if (expiryStr == null) return null;
    return DateTime.tryParse(expiryStr);
  }

  @override
  Future<void> setOfflineTicket(String ticket, DateTime expiry) async {
    await Future.wait([
      _storage.write(key: _keyOfflineTicket, value: ticket),
      _storage.write(key: _keyOfflineTicketExpiry, value: expiry.toIso8601String()),
    ]);
  }

  @override
  Future<void> clearOfflineTicket() async {
    await Future.wait([
      _storage.delete(key: _keyOfflineTicket),
      _storage.delete(key: _keyOfflineTicketExpiry),
    ]);
  }

  @override
  Future<String?> getCsrfToken() async {
    return _storage.read(key: _keyCsrfToken);
  }

  @override
  Future<void> setCsrfToken(String token) async {
    await _storage.write(key: _keyCsrfToken, value: token);
  }

  @override
  Future<String?> getCachedUserJson() async {
    return _storage.read(key: _keyCachedUser);
  }

  @override
  Future<void> setCachedUserJson(String json) async {
    await _storage.write(key: _keyCachedUser, value: json);
  }

  @override
  Future<String> getOrCreateDeviceUuid() async {
    final existing = await _storage.read(key: _keyDeviceUuid);
    if (existing != null && existing.isNotEmpty) return existing;
    final created = const Uuid().v4();
    await _storage.write(key: _keyDeviceUuid, value: created);
    return created;
  }

  @override
  Future<String?> getServerDeviceId() async {
    return _storage.read(key: _keyServerDeviceId);
  }

  @override
  Future<void> setServerDeviceId(String id) async {
    await _storage.write(key: _keyServerDeviceId, value: id);
  }
}