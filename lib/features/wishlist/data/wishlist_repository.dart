import 'package:dio/dio.dart';

import '../../../core/network/api_exception.dart';
import '../../shop/data/product_models.dart';

/// Mirrors mk-backend's WishlistItemPublic (app/schemas.py).
class MkWishlistItem {
  const MkWishlistItem({required this.product, required this.createdAt});

  final MkProduct product;
  final DateTime createdAt;

  factory MkWishlistItem.fromJson(Map<String, dynamic> json) => MkWishlistItem(
        product: MkProduct.fromJson(json['product'] as Map<String, dynamic>),
        createdAt: DateTime.parse(json['created_at'] as String),
      );
}

/// Talks to mk-backend's /wishlist endpoints (app/routers/wishlist.py).
class WishlistRepository {
  WishlistRepository(this._dio);

  final Dio _dio;

  Future<List<MkWishlistItem>> list() async {
    try {
      final response = await _dio.get('/wishlist');
      return _parse(response);
    } on DioException catch (e) {
      throw e.error is ApiException ? e.error as ApiException : ApiException.fromDioException(e);
    }
  }

  Future<List<MkWishlistItem>> add(int productId) async {
    try {
      final response = await _dio.post('/wishlist', data: {'product_id': productId});
      return _parse(response);
    } on DioException catch (e) {
      throw e.error is ApiException ? e.error as ApiException : ApiException.fromDioException(e);
    }
  }

  Future<List<MkWishlistItem>> remove(int productId) async {
    try {
      final response = await _dio.delete('/wishlist/$productId');
      return _parse(response);
    } on DioException catch (e) {
      throw e.error is ApiException ? e.error as ApiException : ApiException.fromDioException(e);
    }
  }

  List<MkWishlistItem> _parse(Response response) {
    final items = (response.data as Map<String, dynamic>)['items'] as List<dynamic>;
    return items.map((i) => MkWishlistItem.fromJson(i as Map<String, dynamic>)).toList();
  }
}
