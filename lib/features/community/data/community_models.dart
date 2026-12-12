/// Mirrors mk-backend's CommunityPostPublic/CommunityPostCommentPublic
/// (see app/schemas.py, app/routers/community.py) - admin-authored posts
/// only (see app/models.py's CommunityPost docstring: modeled on
/// YouTube's Community tab, customers can only like/comment, never create
/// a top-level post).
class MkCommunityPost {
  const MkCommunityPost({
    required this.id,
    required this.body,
    this.imageUrls = const [],
    required this.authorName,
    required this.likeCount,
    required this.likedByMe,
    required this.commentCount,
    required this.createdAt,
  });

  final int id;
  final String body;
  final List<String> imageUrls;
  final String authorName;
  final int likeCount;
  final bool likedByMe;
  final int commentCount;
  final DateTime createdAt;

  factory MkCommunityPost.fromJson(Map<String, dynamic> json) => MkCommunityPost(
        id: json['id'] as int,
        body: json['body'] as String,
        imageUrls: (json['image_urls'] as List<dynamic>?)?.cast<String>() ?? const [],
        authorName: json['author_name'] as String,
        likeCount: json['like_count'] as int,
        likedByMe: json['liked_by_me'] as bool? ?? false,
        commentCount: json['comment_count'] as int,
        createdAt: DateTime.parse(json['created_at'] as String),
      );

  MkCommunityPost copyWith({bool? likedByMe, int? likeCount, int? commentCount}) => MkCommunityPost(
        id: id,
        body: body,
        imageUrls: imageUrls,
        authorName: authorName,
        likeCount: likeCount ?? this.likeCount,
        likedByMe: likedByMe ?? this.likedByMe,
        commentCount: commentCount ?? this.commentCount,
        createdAt: createdAt,
      );
}

class MkCommunityPostList {
  const MkCommunityPostList({required this.total, required this.items});

  final int total;
  final List<MkCommunityPost> items;

  factory MkCommunityPostList.fromJson(Map<String, dynamic> json) => MkCommunityPostList(
        total: json['total'] as int,
        items: (json['items'] as List<dynamic>)
            .map((p) => MkCommunityPost.fromJson(p as Map<String, dynamic>))
            .toList(),
      );
}

class MkCommunityComment {
  const MkCommunityComment({
    required this.id,
    required this.body,
    required this.commenterName,
    required this.createdAt,
  });

  final int id;
  final String body;
  final String commenterName;
  final DateTime createdAt;

  factory MkCommunityComment.fromJson(Map<String, dynamic> json) => MkCommunityComment(
        id: json['id'] as int,
        body: json['body'] as String,
        commenterName: json['commenter_name'] as String,
        createdAt: DateTime.parse(json['created_at'] as String),
      );
}
