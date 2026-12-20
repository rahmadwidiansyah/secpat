import 'package:secpat_mobile/core/security/secure_storage.dart';

class InMemorySecureStorage implements SecureStorage {
  final Map<String, String> values = {};

  @override
  Future<void> clearAuth() async {
    values.removeWhere((key, _) => !key.startsWith('sqlcipher_'));
  }

  @override
  Future<String?> getAuthToken() async => values['auth_token'];

  @override
  Future<String?> getCsrfToken() async => values['csrf_token'];

  @override
  Future<String?> getCachedUserJson() async => values['cached_user'];

  @override
  Future<String> getOrCreateDeviceUuid() async {
    return values.putIfAbsent('device_uuid', () => 'test-device-uuid');
  }

  @override
  Future<String?> getServerDeviceId() async => values['server_device_id'];

  @override
  Future<void> setServerDeviceId(String id) async {
    values['server_device_id'] = id;
  }

  @override
  Future<void> setCachedUserJson(String json) async {
    values['cached_user'] = json;
  }

  @override
  Future<String?> getEncryptionKey() async =>
      values['sqlcipher_encryption_key'];

  @override
  Future<String?> getOfflineTicket() async => values['offline_ticket'];

  @override
  Future<DateTime?> getOfflineTicketExpiry() async {
    final value = values['offline_ticket_expiry'];
    return value == null ? null : DateTime.tryParse(value);
  }

  @override
  Future<void> clearOfflineTicket() async {
    values.remove('offline_ticket');
    values.remove('offline_ticket_expiry');
  }

  @override
  Future<void> setAuthToken(String token, DateTime expiry) async {
    values['auth_token'] = token;
  }

  @override
  Future<void> setCsrfToken(String token) async {
    values['csrf_token'] = token;
  }

  @override
  Future<void> setEncryptionKey(String key) async {
    values['sqlcipher_encryption_key'] = key;
  }

  @override
  Future<void> setOfflineTicket(String ticket, DateTime expiry) async {
    values['offline_ticket'] = ticket;
  }
}
