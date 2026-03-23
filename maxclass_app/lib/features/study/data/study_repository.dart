import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';

final studyRepositoryProvider = Provider<StudyRepository>((ref) {
  final dio = ref.watch(apiClientProvider);
  return StudyRepository(dio: dio);
});

class StudyRepository {
  final Dio _dio;

  StudyRepository({required Dio dio}) : _dio = dio;

  Future<Map<String, dynamic>> getSessionSync(String sessionId) async {
    try {
      final response = await _dio.get('/sync/$sessionId');
      return response.data;
    } on DioException catch (e) {
      throw Exception(e.response?.data['detail'] ?? 'Falha ao carregar materiais');
    }
  }

  Future<Map<String, dynamic>> askChatbot(String question, {String? sessionId}) async {
    try {
      final response = await _dio.post(
        '/chat/ask',
        data: {
          'question': question,
          if (sessionId != null) 'session_id': sessionId,
        },
      );
      return response.data;
    } on DioException catch (e) {
      throw Exception(e.response?.data['detail'] ?? 'Erro no chatbot');
    }
  }
}
