import 'package:dio/dio.dart';

import '../../../core/network/api_exception.dart';
import 'auth_models.dart';

/// Talks to mk-backend's customer auth endpoints (app/routers/auth.py).
/// Every method throws [ApiException] on failure — callers never need to
/// inspect a raw [DioException].
class AuthRepository {
  AuthRepository(this._dio);

  final Dio _dio;

  Future<MkAuthResult> signUp({
    required String name,
    required String email,
    required String password,
    String? referralCode,
  }) async {
    try {
      final response = await _dio.post('/auth/signup', data: {
        'name': name,
        'email': email,
        'password': password,
        'referral_code': ?referralCode,
      });
      return MkAuthResult.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw e.error is ApiException ? e.error as ApiException : ApiException.fromDioException(e);
    }
  }

  Future<MkAuthResult> signIn({required String email, required String password}) async {
    try {
      final response = await _dio.post('/auth/signin', data: {
        'email': email,
        'password': password,
      });
      return MkAuthResult.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw e.error is ApiException ? e.error as ApiException : ApiException.fromDioException(e);
    }
  }

  /// Mirrors mk-backend's POST /auth/google exactly (app/routers/auth.py) -
  /// same endpoint mk-frontend's Google button posts to, just the ID token
  /// comes from google_sign_in's native flow here instead of GIS's web
  /// script.
  Future<MkAuthResult> signInWithGoogle({required String idToken, String? referralCode}) async {
    try {
      final response = await _dio.post('/auth/google', data: {
        'id_token': idToken,
        'referral_code': ?referralCode,
      });
      return MkAuthResult.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw e.error is ApiException ? e.error as ApiException : ApiException.fromDioException(e);
    }
  }

  /// Returns null on 401 (not signed in / expired token) rather than
  /// throwing — callers use this to silently decide whether a stored
  /// token is still valid, not to report an error to the user.
  Future<MkUser?> fetchCurrentUser() async {
    try {
      final response = await _dio.get('/auth/me');
      return MkUser.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      final apiError = e.error is ApiException ? e.error as ApiException : ApiException.fromDioException(e);
      if (apiError.isUnauthorized) return null;
      throw apiError;
    }
  }

  /// Always succeeds (mk-backend never reveals whether the email has an
  /// account - see auth.py's request_password_reset docstring), so there
  /// is nothing meaningful to return beyond "the request went through".
  Future<void> requestPasswordReset({required String email}) async {
    try {
      await _dio.post('/auth/request-password-reset', data: {'email': email});
    } on DioException catch (e) {
      throw e.error is ApiException ? e.error as ApiException : ApiException.fromDioException(e);
    }
  }

  /// Throws on an invalid/expired code or a password that fails policy -
  /// mirrors mk-frontend's reset-password.js's generic "That code is
  /// invalid or has expired" error exactly (same backend endpoint).
  Future<void> resetPassword({required String email, required String otp, required String newPassword}) async {
    try {
      await _dio.post('/auth/reset-password', data: {
        'email': email,
        'otp': otp,
        'new_password': newPassword,
      });
    } on DioException catch (e) {
      throw e.error is ApiException ? e.error as ApiException : ApiException.fromDioException(e);
    }
  }

  /// Mints the short-lived QR token shown on the Rewards screen (Screen 7)
  /// for staff to scan at checkout.
  Future<MkInstoreToken> getInstoreToken() async {
    try {
      final response = await _dio.post('/auth/instore-token');
      return MkInstoreToken.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw e.error is ApiException ? e.error as ApiException : ApiException.fromDioException(e);
    }
  }
}
