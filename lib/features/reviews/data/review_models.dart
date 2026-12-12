/// Mirrors mk-backend's ProductReviewPublic/ProductReviewsResponse (see
/// app/schemas.py and app/routers/products.py's get_product_reviews) -
/// verified-purchase reviews, pre-moderated but the author sees their own
/// (is_mine) immediately as if already published, same as mk-frontend's
/// pages/products/[id].js.
class MkProductReview {
  const MkProductReview({
    required this.id,
    required this.rating,
    this.title,
    required this.body,
    required this.reviewerName,
    required this.createdAt,
    this.isMine = false,
  });

  final int id;
  final int rating;
  final String? title;
  final String body;
  final String reviewerName;
  final DateTime createdAt;
  final bool isMine;

  factory MkProductReview.fromJson(Map<String, dynamic> json) => MkProductReview(
        id: json['id'] as int,
        rating: json['rating'] as int,
        title: json['title'] as String?,
        body: json['body'] as String,
        reviewerName: json['reviewer_name'] as String,
        createdAt: DateTime.parse(json['created_at'] as String),
        isMine: json['is_mine'] as bool? ?? false,
      );
}

class MkProductReviewsResponse {
  const MkProductReviewsResponse({
    required this.averageRating,
    required this.reviewCount,
    required this.canReview,
    required this.reviews,
  });

  final double? averageRating;
  final int reviewCount;
  final bool canReview;
  final List<MkProductReview> reviews;

  factory MkProductReviewsResponse.fromJson(Map<String, dynamic> json) => MkProductReviewsResponse(
        averageRating: (json['average_rating'] as num?)?.toDouble(),
        reviewCount: json['review_count'] as int,
        canReview: json['can_review'] as bool,
        reviews: (json['reviews'] as List<dynamic>)
            .map((r) => MkProductReview.fromJson(r as Map<String, dynamic>))
            .toList(),
      );
}
