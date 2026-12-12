import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/providers.dart';
import '../data/community_models.dart';
import '../data/community_repository.dart';

final communityRepositoryProvider = Provider<CommunityRepository>((ref) {
  return CommunityRepository(ref.watch(apiClientProvider));
});

const _feedPageSize = 20;

class MkCommunityFeedState {
  const MkCommunityFeedState({required this.items, required this.total});
  final List<MkCommunityPost> items;
  final int total;

  bool get hasMore => items.length < total;
}

/// Owns the feed's pages + each post's like state, so a like toggle on
/// the feed screen updates in place instead of refetching the whole list
/// - mirrors wishlist_controller.dart's toggle() shape (optimistic
/// update, AsyncValue.guard, revert on failure), just against a specific
/// item in a list instead of the whole state.
///
/// Not autoDispose, same as wishlist/watches - but unlike those (only
/// ever mutated by the signed-in customer's own actions, so cached state
/// never goes stale on its own), new posts here come from staff on a
/// totally different client (the web admin dashboard). CommunityFeedScreen
/// calls refresh() on entry so the feed doesn't keep showing whatever was
/// cached from the first visit, possibly hours of staff posts out of date.
class CommunityFeedController extends AsyncNotifier<MkCommunityFeedState> {
  CommunityRepository get _repository => ref.read(communityRepositoryProvider);

  @override
  Future<MkCommunityFeedState> build() async {
    final page = await _repository.listPosts(limit: _feedPageSize, offset: 0);
    return MkCommunityFeedState(items: page.items, total: page.total);
  }

  /// Re-fetches page one from scratch - called when the feed screen is
  /// (re)entered, see this class's own doc comment for why that matters
  /// here specifically.
  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final page = await _repository.listPosts(limit: _feedPageSize, offset: 0);
      return MkCommunityFeedState(items: page.items, total: page.total);
    });
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasMore) return;
    final page = await _repository.listPosts(limit: _feedPageSize, offset: current.items.length);
    state = AsyncData(MkCommunityFeedState(items: [...current.items, ...page.items], total: page.total));
  }

  Future<void> toggleLike(int postId) async {
    final current = state.value;
    if (current == null) return;
    final index = current.items.indexWhere((p) => p.id == postId);
    if (index == -1) return;

    final original = current.items[index];
    final optimistic = original.copyWith(
      likedByMe: !original.likedByMe,
      likeCount: original.likeCount + (original.likedByMe ? -1 : 1),
    );
    state = AsyncData(MkCommunityFeedState(items: [...current.items]..[index] = optimistic, total: current.total));

    try {
      final confirmed = original.likedByMe ? await _repository.unlike(postId) : await _repository.like(postId);
      final latest = state.value;
      if (latest == null) return;
      final latestIndex = latest.items.indexWhere((p) => p.id == postId);
      if (latestIndex == -1) return;
      state = AsyncData(MkCommunityFeedState(items: [...latest.items]..[latestIndex] = confirmed, total: latest.total));
    } catch (_) {
      final latest = state.value;
      if (latest == null) return;
      final latestIndex = latest.items.indexWhere((p) => p.id == postId);
      if (latestIndex == -1) return;
      state = AsyncData(MkCommunityFeedState(items: [...latest.items]..[latestIndex] = original, total: latest.total));
    }
  }
}

final communityFeedControllerProvider = AsyncNotifierProvider<CommunityFeedController, MkCommunityFeedState>(
  CommunityFeedController.new,
);

final communityPostDetailProvider = FutureProvider.autoDispose.family<MkCommunityPost, int>((ref, postId) {
  return ref.watch(communityRepositoryProvider).getPost(postId);
});

final communityPostCommentsProvider = FutureProvider.autoDispose.family<List<MkCommunityComment>, int>((ref, postId) {
  return ref.watch(communityRepositoryProvider).getComments(postId);
});
