import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:farmpro_mobile/src/core/storage/secure_store.dart';
import 'package:farmpro_mobile/src/features/auth/data/auth_repository.dart';
import 'package:farmpro_mobile/src/features/auth/model/auth_state.dart';
import 'package:farmpro_mobile/src/features/auth/model/auth_user.dart';

final authControllerProvider =
    StateNotifierProvider<AuthController, AuthState>((ref) {
  final repo = ref.watch(authRepositoryProvider);
  return AuthController(repo)..bootstrap();
});

class AuthController extends StateNotifier<AuthState> {
  AuthController(this._repo) : super(const AuthState());

  final AuthRepository _repo;
  final SecureStore _store = SecureStore();

  Future<void> bootstrap() async {
    final session = await _store.readSession();
    final token = session['token'];
    final userId = int.tryParse(session['id'] ?? '');
    if (token != null &&
        token.isNotEmpty &&
        userId != null &&
        (session['name'] ?? '').isNotEmpty &&
        (session['email'] ?? '').isNotEmpty &&
        (session['role'] ?? '').isNotEmpty) {
      state = AuthState(
        ready: true,
        token: token,
        user: AuthUser(
          id: userId,
          name: session['name']!,
          email: session['email']!,
          role: session['role']!,
        ),
      );
      return;
    }
    state = const AuthState(ready: true);
  }

  Future<void> login({
    required String email,
    required String password,
  }) async {
    try {
      final result = await _repo.login(email: email, password: password);
      await _store.saveSession(
        token: result.token,
        userId: result.user.id.toString(),
        name: result.user.name,
        email: result.user.email,
        role: result.user.role,
      );
      state = AuthState(ready: true, token: result.token, user: result.user);
    } on DioException catch (e) {
      final serverMessage = (e.response?.data is Map)
          ? (e.response?.data['error']?.toString())
          : null;
      state =
          state.copyWith(error: serverMessage ?? e.message ?? 'Login failed');
      rethrow;
    }
  }

  Future<String> register({
    required String name,
    required String email,
    required String password,
  }) async {
    return _repo.register(name: name, email: email, password: password);
  }

  Future<void> logout() async {
    await _store.clearSession();
    state = const AuthState(ready: true);
  }
}
