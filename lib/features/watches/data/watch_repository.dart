import 'package:dio/dio.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/network/json_utils.dart';
import '../../shop/data/product_models.dart';

/// Mirrors mk-backend's WatchPublic (app/schemas.py). `threshold` is a
/// Decimal on the backend — parsed via parseDecimal, not a bare `num`
/// cast (see json_utils.dart's doc comment on why that throws).
class MkWatch {
  const MkWatch({required this.id, required this.product, this.threshold, required this.createdAt});

  final int id;
  final MkProduct product;
  final double? threshold;
  final DateTime createdAt;

  factory MkWatch.fromJson(Map<String, dynamic> json) => MkWatch(
        id: json['id'] as int,
        product: MkProduct.fromJson(json['product'] as Map<String, dynamic>),
        threshold: parseDecimal(json['threshold']),
        createdAt: DateTime.parse(json['created_at'] as String),
      );
}

/// Talks to mk-backend's /watches endpoints (app/routers/watches.py). A
/// null threshold means "notify on any restock", matching the backend's
/// own semantics (see mk-backend README's `price_watches` note).
class WatchRepository {
  WatchRepository(this._dio);

  final Dio _dio;

  Future<List<MkWatch>> list() async {
    try {
      final response = await _dio.get('/watches');
      return _parse(response);
    } on DioException catch (e) {
      throw e.error is ApiException ? e.error as ApiException : ApiException.fromDioException(e);
    }
  }

  Future<List<MkWatch>> add(int productId, {double? threshold}) async {
    try {
      final response = await _dio.post('/watches', data: {
        'product_id': productId,
        'threshold': ?threshold,
      });
      return _parse(response);
    } on DioException catch (e) {
      throw e.error is ApiException ? e.error as ApiException : ApiException.fromDioException(e);
    }
  }

  Future<List<MkWatch>> remove(int watchId) async {
    try {
      final response = await _dio.delete('/watches/$watchId');
      return _parse(response);
    } on DioException catch (e) {
      throw e.error is ApiException ? e.error as ApiException : ApiException.fromDioException(e);
    }
  }

  List<MkWatch> _parse(Response response) {
    final items = (response.data as Map<String, dynamic>)['items'] as List<dynamic>;
    return items.map((w) => MkWatch.fromJson(w as Map<String, dynamic>)).toList();
  }
}
