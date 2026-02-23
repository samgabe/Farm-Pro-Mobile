import 'package:farmpro_mobile/src/features/auth/model/auth_user.dart';

class AuthState {
  const AuthState({
    this.ready = false,
    this.token,
    this.user,
    this.error,
  });

  final bool ready;
  final String? token;
  final AuthUser? user;
  final String? error;

  bool get isAuthenticated => token != null && user != null;

  AuthState copyWith({
    bool? ready,
    String? token,
    AuthUser? user,
    String? error,
  }) {
    return AuthState(
      ready: ready ?? this.ready,
      token: token ?? this.token,
      user: user ?? this.user,
      error: error,
    );
  }
}
