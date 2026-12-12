import 'package:dio/dio.dart';

import '../../../core/network/api_exception.dart';
import 'journal_models.dart';

/// Talks to mk-backend's /journal endpoints (app/routers/journal.py).
class JournalRepository {
  JournalRepository(this._dio);

  final Dio _dio;

  Future<List<MkJournalEntry>> list() async {
    try {
      final response = await _dio.get('/journal');
      return _parse(response);
    } on DioException catch (e) {
      throw e.error is ApiException ? e.error as ApiException : ApiException.fromDioException(e);
    }
  }

  Future<List<MkJournalEntry>> add({
    int? productId,
    String? strainName,
    String? effects,
    int? rating,
    String? notes,
  }) async {
    try {
      final response = await _dio.post('/journal', data: {
        'product_id': ?productId,
        'strain_name': ?strainName,
        'effects': ?effects,
        'rating': ?rating,
        'notes': ?notes,
      });
      return _parse(response);
    } on DioException catch (e) {
      throw e.error is ApiException ? e.error as ApiException : ApiException.fromDioException(e);
    }
  }

  Future<List<MkJournalEntry>> remove(int id) async {
    try {
      final response = await _dio.delete('/journal/$id');
      return _parse(response);
    } on DioException catch (e) {
      throw e.error is ApiException ? e.error as ApiException : ApiException.fromDioException(e);
    }
  }

  List<MkJournalEntry> _parse(Response response) {
    final items = (response.data as Map<String, dynamic>)['items'] as List<dynamic>;
    return items.map((e) => MkJournalEntry.fromJson(e as Map<String, dynamic>)).toList();
  }
}
