import 'package:dio/dio.dart';

import '../../../core/network/api_exception.dart';
import '../../cart/data/cart_models.dart';
import 'order_models.dart';

/// Talks to mk-backend's /orders endpoints (app/routers/orders.py).
class OrdersRepository {
  OrdersRepository(this._dio);

  final Dio _dio;

  /// Newest first, scoped to the signed-in user (require_user) — no
  /// pagination on the backend, so this is the full history in one call.
  Future<List<MkOrder>> listOrders() async {
    try {
      final response = await _dio.get('/orders');
      final items = (response.data as Map<String, dynamic>)['items'] as List<dynamic>;
      return items.map((o) => MkOrder.fromJson(o as Map<String, dynamic>)).toList();
    } on DioException catch (e) {
      throw e.error is ApiException ? e.error as ApiException : ApiException.fromDioException(e);
    }
  }

  Future<MkOrder> getOrder(int id) async {
    try {
      final response = await _dio.get('/orders/$id');
      return MkOrder.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw e.error is ApiException ? e.error as ApiException : ApiException.fromDioException(e);
    }
  }

  Future<MkOrder> createOrder({
    required String storeSlug,
    required String fulfilment, // 'delivery' | 'pickup'
    String? fulfilmentSlot,
    required String contactName,
    required String contactEmail,
    String? contactPhone,
    String? deliveryAddress,
    String? deliveryPostal,
    String? deliveryUnitNumber,
    String? deliveryBuzzerCode,
  }) async {
    try {
      final response = await _dio.post('/orders', data: {
        'store': storeSlug,
        'fulfilment': fulfilment,
        'contact_name': contactName,
        'contact_email': contactEmail,
        'fulfilment_slot': ?fulfilmentSlot,
        'contact_phone': ?contactPhone,
        'delivery_address': ?deliveryAddress,
        'delivery_postal': ?deliveryPostal,
        'delivery_unit_number': ?deliveryUnitNumber,
        'delivery_buzzer_code': ?deliveryBuzzerCode,
      });
      return MkOrder.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw e.error is ApiException ? e.error as ApiException : ApiException.fromDioException(e);
    }
  }

  /// Adds this order's still-purchasable items to the given store's cart
  /// (mk-backend silently skips anything delisted/out of stock rather
  /// than failing the whole reorder — see routers/orders.py's reorder()).
  Future<MkCart> reorder(int orderId, {required String storeSlug}) async {
    try {
      final response = await _dio.post('/orders/$orderId/reorder', data: {'store': storeSlug});
      return MkCart.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw e.error is ApiException ? e.error as ApiException : ApiException.fromDioException(e);
    }
  }
}
