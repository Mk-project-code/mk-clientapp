import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../storage/token_storage.dart';
import 'api_client.dart';

/// Riverpod providers for the core network layer. Feature-level providers
/// (auth, shop, cart, etc.) depend on [apiClientProvider] rather than
/// constructing their own Dio instance, so every request shares the same
/// interceptors and base configuration.

final tokenStorageProvider = Provider<TokenStorage>((ref) {
  return TokenStorage(const FlutterSecureKeyValueStore(FlutterSecureStorage()));
});

final apiClientProvider = Provider<Dio>((ref) {
  return buildApiClient(ref.watch(tokenStorageProvider));
});
