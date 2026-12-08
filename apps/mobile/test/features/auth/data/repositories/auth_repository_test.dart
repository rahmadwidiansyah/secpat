import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/features/auth/data/datasources/auth_local_datasource.dart';
import 'package:secpat_mobile/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:secpat_mobile/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:secpat_mobile/features/auth/domain/entities/auth_result.dart';
import 'package:secpat_mobile/features/auth/domain/entities/offline_ticket.dart';
import 'package:secpat_mobile/features/auth/domain/entities/user.dart';

class _FakeAuthLocalDataSource implements AuthLocalDataSource {
  String? authToken;
  DateTime? authExpiry;
  String? offlineTicket;
  DateTime? offlineExpiry;
  User? cachedUser;
  int clearAuthCalls = 0;
  int clearOfflineTicketCalls = 0;

  @override
  Future<String?> getAuthToken() async => authToken;

  @override
  Future<void> saveAuthToken(String token, DateTime expiry) async {
    authToken = token;
    authExpiry = expiry;
  }

  @override
  Future<void> clearAuthToken() async {
    authToken = null;
    authExpiry = null;
    clearAuthCalls++;
  }

  @override
  Future<String?> getOfflineTicket() async => offlineTicket;

  @override
  Future<DateTime?> getOfflineTicketExpiry() async => offlineExpiry;

  @override
  Future<void> saveOfflineTicket(String ticket, DateTime expiry) async {
    offlineTicket = ticket;
    offlineExpiry = expiry;
  }

  @override
  Future<void> clearOfflineTicket() async {
    offlineTicket = null;
    offlineExpiry = null;
    clearOfflineTicketCalls++;
  }

  @override
  Future<void> saveCachedUser(User user) async {
    cachedUser = user;
  }

  @override
  Future<User?> getCachedUser() async => cachedUser;

  @override
  Future<void> clearCachedUser() async {
    cachedUser = null;
  }
}

class _FakeAuthRemoteDataSource implements AuthRemoteDataSource {
  AuthenticatedResult? loginResult;
  bool logoutResult = true;
  bool logoutThrows = false;

  @override
  Future<AuthResult> login(String username, String password) async {
    return loginResult ?? const FailureResult('Unexpected login call');
  }

  @override
  Future<bool> logout() async {
    if (logoutThrows) throw Exception('offline');
    return logoutResult;
  }

  User? meResult;
  bool meThrows = false;

  @override
  Future<User?> me() async {
    if (meThrows) throw Exception('offline');
    return meResult;
  }
}

void main() {
  late _FakeAuthLocalDataSource local;
  late _FakeAuthRemoteDataSource remote;
  late AuthRepositoryImpl repository;

  const user = User(
    id: 'user-1',
    name: 'Guard Satu',
    username: 'guard1',
    role: 'guard',
    status: 'active',
  );

  setUp(() {
    local = _FakeAuthLocalDataSource();
    remote = _FakeAuthRemoteDataSource();
    repository = AuthRepositoryImpl(local, remote);
  });

  test('login caches the offline ticket for 24 hours without remember me',
      () async {
    remote.loginResult = AuthenticatedResult(
      user,
      'token-1',
      DateTime.now().add(const Duration(hours: 24)),
    );

    await repository.login('guard1', 'secret');

    expect(local.offlineTicket, 'token-1');
    final remaining = local.offlineExpiry!.difference(DateTime.now());
    expect(remaining.inMinutes, inInclusiveRange(23 * 60, 24 * 60 + 1));
  });

  test('login extends the offline ticket to 30 days with remember me',
      () async {
    remote.loginResult = AuthenticatedResult(
      user,
      'token-1',
      DateTime.now().add(const Duration(hours: 24)),
    );

    await repository.login('guard1', 'secret', rememberMe: true);

    expect(local.offlineTicket, 'token-1');
    final remaining = local.offlineExpiry!.difference(DateTime.now());
    expect(remaining.inDays, inInclusiveRange(29, 30));
  });

  test('login caches the signed-in user for offline mode', () async {
    remote.loginResult = AuthenticatedResult(
      user,
      'token-1',
      DateTime.now().add(const Duration(hours: 24)),
    );

    await repository.login('guard1', 'secret');

    expect(local.cachedUser, user);
  });

  test('getCurrentUser restores the cached user after a restart', () async {
    remote.loginResult = AuthenticatedResult(
      user,
      'token-1',
      DateTime.now().add(const Duration(hours: 24)),
    );
    await repository.login('guard1', 'secret');

    final restarted = AuthRepositoryImpl(local, remote);
    final restored = await restarted.getCurrentUser();

    expect(restored, user);
  });

  test('logout clears the auth token, offline ticket and cached user',
      () async {
    local.authToken = 'token-1';
    local.offlineTicket = 'ticket-1';
    local.offlineExpiry = DateTime.now().add(const Duration(hours: 1));
    local.cachedUser = user;

    final result = await repository.logout();

    expect(result, isTrue);
    expect(local.clearAuthCalls, 1);
    expect(local.clearOfflineTicketCalls, 1);
    expect(local.authToken, isNull);
    expect(local.offlineTicket, isNull);
    expect(local.cachedUser, isNull);
  });

  test('logout still clears local auth when the server is unreachable',
      () async {
    local.authToken = 'token-1';
    local.offlineTicket = 'ticket-1';
    local.offlineExpiry = DateTime.now().add(const Duration(hours: 1));
    local.cachedUser = user;
    remote.logoutThrows = true;

    final result = await repository.logout();

    expect(result, isFalse);
    expect(local.authToken, isNull);
    expect(local.offlineTicket, isNull);
    expect(local.cachedUser, isNull);
  });

  test('getOfflineTicket returns the cached ticket with its real expiry',
      () async {
    final expiry = DateTime.now().add(const Duration(hours: 5));
    local.offlineTicket = 'cached-ticket';
    local.offlineExpiry = expiry;

    final result = await repository.getOfflineTicket();

    expect(result, isA<ValidOfflineTicket>());
    result as ValidOfflineTicket;
    expect(result.ticket, 'cached-ticket');
    expect(result.expiry, expiry);
  });

  test('getOfflineTicket reports an expired cached ticket', () async {
    local.offlineTicket = 'expired-ticket';
    local.offlineExpiry = DateTime.now().subtract(const Duration(minutes: 1));

    final result = await repository.getOfflineTicket();

    expect(result, isA<ExpiredOfflineTicket>());
  });

  test('getOfflineTicket reports no ticket when nothing is cached', () async {
    final result = await repository.getOfflineTicket();

    expect(result, isA<NoOfflineTicket>());
  });

  test('logout clears the auth token and the offline ticket', () async {
    local.authToken = 'token-1';
    local.offlineTicket = 'ticket-1';
    local.offlineExpiry = DateTime.now().add(const Duration(hours: 1));

    final result = await repository.logout();

    expect(result, isTrue);
    expect(local.clearAuthCalls, 1);
    expect(local.clearOfflineTicketCalls, 1);
    expect(local.authToken, isNull);
    expect(local.offlineTicket, isNull);
  });

  test('refreshToken revalidates session and extends a short offline ticket',
      () async {
    remote.meResult = user;
    local.authToken = 'token-1';
    local.offlineTicket = 'token-1';
    local.offlineExpiry = DateTime.now().add(const Duration(hours: 1));
    local.cachedUser = const User(
      id: 'stale',
      name: 'Stale',
      username: 'stale',
      role: 'guard',
      status: 'active',
    );

    final ok = await repository.refreshToken();

    expect(ok, isTrue);
    expect(local.cachedUser, user);
    expect(local.offlineExpiry!.difference(DateTime.now()).inHours,
        inInclusiveRange(23, 24));
  });

  test('refreshToken keeps a longer (remember-me) offline expiry intact',
      () async {
    remote.meResult = user;
    local.authToken = 'token-1';
    local.offlineTicket = 'token-1';
    final longExpiry = DateTime.now().add(const Duration(days: 30));
    local.offlineExpiry = longExpiry;

    final ok = await repository.refreshToken();

    expect(ok, isTrue);
    expect(local.offlineExpiry, longExpiry);
  });

  test('refreshToken returns false when the server cannot verify the session',
      () async {
    remote.meThrows = true;

    final ok = await repository.refreshToken();

    expect(ok, isFalse);
  });

  test('isAuthenticated reflects the stored auth token', () async {
    expect(await repository.isAuthenticated(), isFalse);

    local.authToken = 'token-1';

    expect(await repository.isAuthenticated(), isTrue);
  });
}
