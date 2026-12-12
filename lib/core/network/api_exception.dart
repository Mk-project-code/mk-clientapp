import 'package:dio/dio.dart';

/// A DioException translated into something a screen can show directly,
/// instead of every feature re-parsing Dio's error shape and
/// mk-backend's `{"detail": "..."}` FastAPI error body itself.
class ApiException implements Exception {
  ApiException({required this.message, this.statusCode});

  final String message;
  final int? statusCode;

  bool get isUnauthorized => statusCode == 401;
  bool get isForbidden => statusCode == 403;
  bool get isNotFound => statusCode == 404;
  bool get isNetworkError => statusCode == null;

  factory ApiException.fromDioException(DioException e) {
    final status = e.response?.statusCode;
    final data = e.response?.data;

    // FastAPI's HTTPException body shape: {"detail": "..."} — see e.g.
    // security.py's too_many_recent_failures, rewards.py's 400s.
    final detail = data is Map && data['detail'] is String ? data['detail'] as String : null;

    if (detail != null) {
      return ApiException(message: detail, statusCode: status);
    }

    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return ApiException(message: 'The connection timed out. Check your network and try again.');
      case DioExceptionType.connectionError:
        return ApiException(message: "Can't reach MontKailash right now. Check your connection.");
      default:
        return ApiException(
          message: status != null ? 'Something went wrong (error $status).' : 'Something went wrong.',
          statusCode: status,
        );
    }
  }

  @override
  String toString() => message;
}
