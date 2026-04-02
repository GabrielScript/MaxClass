import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maxclass_app/features/home/data/session_repository.dart';
import 'package:mocktail/mocktail.dart';

class MockDio extends Mock implements Dio {}

Response<dynamic> _okResponse(Map<String, dynamic> data, String path) =>
    Response(
      requestOptions: RequestOptions(path: path),
      data: data,
      statusCode: 200,
    );

DioException _dioError(String path, Map<String, dynamic> detail) =>
    DioException(
      requestOptions: RequestOptions(path: path),
      response: Response(
        requestOptions: RequestOptions(path: path),
        data: detail,
        statusCode: 400,
      ),
      type: DioExceptionType.badResponse,
    );

void main() {
  late MockDio mockDio;
  late SessionRepository repository;

  setUp(() {
    mockDio = MockDio();
    repository = SessionRepository(dio: mockDio);
  });

  group('SessionRepository.listSessions', () {
    test('retorna dados quando requisição tem sucesso', () async {
      when(
        () => mockDio.get<dynamic>(
          '/sessions/',
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer(
        (_) async => _okResponse(
          {'sessions': [], 'total': 0},
          '/sessions/',
        ),
      );

      final result = await repository.listSessions();

      expect(result['sessions'], isEmpty);
      expect(result['total'], 0);
    });

    test('passa limit e offset como query params', () async {
      when(
        () => mockDio.get<dynamic>(
          '/sessions/',
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer(
        (_) async => _okResponse({'sessions': [], 'total': 0}, '/sessions/'),
      );

      await repository.listSessions(limit: 5, offset: 10);

      final captured = verify(
        () => mockDio.get<dynamic>(
          '/sessions/',
          queryParameters: captureAny(named: 'queryParameters'),
        ),
      ).captured;

      final params = captured.first as Map<String, dynamic>;
      expect(params['limit'], 5);
      expect(params['offset'], 10);
    });

    test('inclui status_filter quando fornecido', () async {
      when(
        () => mockDio.get<dynamic>(
          '/sessions/',
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer(
        (_) async => _okResponse({'sessions': [], 'total': 0}, '/sessions/'),
      );

      await repository.listSessions(statusFilter: 'completed');

      final captured = verify(
        () => mockDio.get<dynamic>(
          '/sessions/',
          queryParameters: captureAny(named: 'queryParameters'),
        ),
      ).captured;

      final params = captured.first as Map<String, dynamic>;
      expect(params['status_filter'], 'completed');
    });

    test('lança Exception ao receber DioException', () async {
      when(
        () => mockDio.get<dynamic>(
          '/sessions/',
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenThrow(_dioError('/sessions/', {'detail': 'Não autorizado'}));

      expect(
        () => repository.listSessions(),
        throwsA(
          isA<Exception>().having(
            (e) => e.toString(),
            'mensagem',
            contains('Não autorizado'),
          ),
        ),
      );
    });
  });

  group('SessionRepository.createSession', () {
    test('retorna dados da sessão criada', () async {
      final sessionData = {
        'id': 'abc-123',
        'title': 'Aula de Flutter',
        'status': 'pending',
      };

      when(
        () => mockDio.post<dynamic>(
          '/sessions/',
          data: any(named: 'data'),
        ),
      ).thenAnswer((_) async => _okResponse(sessionData, '/sessions/'));

      final result = await repository.createSession(title: 'Aula de Flutter');

      expect(result['id'], 'abc-123');
      expect(result['status'], 'pending');
    });

    test('lança Exception com detalhe do servidor', () async {
      when(
        () => mockDio.post<dynamic>(
          '/sessions/',
          data: any(named: 'data'),
        ),
      ).thenThrow(_dioError('/sessions/', {'detail': 'Falha ao criar sessao'}));

      expect(
        () => repository.createSession(),
        throwsA(
          isA<Exception>().having(
            (e) => e.toString(),
            'mensagem',
            contains('Falha ao criar sessao'),
          ),
        ),
      );
    });
  });

  group('SessionRepository.getSession', () {
    test('retorna sessão por id', () async {
      const sessionId = 'xyz-789';
      when(
        () => mockDio.get<dynamic>('/sessions/$sessionId'),
      ).thenAnswer(
        (_) async => _okResponse(
          {'id': sessionId, 'title': 'Aula 1'},
          '/sessions/$sessionId',
        ),
      );

      final result = await repository.getSession(sessionId);

      expect(result['id'], sessionId);
    });
  });
}
