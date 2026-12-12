import 'package:dio/dio.dart';

import '../../../core/network/api_exception.dart';
import 'facets_models.dart';
import 'product_models.dart';
import 'store_models.dart';

/// Talks to mk-backend's /products, /products/{id}, /products/{id}/market,
/// and /stores endpoints (app/routers/products.py, app/routers/stores.py).
class ProductsRepository {
  ProductsRepository(this._dio);

  final Dio _dio;

  Future<MkProductList> listProducts({
    String? query,
    String? category,
    String? subCategory,
    String? plantType,
    String? size,
    required String storeSlug,
    String sort = 'relevance',
    int limit = 24,
    int offset = 0,
    bool hideOutOfStock = false,
    bool hideUnpriced = false,
    String? brand,
    bool craftOnly = false,
    bool ontarioGrownOnly = false,
    double? maxPrice,
    double? thcMin,
    double? thcMax,
  }) async {
    try {
      final response = await _dio.get('/products', queryParameters: {
        'store': storeSlug,
        'sort': sort,
        'limit': limit,
        'offset': offset,
        if (query != null && query.isNotEmpty) 'q': query,
        'category': ?category,
        'sub_category': ?subCategory,
        'plant_type': ?plantType,
        'size': ?size,
        'hide_out_of_stock': hideOutOfStock,
        'hide_unpriced': hideUnpriced,
        'brand': ?brand,
        if (craftOnly) 'craft': true,
        if (ontarioGrownOnly) 'ontario_grown': true,
        'max_price': ?maxPrice,
        'thc_min': ?thcMin,
        'thc_max': ?thcMax,
      });
      return MkProductList.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw e.error is ApiException ? e.error as ApiException : ApiException.fromDioException(e);
    }
  }

  /// Backs the Shop screen's step funnel - `sub_categories` is unscoped
  /// (every category/sub_category pair in the catalogue, regardless of
  /// `category`/`subCategory` passed here), but `plant_types`/`sizes` are
  /// both scoped by whatever's passed - see mk-backend's product_facets()
  /// docstring for why only those two are.
  Future<MkProductFacets> getFacets({String? category, String? subCategory, String? plantType}) async {
    try {
      final response = await _dio.get('/products/facets', queryParameters: {
        'category': ?category,
        'sub_category': ?subCategory,
        'plant_type': ?plantType,
      });
      return MkProductFacets.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw e.error is ApiException ? e.error as ApiException : ApiException.fromDioException(e);
    }
  }

  Future<MkProduct> getProduct(int id, {required String storeSlug}) async {
    try {
      final response = await _dio.get('/products/$id', queryParameters: {'store': storeSlug});
      return MkProduct.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw e.error is ApiException ? e.error as ApiException : ApiException.fromDioException(e);
    }
  }

  Future<MkProductMarket> getProductMarket(int id) async {
    try {
      final response = await _dio.get('/products/$id/market');
      return MkProductMarket.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw e.error is ApiException ? e.error as ApiException : ApiException.fromDioException(e);
    }
  }

  Future<MkMarketSavingsSummary> getMarketSavingsSummary() async {
    try {
      final response = await _dio.get('/products/market-savings-summary');
      return MkMarketSavingsSummary.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw e.error is ApiException ? e.error as ApiException : ApiException.fromDioException(e);
    }
  }
}

class StoresRepository {
  StoresRepository(this._dio);

  final Dio _dio;

  Future<List<MkStore>> listStores() async {
    try {
      final response = await _dio.get('/stores');
      final items = (response.data as Map<String, dynamic>)['items'] as List<dynamic>;
      return items.map((s) => MkStore.fromJson(s as Map<String, dynamic>)).toList();
    } on DioException catch (e) {
      throw e.error is ApiException ? e.error as ApiException : ApiException.fromDioException(e);
    }
  }
}
