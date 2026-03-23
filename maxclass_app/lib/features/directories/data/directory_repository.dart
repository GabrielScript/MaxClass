import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';

final directoryRepositoryProvider = Provider<DirectoryRepository>((ref) {
  final dio = ref.watch(apiClientProvider);
  return DirectoryRepository(dio: dio);
});

class DirectoryRepository {
  final Dio _dio;

  DirectoryRepository({required Dio dio}) : _dio = dio;

  Future<List<Map<String, dynamic>>> getTree() async {
    try {
      final response = await _dio.get('/directories/tree');
      return (response.data as List).cast<Map<String, dynamic>>();
    } on DioException catch (e) {
      throw Exception(e.response?.data['detail'] ?? 'Falha ao carregar diretorios');
    }
  }

  Future<List<Map<String, dynamic>>> listFlat() async {
    try {
      final response = await _dio.get('/directories/');
      return (response.data as List).cast<Map<String, dynamic>>();
    } on DioException catch (e) {
      throw Exception(e.response?.data['detail'] ?? 'Falha ao carregar diretorios');
    }
  }

  Future<Map<String, dynamic>> create({
    required String name,
    String? parentId,
    String? icon,
  }) async {
    try {
      final response = await _dio.post('/directories/', data: {
        'name': name,
        if (parentId != null) 'parent_id': parentId,
        if (icon != null) 'icon': icon,
      });
      return response.data;
    } on DioException catch (e) {
      throw Exception(e.response?.data['detail'] ?? 'Falha ao criar diretorio');
    }
  }

  Future<Map<String, dynamic>> update(
    String id, {
    String? name,
    String? parentId,
    String? icon,
    int? sortOrder,
  }) async {
    try {
      final response = await _dio.put('/directories/$id', data: {
        if (name != null) 'name': name,
        if (parentId != null) 'parent_id': parentId,
        if (icon != null) 'icon': icon,
        if (sortOrder != null) 'sort_order': sortOrder,
      });
      return response.data;
    } on DioException catch (e) {
      throw Exception(e.response?.data['detail'] ?? 'Falha ao atualizar diretorio');
    }
  }

  Future<void> delete(String id) async {
    try {
      await _dio.delete('/directories/$id');
    } on DioException catch (e) {
      throw Exception(e.response?.data['detail'] ?? 'Falha ao deletar diretorio');
    }
  }

  Future<Map<String, dynamic>> getSessions(String directoryId, {int limit = 50, int offset = 0}) async {
    try {
      final response = await _dio.get(
        '/directories/$directoryId/sessions',
        queryParameters: {'limit': limit, 'offset': offset},
      );
      return response.data;
    } on DioException catch (e) {
      throw Exception(e.response?.data['detail'] ?? 'Falha ao carregar sessoes do diretorio');
    }
  }
}
