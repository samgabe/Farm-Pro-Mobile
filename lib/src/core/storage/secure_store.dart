import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStore {
  static const _storage = FlutterSecureStorage();
  static const _tokenKey = 'farmpro_mobile_token';
  static const _nameKey = 'farmpro_mobile_name';
  static const _emailKey = 'farmpro_mobile_email';
  static const _roleKey = 'farmpro_mobile_role';
  static const _idKey = 'farmpro_mobile_user_id';

  Future<void> saveSession({
    required String token,
    required String userId,
    required String name,
    required String email,
    required String role,
  }) async {
    await _storage.write(key: _tokenKey, value: token);
    await _storage.write(key: _idKey, value: userId);
    await _storage.write(key: _nameKey, value: name);
    await _storage.write(key: _emailKey, value: email);
    await _storage.write(key: _roleKey, value: role);
  }

  Future<Map<String, String?>> readSession() async {
    return {
      'token': await _storage.read(key: _tokenKey),
      'id': await _storage.read(key: _idKey),
      'name': await _storage.read(key: _nameKey),
      'email': await _storage.read(key: _emailKey),
      'role': await _storage.read(key: _roleKey),
    };
  }

  Future<void> clearSession() async {
    await _storage.delete(key: _tokenKey);
    await _storage.delete(key: _idKey);
    await _storage.delete(key: _nameKey);
    await _storage.delete(key: _emailKey);
    await _storage.delete(key: _roleKey);
  }
}
