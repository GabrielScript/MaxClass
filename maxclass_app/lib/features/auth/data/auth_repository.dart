import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/secure_storage.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final dio = ref.watch(apiClientProvider);
  final secureStorage = ref.watch(secureStorageProvider);
  return AuthRepository(dio: dio, secureStorage: secureStorage);
});

class AuthRepository {
  final Dio _dio;
  final SecureStorage _secureStorage;

  AuthRepository({required Dio dio, required SecureStorage secureStorage})
      : _dio = dio, _secureStorage = secureStorage;

  Future<void> login(String username, String password) async {
    try {
      final response = await _dio.post(
        '/auth/token',
        data: {
          'username': username,
          'password': password,
        },
        options: Options(contentType: Headers.formUrlEncodedContentType),
      );

      final accessToken = response.data['access_token'];
      final refreshToken = response.data['refresh_token'];

      await _secureStorage.saveTokens(
        accessToken: accessToken,
        refreshToken: refreshToken,
      );
    } on DioException catch (e) {
      throw Exception(e.response?.data['detail'] ?? 'Falha ao fazer login');
    }
  }

  Future<void> register(String email, String fullName, String password) async {
    try {
      await _dio.post(
        '/auth/register',
        data: {
          'email': email,
          'full_name': fullName,
          'password': password,
        },
      );
    } on DioException catch (e) {
      final detail = e.response?.data;
      String message = 'Falha ao registrar';
      if (detail is Map) {
        message = detail['detail']?.toString() ?? message;
      } else if (detail is String) {
        message = detail;
      }
      throw Exception(message);
    }
  }

  Future<void> loginWithGoogle(String idToken) async {
    try {
      final response = await _dio.post(
        '/auth/google',
        data: {
          'id_token': idToken,
        },
      );

      final accessToken = response.data['access_token'];
      final refreshToken = response.data['refresh_token'];

      await _secureStorage.saveTokens(
        accessToken: accessToken,
        refreshToken: refreshToken,
      );
    } on DioException catch (e) {
      throw Exception(e.response?.data['detail'] ?? 'Falha ao fazer login com Google');
    }
  }

  Future<void> logout() async {
    await _secureStorage.clearTokens();
  }

  Future<Map<String, dynamic>> getMe() async {
    try {
      final response = await _dio.get('/auth/me');
      return response.data;
    } on DioException catch (e) {
      throw Exception(e.response?.data['detail'] ?? 'Falha ao obter perfil');
    }
  }
}
