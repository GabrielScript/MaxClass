import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';

final subscriptionRepositoryProvider = Provider<SubscriptionRepository>((ref) {
  final dio = ref.watch(apiClientProvider);
  return SubscriptionRepository(dio: dio);
});

class SubscriptionRepository {
  final Dio _dio;

  SubscriptionRepository({required Dio dio}) : _dio = dio;

  Future<Map<String, dynamic>> getPlans() async {
    try {
      final response = await _dio.get('/payments/plans');
      return response.data;
    } on DioException catch (e) {
      throw Exception(e.response?.data['detail'] ?? 'Falha ao carregar planos');
    }
  }

  Future<Map<String, dynamic>> getSubscriptionStatus() async {
    try {
      final response = await _dio.get('/payments/subscription-status');
      return response.data;
    } on DioException catch (e) {
      throw Exception(e.response?.data['detail'] ?? 'Falha ao obter status');
    }
  }

  Future<String> createCheckoutSession(String priceId) async {
    try {
      final response = await _dio.post(
        '/payments/create-checkout',
        queryParameters: {'price_id': priceId},
      );
      return response.data['checkout_url'];
    } on DioException catch (e) {
      throw Exception(e.response?.data['detail'] ?? 'Falha ao criar checkout');
    }
  }

  Future<String> createCustomerPortal() async {
    try {
      final response = await _dio.post('/payments/create-portal');
      return response.data['portal_url'];
    } on DioException catch (e) {
      throw Exception(e.response?.data['detail'] ?? 'Falha ao abrir portal');
    }
  }
}
