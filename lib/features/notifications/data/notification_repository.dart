import 'package:dio/dio.dart';

import '../../../core/network/api_exception.dart';

/// Mirrors mk-backend's NotificationPublic (app/schemas.py). `type` is a
/// free-text string set by whichever backend mutation created it (e.g.
/// "points_earned", "price_drop") — rendered generically here rather
/// than mapped to a fixed enum, since the real set is backend-defined.
class MkNotification {
  const MkNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.createdAt,
    this.readAt,
  });

  final int id;
  final String type;
  final String title;
  final String body;
  final DateTime createdAt;
  final DateTime? readAt;

  bool get isUnread => readAt == null;

  factory MkNotification.fromJson(Map<String, dynamic> json) => MkNotification(
        id: json['id'] as int,
        type: json['type'] as String,
        title: json['title'] as String,
        body: json['body'] as String,
        createdAt: DateTime.parse(json['created_at'] as String),
        readAt: json['read_at'] == null ? null : DateTime.parse(json['read_at'] as String),
      );
}

class MkNotificationList {
  const MkNotificationList({required this.items, required this.unreadCount});

  final List<MkNotification> items;
  final int unreadCount;

  factory MkNotificationList.fromJson(Map<String, dynamic> json) => MkNotificationList(
        items: (json['items'] as List<dynamic>)
            .map((n) => MkNotification.fromJson(n as Map<String, dynamic>))
            .toList(),
        unreadCount: json['unread_count'] as int,
      );
}

/// Talks to mk-backend's /notifications endpoints
/// (app/routers/notifications.py). Every mutation returns the full
/// updated list + unread count — no separate refetch.
class NotificationRepository {
  NotificationRepository(this._dio);

  final Dio _dio;

  Future<MkNotificationList> list() async {
    try {
      final response = await _dio.get('/notifications');
      return MkNotificationList.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw e.error is ApiException ? e.error as ApiException : ApiException.fromDioException(e);
    }
  }

  Future<MkNotificationList> markRead(int id) async {
    try {
      final response = await _dio.post('/notifications/$id/read');
      return MkNotificationList.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw e.error is ApiException ? e.error as ApiException : ApiException.fromDioException(e);
    }
  }

  Future<MkNotificationList> markAllRead() async {
    try {
      final response = await _dio.post('/notifications/read-all');
      return MkNotificationList.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw e.error is ApiException ? e.error as ApiException : ApiException.fromDioException(e);
    }
  }
}
