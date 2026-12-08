import 'package:aarast_mobile/core/network/api_client.dart';
import 'package:aarast_mobile/core/offline/local_database_json.dart';
import 'package:aarast_mobile/core/offline/offline_sync_service.dart';
import 'package:aarast_mobile/core/session/safe_user.dart';
import 'package:aarast_mobile/core/storage/auth_storage.dart';
import 'package:aarast_mobile/features/auth/data/auth_repository.dart';
import 'package:aarast_mobile/features/auth/models/auth_otp.dart';
import 'package:aarast_mobile/features/auth/models/auth_response.dart';
import 'package:aarast_mobile/features/auth/providers/auth_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

// NEW-954: the server signed the person in and the phone kept the tokens;
// then a step of the phone's own (the cache's owner, the kept profile)
// failed. The account stayed in memory without «داخل», the page said
// «الخلل من عندنا», and a restart entered with the kept tokens: a half
// sign-in. Now a failed step undoes the sign-in on the phone and with the
// server: wholly out, never half.

void main() {
  for (final step in _FailingStep.values) {
    test(
      'a password sign-in whose ${step.name} fails leaves no half state',
      () async {
        final harness = await _Harness.create(step);

        final entered = await harness.controller.login(
          phone: '+967700000001',
          password: 'secret',
        );

        expect(entered, isFalse);
        harness.expectWhollyOut();
      },
    );
  }

  test(
    'a code sign-in whose profile copy fails leaves no half state',
    () async {
      final harness = await _Harness.create(_FailingStep.cacheCurrentUser);

      final entered = await harness.controller.verifyOtp(
        phone: '+967700000001',
        purpose: 'LOGIN',
        code: '123456',
      );

      expect(entered, isFalse);
      harness.expectWhollyOut();
    },
  );

  test('a sign-up whose profile copy fails leaves no half state', () async {
    final harness = await _Harness.create(_FailingStep.cacheCurrentUser);

    final entered = await harness.controller.register(
      name: 'صالح',
      phone: '+967700000001',
      password: 'secret-pass',
      otpCode: '123456',
    );

    expect(entered, isFalse);
    harness.expectWhollyOut();
  });

  test('when every step holds, the sign-in completes as before', () async {
    final harness = await _Harness.create(null);

    final entered = await harness.controller.login(
      phone: '+967700000001',
      password: 'secret',
    );

    expect(entered, isTrue);
    expect(harness.controller.status, AuthStatus.authenticated);
    expect(harness.controller.user?.id, 'user-a');
    expect(harness.repository.loggedOut, isFalse);
  });
}

enum _FailingStep { ensureCacheOwner, cacheCurrentUser }

class _Harness {
  _Harness(this.controller, this.repository);

  final AuthController controller;
  final _Repository repository;

  static Future<_Harness> create(_FailingStep? failing) async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final storage = AuthStorage(preferences);
    final apiClient = ApiClient(tokenProvider: storage.readAccessToken);
    final database = JsonLocalDatabase(preferences);
    await database.initialize();
    final offline = _Offline(
      database: database,
      apiClient: apiClient,
      failing: failing,
    );
    final repository = _Repository(apiClient, storage);
    final controller = AuthController(repository, offlineSyncService: offline);
    addTearDown(controller.dispose);
    await controller.restoreSession();
    expect(controller.status, AuthStatus.unauthenticated);
    return _Harness(controller, repository);
  }

  void expectWhollyOut() {
    expect(controller.status, AuthStatus.unauthenticated);
    expect(controller.user, isNull, reason: 'no account kept in memory');
    expect(
      repository.loggedOut,
      isTrue,
      reason: 'the kept tokens are cleared and the server session ended',
    );
    expect(controller.errorMessage, isNotNull);
  }
}

class _Offline extends OfflineSyncService {
  _Offline({
    required super.database,
    required super.apiClient,
    required this.failing,
  });

  final _FailingStep? failing;

  @override
  Future<void> ensureCacheOwner(String userId) async {
    if (failing == _FailingStep.ensureCacheOwner) {
      throw StateError('the local database refused the owner');
    }
    return super.ensureCacheOwner(userId);
  }

  @override
  Future<void> cacheCurrentUser(SafeUser user) async {
    if (failing == _FailingStep.cacheCurrentUser) {
      throw StateError('the local database refused the profile');
    }
    return super.cacheCurrentUser(user);
  }

  @override
  Future<void> syncPendingChanges({bool force = false}) async {}
}

class _Repository extends AuthRepository {
  _Repository(super.apiClient, super.authStorage);

  static const _user = SafeUser(
    id: 'user-a',
    name: 'User A',
    role: 'USER',
    status: 'ACTIVE',
  );

  bool loggedOut = false;

  @override
  SafeUser? readCachedUser() => null;

  @override
  Future<String?> readAccessToken() async => null;

  @override
  Future<AuthResponse> login({
    required String phone,
    required String password,
    SessionAdmission? admit,
  }) async => const AuthResponse(accessToken: 'access-token', user: _user);

  @override
  Future<AuthResponse> register({
    required String name,
    required String phone,
    required String password,
    String? otpCode,
    String? phoneProof,
    SessionAdmission? admit,
  }) async => const AuthResponse(accessToken: 'access-token', user: _user);

  @override
  Future<OtpVerifyResult> verifyOtp({
    required String phone,
    required String purpose,
    required String code,
    SessionAdmission? admit,
  }) async => const OtpVerifyResult(
    verified: true,
    phone: '+967700000001',
    purpose: 'LOGIN',
    user: _user,
    accessToken: 'access-token',
    refreshToken: 'refresh-token',
  );

  @override
  Future<void> logout() async => loggedOut = true;
}
