import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../storage/token_storage.dart';
import 'api_exception.dart';

/// Base URL for mk-backend, supplied at build time via:
///   flutter run --dart-define=API_BASE_URL=http://localhost:8000
///
/// Mirrors mk-frontend's NEXT_PUBLIC_API_BASE pattern. Unlike mk-frontend
/// (which proxies every request server-side because the browser cannot
/// reach mk-backend directly — see mk-frontend/README.md), this app calls
/// mk-backend directly over HTTPS, since a mobile client has no
/// server-side hop to proxy through.
const String _apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://localhost:8000',
);

/// Builds the single Dio instance used for all mk-backend requests.
///
/// Responsibilities:
///   1. Attach the stored bearer token to every outgoing request.
///   2. Translate transport/HTTP failures into [ApiException] so calling
///      code never has to inspect a raw [DioException].
///   3. Log requests and responses in debug builds only.
Dio buildApiClient(TokenStorage tokenStorage) {
  final dio = Dio(
    BaseOptions(
      baseUrl: _apiBaseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      headers: {'Content-Type': 'application/json'},
    ),
  );

  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await tokenStorage.readToken();
        if (token != null) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
      onError: (DioException error, handler) {
        handler.reject(
          DioException(
            requestOptions: error.requestOptions,
            error: ApiException.fromDioException(error),
            response: error.response,
            type: error.type,
          ),
        );
      },
    ),
  );

  if (kDebugMode) {
    dio.interceptors.add(
      LogInterceptor(requestBody: true, responseBody: true),
    );
  }

  return dio;
}
