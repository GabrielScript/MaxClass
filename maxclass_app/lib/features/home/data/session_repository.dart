import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';

final sessionRepositoryProvider = Provider<SessionRepository>((ref) {
  final dio = ref.watch(apiClientProvider);
  return SessionRepository(dio: dio);
});

class SessionRepository {
  final Dio _dio;

  SessionRepository({required Dio dio}) : _dio = dio;

  Future<Map<String, dynamic>> listSessions({
    int limit = 20,
    int offset = 0,
    String? statusFilter,
  }) async {
    try {
      final queryParams = <String, dynamic>{
        'limit': limit,
        'offset': offset,
      };
      if (statusFilter != null) {
        queryParams['status_filter'] = statusFilter;
      }

      final response = await _dio.get(
        '/sessions/',
        queryParameters: queryParams,
      );
      return response.data;
    } on DioException catch (e) {
      throw Exception(e.response?.data['detail'] ?? 'Falha ao carregar sessoes');
    }
  }

  Future<Map<String, dynamic>> getSession(String sessionId) async {
    try {
      final response = await _dio.get('/sessions/$sessionId');
      return response.data;
    } on DioException catch (e) {
      throw Exception(e.response?.data['detail'] ?? 'Falha ao carregar sessao');
    }
  }

  Future<Map<String, dynamic>> createSession({
    String? title,
    String? description,
    String language = 'pt',
    String? fcmToken,
    int? totalDurationMs,
    String? directoryId,
  }) async {
    try {
      final response = await _dio.post(
        '/sessions/',
        data: {
          'title': title,
          'description': description,
          'language': language,
          'device_fcm_token': fcmToken,
          'total_duration_ms': totalDurationMs,
          if (directoryId != null) 'directory_id': directoryId,
        },
      );
      return response.data;
    } on DioException catch (e) {
      throw Exception(e.response?.data['detail'] ?? 'Falha ao criar sessao');
    }
  }

  Future<Map<String, dynamic>> requestPresignedUrl({
    required String sessionId,
    required int chunkIndex,
    required int absoluteStartMs,
    required int absoluteEndMs,
    required int sizeBytes,
    bool containsSpeech = true,
    String contentType = 'audio/wav',
  }) async {
    try {
      final response = await _dio.post(
        '/sessions/$sessionId/upload/presign',
        data: {
          'chunk_index': chunkIndex,
          'absolute_start_ms': absoluteStartMs,
          'absolute_end_ms': absoluteEndMs,
          'contains_speech': containsSpeech,
          'size_bytes': sizeBytes,
          'content_type': contentType,
        },
      );
      return response.data;
    } on DioException catch (e) {
      throw Exception(e.response?.data['detail'] ?? 'Falha ao obter URL de upload');
    }
  }

  Future<void> confirmChunkUpload(String sessionId, String chunkId) async {
    try {
      await _dio.post(
        '/sessions/$sessionId/upload/confirm',
        data: {'chunk_id': chunkId},
      );
    } on DioException catch (e) {
      throw Exception(e.response?.data['detail'] ?? 'Falha ao confirmar upload');
    }
  }

  Future<Map<String, dynamic>> finalizeUpload({
    required String sessionId,
    required int totalChunks,
    required int totalDurationMs,
  }) async {
    try {
      final response = await _dio.post(
        '/sessions/$sessionId/upload/finalize',
        data: {
          'total_chunks': totalChunks,
          'total_duration_ms': totalDurationMs,
        },
      );
      return response.data;
    } on DioException catch (e) {
      throw Exception(e.response?.data['detail'] ?? 'Falha ao finalizar upload');
    }
  }

  Future<void> deleteSession(String sessionId) async {
    try {
      await _dio.delete('/sessions/$sessionId');
    } on DioException catch (e) {
      throw Exception(e.response?.data['detail'] ?? 'Falha ao deletar sessao');
    }
  }
}
