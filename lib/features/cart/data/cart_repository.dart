import 'package:dio/dio.dart';

import '../../../core/network/api_exception.dart';
import 'cart_models.dart';

/// Talks to mk-backend's /cart endpoints (app/routers/cart.py). Every
/// call is scoped to one store slug — MK's cart is store-bound by design
/// (see mk-backend README's `carts` note), never cross-store.
class CartRepository {
  CartRepository(this._dio);

  final Dio _dio;

  Future<MkCart> getCart({required String storeSlug}) async {
    try {
      final response = await _dio.get('/cart', queryParameters: {'store': storeSlug});
      return MkCart.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw e.error is ApiException ? e.error as ApiException : ApiException.fromDioException(e);
    }
  }

  Future<MkCart> addItem({required String storeSlug, required int productId, int qty = 1}) async {
    try {
      final response = await _dio.post('/cart/items', data: {
        'store': storeSlug,
        'product_id': productId,
        'qty': qty,
      });
      return MkCart.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw e.error is ApiException ? e.error as ApiException : ApiException.fromDioException(e);
    }
  }

  /// qty <= 0 removes the line (mirrors mk-backend's own semantics for
  /// PATCH /cart/items/{product_id} — see UpdateCartItemRequest's docstring).
  Future<MkCart> updateItemQty({required String storeSlug, required int productId, required int qty}) async {
    try {
      final response = await _dio.patch('/cart/items/$productId', data: {'store': storeSlug, 'qty': qty});
      return MkCart.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw e.error is ApiException ? e.error as ApiException : ApiException.fromDioException(e);
    }
  }

  Future<MkCart> removeItem({required String storeSlug, required int productId}) async {
    try {
      final response = await _dio.delete('/cart/items/$productId', queryParameters: {'store': storeSlug});
      return MkCart.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw e.error is ApiException ? e.error as ApiException : ApiException.fromDioException(e);
    }
  }
}
