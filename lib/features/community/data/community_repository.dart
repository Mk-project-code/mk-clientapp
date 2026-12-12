import 'package:dio/dio.dart';

import '../../../core/network/api_exception.dart';
import 'community_models.dart';

/// Talks to mk-backend's /community/posts endpoints
/// (app/routers/community.py) - the customer-facing half only. Post
/// composition/deletion and comment moderation are web admin-only (see
/// app/routers/admin_community.py), no mobile equivalent, same split as
/// Claims' admin queue.
class CommunityRepository {
  CommunityRepository(this._dio);

  final Dio _dio;

  Future<MkCommunityPostList> listPosts({int limit = 20, int offset = 0}) async {
    try {
      final response = await _dio.get('/community/posts', queryParameters: {'limit': limit, 'offset': offset});
      return MkCommunityPostList.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw e.error is ApiException ? e.error as ApiException : ApiException.fromDioException(e);
    }
  }

  Future<MkCommunityPost> getPost(int postId) async {
    try {
      final response = await _dio.get('/community/posts/$postId');
      return MkCommunityPost.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw e.error is ApiException ? e.error as ApiException : ApiException.fromDioException(e);
    }
  }

  Future<MkCommunityPost> like(int postId) async {
    try {
      final response = await _dio.post('/community/posts/$postId/like');
      return MkCommunityPost.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw e.error is ApiException ? e.error as ApiException : ApiException.fromDioException(e);
    }
  }

  Future<MkCommunityPost> unlike(int postId) async {
    try {
      final response = await _dio.delete('/community/posts/$postId/like');
      return MkCommunityPost.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw e.error is ApiException ? e.error as ApiException : ApiException.fromDioException(e);
    }
  }

  Future<List<MkCommunityComment>> getComments(int postId) async {
    try {
      final response = await _dio.get('/community/posts/$postId/comments');
      final items = (response.data as Map<String, dynamic>)['items'] as List<dynamic>;
      return items.map((c) => MkCommunityComment.fromJson(c as Map<String, dynamic>)).toList();
    } on DioException catch (e) {
      throw e.error is ApiException ? e.error as ApiException : ApiException.fromDioException(e);
    }
  }

  Future<MkCommunityComment> createComment(int postId, String body) async {
    try {
      final response = await _dio.post('/community/posts/$postId/comments', data: {'body': body});
      return MkCommunityComment.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw e.error is ApiException ? e.error as ApiException : ApiException.fromDioException(e);
    }
  }
}
