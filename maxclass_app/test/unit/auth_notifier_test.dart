import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maxclass_app/features/auth/data/auth_repository.dart';
import 'package:maxclass_app/features/auth/providers/auth_provider.dart';
import 'package:maxclass_app/core/storage/secure_storage.dart';

// ─── Fakes ────────────────────────────────────────────────────────────────────

class _FakeSecureStorage extends SecureStorage {
  String? _accessToken;
  String? _refreshToken;

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    _accessToken = accessToken;
    _refreshToken = refreshToken;
  }

  @override
  Future<String?> getAccessToken() async => _accessToken;

  @override
  Future<String?> getRefreshToken() async => _refreshToken;

  @override
  Future<void> clearTokens() async {
    _accessToken = null;
    _refreshToken = null;
  }

  @override
  Future<bool> hasValidToken() async =>
      _accessToken != null && _accessToken!.isNotEmpty;
}

class _FakeAuthRepository extends AuthRepository {
  bool loginShouldFail;
  bool logoutShouldFail;
  bool registerShouldFail;

  _FakeAuthRepository({
    this.loginShouldFail = false,
    this.logoutShouldFail = false,
    this.registerShouldFail = false,
  }) : super(dio: Dio(), secureStorage: _FakeSecureStorage());

  @override
  Future<void> login(String username, String password) async {
    if (loginShouldFail) throw Exception('Credenciais inválidas');
  }

  @override
  Future<void> logout() async {
    if (logoutShouldFail) throw Exception('Erro ao fazer logout');
  }

  @override
  Future<void> register(String email, String fullName, String password) async {
    if (registerShouldFail) throw Exception('Email já cadastrado');
  }

  @override
  Future<void> loginWithGoogle(String idToken) async {}
}

// ─── Testes ───────────────────────────────────────────────────────────────────

void main() {
  group('AuthNotifier', () {
    late AuthNotifier notifier;
    late _FakeAuthRepository fakeRepo;

    setUp(() {
      fakeRepo = _FakeAuthRepository();
      notifier = AuthNotifier(fakeRepo);
    });

    test('estado inicial é AsyncData(null)', () {
      expect(notifier.state, isA<AsyncData<void>>());
    });

    test('login bem-sucedido: loading → AsyncData', () async {
      final states = <AsyncValue<void>>[];
      notifier.addListener(states.add, fireImmediately: false);

      await notifier.login('user@test.com', 'senha123');

      expect(states[0], isA<AsyncLoading<void>>());
      expect(states[1], isA<AsyncData<void>>());
    });

    test('login com falha: loading → AsyncError', () async {
      fakeRepo.loginShouldFail = true;
      final states = <AsyncValue<void>>[];
      notifier.addListener(states.add, fireImmediately: false);

      await notifier.login('user@test.com', 'errada');

      expect(states[0], isA<AsyncLoading<void>>());
      expect(states[1], isA<AsyncError<void>>());
      expect(
        (states[1] as AsyncError<void>).error.toString(),
        contains('Credenciais inválidas'),
      );
    });

    test('logout bem-sucedido → AsyncData', () async {
      await notifier.logout();
      expect(notifier.state, isA<AsyncData<void>>());
    });

    test('logout com falha → AsyncError', () async {
      fakeRepo.logoutShouldFail = true;
      final states = <AsyncValue<void>>[];
      notifier.addListener(states.add, fireImmediately: false);

      await notifier.logout();

      expect(states.last, isA<AsyncError<void>>());
    });

    test('register bem-sucedido → AsyncData', () async {
      await notifier.register('novo@test.com', 'Nome', 'senha123');
      expect(notifier.state, isA<AsyncData<void>>());
    });

    test('register com falha → AsyncError com mensagem', () async {
      fakeRepo.registerShouldFail = true;
      await notifier.register('existente@test.com', 'Nome', 'senha123');

      expect(notifier.state, isA<AsyncError<void>>());
      expect(
        (notifier.state as AsyncError<void>).error.toString(),
        contains('Email já cadastrado'),
      );
    });
  });
}
