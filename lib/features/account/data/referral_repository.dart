import 'package:dio/dio.dart';

import '../../../core/network/api_exception.dart';

/// Mirrors mk-backend's ReferralPublic (app/schemas.py).
class MkReferral {
  const MkReferral({required this.code, required this.referredCount});

  final String code;
  final int referredCount;

  factory MkReferral.fromJson(Map<String, dynamic> json) =>
      MkReferral(code: json['code'] as String, referredCount: json['referred_count'] as int);
}

/// Talks to mk-backend's GET /referrals/me (app/routers/referrals.py).
class ReferralRepository {
  ReferralRepository(this._dio);

  final Dio _dio;

  Future<MkReferral> getMyReferral() async {
    try {
      final response = await _dio.get('/referrals/me');
      return MkReferral.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw e.error is ApiException ? e.error as ApiException : ApiException.fromDioException(e);
    }
  }
}
