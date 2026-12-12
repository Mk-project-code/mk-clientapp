import 'package:dio/dio.dart';

import '../../../core/network/api_exception.dart';
import '../../auth/data/auth_models.dart';

/// Talks to mk-backend's /account endpoints (app/routers/account.py).
class AccountRepository {
  AccountRepository(this._dio);

  final Dio _dio;

  Future<MkUser> updateProfile({required String name}) async {
    try {
      final response = await _dio.patch('/account/profile', data: {'name': name});
      return MkUser.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw e.error is ApiException ? e.error as ApiException : ApiException.fromDioException(e);
    }
  }

  Future<void> changePassword({required String currentPassword, required String newPassword}) async {
    try {
      await _dio.post('/account/change-password', data: {
        'current_password': currentPassword,
        'new_password': newPassword,
      });
    } on DioException catch (e) {
      throw e.error is ApiException ? e.error as ApiException : ApiException.fromDioException(e);
    }
  }
}
