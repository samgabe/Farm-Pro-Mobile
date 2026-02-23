import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:farmpro_mobile/src/core/network/api_client.dart';

final apiReachableProvider =
    StateNotifierProvider<ApiReachableController, AsyncValue<bool>>((ref) {
  return ApiReachableController(ref);
});

class ApiReachableController extends StateNotifier<AsyncValue<bool>> {
  ApiReachableController(this._ref) : super(const AsyncValue.loading());

  final Ref _ref;

  Future<void> check() async {
    try {
      final dio = _ref.read(dioProvider);
      final res = await dio.get('/api/health');
      state = AsyncValue.data(res.statusCode == 200);
    } on DioException {
      state = const AsyncValue.data(false);
    } catch (_) {
      state = const AsyncValue.data(false);
    }
  }
}
