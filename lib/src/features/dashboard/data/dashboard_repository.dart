import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:farmpro_mobile/src/core/network/api_client.dart';
import 'package:farmpro_mobile/src/features/dashboard/model/dashboard_models.dart';

final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  return DashboardRepository(ref.watch(dioProvider));
});

class DashboardRepository {
  DashboardRepository(this._dio);
  final Dio _dio;

  Future<DashboardSummary> fetchSummary({required String token}) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/api/dashboard',
      options: Options(headers: {'Authorization': 'Bearer $token'}),
    );
    return DashboardSummary.fromJson(response.data ?? const {});
  }

  Future<List<InsightItem>> fetchInsights({required String token}) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/api/insights',
      options: Options(headers: {'Authorization': 'Bearer $token'}),
    );
    final list = (response.data?['insights'] as List?) ?? const [];
    return list
        .whereType<Map>()
        .map((e) => InsightItem.fromJson(e.cast<String, dynamic>()))
        .toList(growable: false);
  }

  Future<Map<String, dynamic>> fetchRationInsights(
      {required String token}) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/api/ml/insights?days=90',
      options: Options(headers: {'Authorization': 'Bearer $token'}),
    );
    return response.data ?? const {};
  }
}
