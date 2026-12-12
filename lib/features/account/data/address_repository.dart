import 'package:dio/dio.dart';

import '../../../core/network/api_exception.dart';
import 'address_models.dart';

/// Talks to mk-backend's /addresses endpoints (app/routers/addresses.py).
/// Every mutation returns the full updated list — no separate refetch.
class AddressRepository {
  AddressRepository(this._dio);

  final Dio _dio;

  Future<List<MkAddress>> list() => _get();

  Future<List<MkAddress>> add({
    required String label,
    required String address,
    required String postalCode,
    String? unitNumber,
    String? buzzerCode,
    bool isDefault = false,
  }) {
    return _mutate(() => _dio.post('/addresses', data: {
          'label': label,
          'address': address,
          'postal_code': postalCode,
          'unit_number': ?unitNumber,
          'buzzer_code': ?buzzerCode,
          'is_default': isDefault,
        }));
  }

  Future<List<MkAddress>> update(
    int id, {
    String? label,
    String? address,
    String? postalCode,
    String? unitNumber,
    String? buzzerCode,
    bool? isDefault,
  }) {
    return _mutate(() => _dio.patch('/addresses/$id', data: {
          'label': ?label,
          'address': ?address,
          'postal_code': ?postalCode,
          'unit_number': ?unitNumber,
          'buzzer_code': ?buzzerCode,
          'is_default': ?isDefault,
        }));
  }

  Future<List<MkAddress>> remove(int id) {
    return _mutate(() => _dio.delete('/addresses/$id'));
  }

  /// Autofill-as-you-type suggestions (GET /geocode/search) - the caller
  /// is responsible for debouncing, same as mk-frontend's
  /// AddressAutocomplete.js.
  Future<List<MkAddressSuggestion>> search(String query) async {
    try {
      final response = await _dio.get('/geocode/search', queryParameters: {'q': query});
      final items = (response.data as Map<String, dynamic>)['items'] as List<dynamic>;
      return items.map((s) => MkAddressSuggestion.fromJson(s as Map<String, dynamic>)).toList();
    } on DioException catch (e) {
      throw e.error is ApiException ? e.error as ApiException : ApiException.fromDioException(e);
    }
  }

  Future<List<MkAddress>> _get() async {
    try {
      final response = await _dio.get('/addresses');
      return _parse(response);
    } on DioException catch (e) {
      throw e.error is ApiException ? e.error as ApiException : ApiException.fromDioException(e);
    }
  }

  Future<List<MkAddress>> _mutate(Future<Response> Function() call) async {
    try {
      return _parse(await call());
    } on DioException catch (e) {
      throw e.error is ApiException ? e.error as ApiException : ApiException.fromDioException(e);
    }
  }

  List<MkAddress> _parse(Response response) {
    final items = (response.data as Map<String, dynamic>)['items'] as List<dynamic>;
    return items.map((a) => MkAddress.fromJson(a as Map<String, dynamic>)).toList();
  }
}
