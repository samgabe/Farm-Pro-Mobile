import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:farmpro_mobile/src/core/network/api_client.dart';
import 'package:farmpro_mobile/src/features/auth/model/auth_user.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final dio = ref.watch(dioProvider);
  return AuthRepository(dio);
});

class AuthRepository {
  AuthRepository(this._dio);

  final Dio _dio;

  Future<({String token, AuthUser user})> login({
    required String email,
    required String password,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/api/auth/login',
      data: {'email': email, 'password': password},
    );

    final data = response.data ?? const {};
    final userRaw = (data['user'] as Map?)?.cast<String, dynamic>() ?? const {};
    return (
      token: (data['token'] ?? '').toString(),
      user: AuthUser(
        id: _toInt(userRaw['id']),
        name: (userRaw['name'] ?? '').toString(),
        email: (userRaw['email'] ?? '').toString(),
        role: (userRaw['role'] ?? '').toString(),
      ),
    );
  }

  Future<String> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/api/auth/register',
      data: {'name': name, 'email': email, 'password': password},
    );
    final data = response.data ?? const {};
    return (data['notice'] ??
            'Account created. Check your email to verify your account')
        .toString();
  }

  int _toInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}
