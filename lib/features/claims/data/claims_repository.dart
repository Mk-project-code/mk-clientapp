import 'package:dio/dio.dart';

import '../../../core/network/api_exception.dart';
import 'claim_models.dart';

/// Talks to mk-backend's /claims endpoints (app/routers/claims.py).
class ClaimsRepository {
  ClaimsRepository(this._dio);

  final Dio _dio;

  Future<List<String>> reasonCodes() async {
    try {
      final response = await _dio.get('/claims/reason-codes');
      return (response.data as List<dynamic>).cast<String>();
    } on DioException catch (e) {
      throw e.error is ApiException ? e.error as ApiException : ApiException.fromDioException(e);
    }
  }

  Future<List<MkClaimEligibleItem>> eligibleItems() async {
    try {
      final response = await _dio.get('/claims/eligible-items');
      final items = (response.data as Map<String, dynamic>)['items'] as List<dynamic>;
      return items.map((i) => MkClaimEligibleItem.fromJson(i as Map<String, dynamic>)).toList();
    } on DioException catch (e) {
      throw e.error is ApiException ? e.error as ApiException : ApiException.fromDioException(e);
    }
  }

  /// Returns the uploaded photo's URL - the caller attaches it to the
  /// claim via createClaim's photos list afterward, same two-step upload-
  /// then-submit flow mk-frontend's claims form uses.
  Future<String> uploadPhoto(String filePath) async {
    try {
      final form = FormData.fromMap({'file': await MultipartFile.fromFile(filePath)});
      final response = await _dio.post('/claims/upload-photo', data: form);
      return (response.data as Map<String, dynamic>)['url'] as String;
    } on DioException catch (e) {
      throw e.error is ApiException ? e.error as ApiException : ApiException.fromDioException(e);
    }
  }

  Future<MkClaim> createClaim({
    required int orderItemId,
    required String reasonCode,
    required int units,
    required String lotNumber,
    String? additionalComments,
    required String productPhotoUrl,
    required String packagingPhotoUrl,
  }) async {
    try {
      final response = await _dio.post('/claims', data: {
        'order_item_id': orderItemId,
        'reason_code': reasonCode,
        'units': units,
        'lot_number': lotNumber,
        'additional_comments': ?additionalComments,
        'photos': [
          {'photo_type': 'product', 'url': productPhotoUrl},
          {'photo_type': 'packaging', 'url': packagingPhotoUrl},
        ],
      });
      return MkClaim.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw e.error is ApiException ? e.error as ApiException : ApiException.fromDioException(e);
    }
  }

  Future<List<MkClaimListItem>> listClaims() async {
    try {
      final response = await _dio.get('/claims');
      final items = (response.data as Map<String, dynamic>)['items'] as List<dynamic>;
      return items.map((c) => MkClaimListItem.fromJson(c as Map<String, dynamic>)).toList();
    } on DioException catch (e) {
      throw e.error is ApiException ? e.error as ApiException : ApiException.fromDioException(e);
    }
  }

  Future<MkClaim> getClaim(int id) async {
    try {
      final response = await _dio.get('/claims/$id');
      return MkClaim.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw e.error is ApiException ? e.error as ApiException : ApiException.fromDioException(e);
    }
  }
}
