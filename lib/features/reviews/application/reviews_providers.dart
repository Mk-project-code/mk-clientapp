import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/providers.dart';
import '../data/review_models.dart';
import '../data/reviews_repository.dart';

final reviewsRepositoryProvider = Provider<ReviewsRepository>((ref) {
  return ReviewsRepository(ref.watch(apiClientProvider));
});

final productReviewsProvider = FutureProvider.autoDispose.family<MkProductReviewsResponse, int>((ref, productId) {
  return ref.watch(reviewsRepositoryProvider).getReviews(productId);
});

/// Submission state for the "Write a review" form - separate from
/// [productReviewsProvider] since a successful submit produces a single
/// new [MkProductReview], not the whole list (the form invalidates the
/// list provider itself afterward to pick up the fresh can_review/reviews
/// state - see product_detail_screen.dart's _ReviewsSection).
class SubmitReviewController extends AsyncNotifier<MkProductReview?> {
  @override
  Future<MkProductReview?> build() async => null;

  Future<void> submit(int productId, {required int rating, String? title, required String body}) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(reviewsRepositoryProvider).submitReview(productId, rating: rating, title: title, body: body),
    );
  }
}

final submitReviewControllerProvider =
    AsyncNotifierProvider<SubmitReviewController, MkProductReview?>(SubmitReviewController.new);
