import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../auth/auth_listenable.dart';
import '../storage/secure_storage.dart';

class AuthInterceptor extends Interceptor {
  final Dio dio;
  final SecureStorage secureStorage;
  final AuthListenable authListenable;

  AuthInterceptor({
    required this.dio,
    required this.secureStorage,
    required this.authListenable,
  });

  @override
  Future<void> onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    // Verificar conectividade antes de enviar request.
    // No Web, navigator.onLine e unreliavel — pular check e deixar o request falhar naturalmente.
    if (!kIsWeb) {
      final connectivityResults = await Connectivity().checkConnectivity();
      final isOffline = connectivityResults.every((r) => r == ConnectivityResult.none);

      if (isOffline) {
        return handler.reject(
          DioException(
            requestOptions: options,
            type: DioExceptionType.connectionError,
            message: 'Sem conexao com a internet. Verifique sua rede e tente novamente.',
          ),
        );
      }
    }

    final token = await secureStorage.getAccessToken();
    if (token != null) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    return handler.next(options);
  }

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    if (err.response?.statusCode == 401) {
      // Possible token expiration, try to refresh
      final refreshToken = await secureStorage.getRefreshToken();
      if (refreshToken != null) {
        try {
          // Attempt to refresh token using another Dio instance to avoid infinite loops
          final refreshDio = Dio(BaseOptions(
            baseUrl: dio.options.baseUrl,
            headers: {'Content-Type': 'application/json'},
          ));
          final response = await refreshDio.post('/auth/refresh', data: {
            'refresh_token': refreshToken,
          });

          if (response.statusCode == 200) {
            final newAccessToken = response.data['access_token'];
            final newRefreshToken = response.data['refresh_token'];

            await secureStorage.saveTokens(
              accessToken: newAccessToken,
              refreshToken: newRefreshToken,
            );

            // Retry original request
            final opts = err.requestOptions;
            opts.headers['Authorization'] = 'Bearer $newAccessToken';

            final cloneReq = await dio.request(
              opts.path,
              options: Options(
                method: opts.method,
                headers: opts.headers,
              ),
              data: opts.data,
              queryParameters: opts.queryParameters,
            );
            return handler.resolve(cloneReq);
          }
        } catch (e) {
          // Failed to refresh token, clear storage and force re-login
          await secureStorage.clearTokens();
          authListenable.notifyLoggedOut();
        }
      } else {
        await secureStorage.clearTokens();
        authListenable.notifyLoggedOut();
      }
    }
    return handler.next(err);
  }
}
