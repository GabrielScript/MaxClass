import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';

final chatRepositoryProvider = Provider<ChatRepository>((ref) {
  final dio = ref.watch(apiClientProvider);
  return ChatRepository(dio: dio);
});

class ChatRepository {
  final Dio _dio;

  ChatRepository({required Dio dio}) : _dio = dio;

  /// Envia pergunta ao chatbot RAG.
  /// - [sessionId]: escopo para sessao especifica
  /// - [directoryId]: escopo para diretorio (+ sub-diretorios)
  /// - Se ambos null: chat global (todos os materiais)
  Future<Map<String, dynamic>> ask(
    String question, {
    String? sessionId,
    String? directoryId,
  }) async {
    try {
      final response = await _dio.post('/chat/ask', data: {
        'question': question,
        if (sessionId != null) 'session_id': sessionId,
        if (directoryId != null) 'directory_id': directoryId,
      });
      return response.data;
    } on DioException catch (e) {
      throw Exception(e.response?.data['detail'] ?? 'Erro no chatbot');
    }
  }
}
