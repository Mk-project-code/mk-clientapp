import 'package:dio/dio.dart';

import '../../../core/network/api_exception.dart';
import 'review_models.dart';

/// Talks to mk-backend's GET/POST /products/{id}/reviews
/// (app/routers/products.py).
class ReviewsRepository {
  ReviewsRepository(this._dio);

  final Dio _dio;

  Future<MkProductReviewsResponse> getReviews(int productId) async {
    try {
      final response = await _dio.get('/products/$productId/reviews');
      return MkProductReviewsResponse.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw e.error is ApiException ? e.error as ApiException : ApiException.fromDioException(e);
    }
  }

  Future<MkProductReview> submitReview(
    int productId, {
    required int rating,
    String? title,
    required String body,
  }) async {
    try {
      final response = await _dio.post('/products/$productId/reviews', data: {
        'rating': rating,
        'title': ?title,
        'body': body,
      });
      return MkProductReview.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw e.error is ApiException ? e.error as ApiException : ApiException.fromDioException(e);
    }
  }
}
