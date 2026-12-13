import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ApiCredentialStore {
  ApiCredentialStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const tokenKey = 'voztexto_api_access_token';
  final FlutterSecureStorage _storage;

  Future<String?> readToken() => _storage.read(key: tokenKey);

  Future<void> saveToken(String token) =>
      _storage.write(key: tokenKey, value: token.trim());

  Future<void> clearToken() => _storage.delete(key: tokenKey);
}
