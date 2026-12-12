import 'package:dio/dio.dart';

import '../../../core/network/api_exception.dart';
import 'rewards_models.dart';

/// Talks to mk-backend's /rewards endpoints (app/routers/rewards.py).
class RewardsRepository {
  RewardsRepository(this._dio);

  final Dio _dio;

  Future<MkRewards> getRewards() async {
    try {
      final response = await _dio.get('/rewards');
      return MkRewards.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw e.error is ApiException ? e.error as ApiException : ApiException.fromDioException(e);
    }
  }

  /// Returns the updated [MkRewards] directly — no separate refetch needed.
  Future<MkRewards> redeem(String catalogId) async {
    try {
      final response = await _dio.post('/rewards/redeem', data: {'catalog_id': catalogId});
      return MkRewards.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw e.error is ApiException ? e.error as ApiException : ApiException.fromDioException(e);
    }
  }
}
