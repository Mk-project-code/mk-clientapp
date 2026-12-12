import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Minimal key-value contract [TokenStorage] depends on. Isolating this
/// behind an interface lets tests supply an in-memory fake instead of
/// exercising the real platform channel — unlike shared_preferences,
/// flutter_secure_storage has no official mock-values helper for tests.
abstract class SecureKeyValueStore {
  Future<void> write({required String key, required String? value});
  Future<String?> read({required String key});
  Future<void> delete({required String key});
}

class FlutterSecureKeyValueStore implements SecureKeyValueStore {
  const FlutterSecureKeyValueStore(this._storage);

  final FlutterSecureStorage _storage;

  @override
  Future<void> write({required String key, required String? value}) => _storage.write(key: key, value: value);

  @override
  Future<String?> read({required String key}) => _storage.read(key: key);

  @override
  Future<void> delete({required String key}) => _storage.delete(key: key);
}

/// Encrypted on-device storage for the customer bearer JWT (mirrors
/// mk-backend's stateless auth — see app/security.py). Kept separate from
/// any future staff/brand token storage the same way the backend keeps
/// those account tables separate — a customer token must never leak into
/// a code path that expects a staff or brand token.
class TokenStorage {
  TokenStorage(this._store);

  final SecureKeyValueStore _store;

  static const _tokenKey = 'mk_customer_token';

  Future<void> saveToken(String token) => _store.write(key: _tokenKey, value: token);

  Future<String?> readToken() => _store.read(key: _tokenKey);

  Future<void> clearToken() => _store.delete(key: _tokenKey);
}
