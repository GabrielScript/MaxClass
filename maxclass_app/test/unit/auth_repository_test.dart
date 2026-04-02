import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maxclass_app/features/auth/data/auth_repository.dart';
import 'package:maxclass_app/core/storage/secure_storage.dart';
import 'package:mocktail/mocktail.dart';

class MockDio extends Mock implements Dio {}

class _FakeSecureStorage extends SecureStorage {
  String? accessToken;
  String? refreshToken;

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    this.accessToken = accessToken;
    this.refreshToken = refreshToken;
  }

  @override
  Future<String?> getAccessToken() async => accessToken;

  @override
  Future<String?> getRefreshToken() async => refreshToken;

  @override
  Future<void> clearTokens() async {
    accessToken = null;
    refreshToken = null;
  }

  @override
  Future<bool> hasValidToken() async =>
      accessToken != null && accessToken!.isNotEmpty;
}

Response<dynamic> _authResponse(String path) => Response(
      requestOptions: RequestOptions(path: path),
      data: {
        'access_token': 'fake_access',
        'refresh_token': 'fake_refresh',
      },
      statusCode: 200,
    );

DioException _dioError(String path, String detail) => DioException(
      requestOptions: RequestOptions(path: path),
      response: Response(
        requestOptions: RequestOptions(path: path),
        data: {'detail': detail},
        statusCode: 401,
      ),
      type: DioExceptionType.badResponse,
    );

void main() {
  late MockDio mockDio;
  late _FakeSecureStorage fakeStorage;
  late AuthRepository repository;

  setUp(() {
    mockDio = MockDio();
    fakeStorage = _FakeSecureStorage();
    repository = AuthRepository(dio: mockDio, secureStorage: fakeStorage);
  });

  group('AuthRepository.login', () {
    test('salva tokens ao fazer login com sucesso', () async {
      when(
        () => mockDio.post<dynamic>(
          '/auth/token',
          data: any(named: 'data'),
          options: any(named: 'options'),
        ),
      ).thenAnswer((_) async => _authResponse('/auth/token'));

      await repository.login('user@test.com', 'senha123');

      expect(fakeStorage.accessToken, 'fake_access');
      expect(fakeStorage.refreshToken, 'fake_refresh');
    });

    test('lança Exception com mensagem do servidor em falha', () async {
      when(
        () => mockDio.post<dynamic>(
          '/auth/token',
          data: any(named: 'data'),
          options: any(named: 'options'),
        ),
      ).thenThrow(_dioError('/auth/token', 'Credenciais incorretas'));

      expect(
        () => repository.login('x@x.com', 'errada'),
        throwsA(
          isA<Exception>().having(
            (e) => e.toString(),
            'mensagem',
            contains('Credenciais incorretas'),
          ),
        ),
      );
    });

    test('não salva tokens em falha', () async {
      when(
        () => mockDio.post<dynamic>(
          '/auth/token',
          data: any(named: 'data'),
          options: any(named: 'options'),
        ),
      ).thenThrow(_dioError('/auth/token', 'Erro'));

      try {
        await repository.login('x@x.com', 'errada');
      } catch (_) {}

      expect(fakeStorage.accessToken, isNull);
    });
  });

  group('AuthRepository.logout', () {
    test('limpa tokens ao fazer logout', () async {
      fakeStorage.accessToken = 'token';
      fakeStorage.refreshToken = 'refresh';

      await repository.logout();

      expect(fakeStorage.accessToken, isNull);
      expect(fakeStorage.refreshToken, isNull);
    });
  });

  group('AuthRepository.register', () {
    test('completa sem erro em sucesso', () async {
      when(
        () => mockDio.post<dynamic>(
          '/auth/register',
          data: any(named: 'data'),
        ),
      ).thenAnswer(
        (_) async => Response(
          requestOptions: RequestOptions(path: '/auth/register'),
          statusCode: 201,
          data: {'id': 'new-user'},
        ),
      );

      await expectLater(
        repository.register('novo@test.com', 'Nome Completo', 'senha123'),
        completes,
      );
    });

    test('lança Exception em email duplicado', () async {
      when(
        () => mockDio.post<dynamic>(
          '/auth/register',
          data: any(named: 'data'),
        ),
      ).thenThrow(_dioError('/auth/register', 'Email já cadastrado'));

      expect(
        () => repository.register('existente@test.com', 'Nome', 'senha123'),
        throwsA(
          isA<Exception>().having(
            (e) => e.toString(),
            'mensagem',
            contains('Email já cadastrado'),
          ),
        ),
      );
    });
  });
}
