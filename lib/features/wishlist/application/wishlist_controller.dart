import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/providers.dart';
import '../data/wishlist_repository.dart';

final wishlistRepositoryProvider = Provider<WishlistRepository>((ref) {
  return WishlistRepository(ref.watch(apiClientProvider));
});

final wishlistControllerProvider = AsyncNotifierProvider<WishlistController, List<MkWishlistItem>>(
  WishlistController.new,
);

class WishlistController extends AsyncNotifier<List<MkWishlistItem>> {
  WishlistRepository get _repository => ref.read(wishlistRepositoryProvider);

  @override
  Future<List<MkWishlistItem>> build() => _repository.list();

  Future<void> toggle(int productId) async {
    final current = state.value ?? const [];
    final alreadySaved = current.any((i) => i.product.id == productId);
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => alreadySaved ? _repository.remove(productId) : _repository.add(productId),
    );
  }
}

/// Convenience lookup so product cards/PDP can show a filled vs. outline
/// heart without each one re-fetching the whole list.
bool isWishlisted(AsyncValue<List<MkWishlistItem>> state, int productId) {
  return state.value?.any((i) => i.product.id == productId) ?? false;
}
