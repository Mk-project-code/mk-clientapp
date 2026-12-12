import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/providers.dart';
import '../../orders/application/orders_controller.dart';
import '../../orders/data/order_models.dart';
import '../../shop/application/shop_providers.dart';
import '../data/cart_models.dart';
import '../data/cart_repository.dart';

final cartRepositoryProvider = Provider<CartRepository>((ref) {
  return CartRepository(ref.watch(apiClientProvider));
});

/// The active store's cart. Re-fetches whenever [selectedStoreProvider]
/// changes — matches mk-backend's store-bound cart model (a cart belongs
/// to exactly one store; switching stores means a different cart).
final cartControllerProvider = AsyncNotifierProvider<CartController, MkCart?>(CartController.new);

class CartController extends AsyncNotifier<MkCart?> {
  CartRepository get _repository => ref.read(cartRepositoryProvider);

  Future<String?> _storeSlug() async {
    final store = await ref.read(selectedStoreProvider.future);
    return store?.slug;
  }

  @override
  Future<MkCart?> build() async {
    final slug = await _storeSlug();
    if (slug == null) return null;
    return _repository.getCart(storeSlug: slug);
  }

  /// Mutations below deliberately don't set state to AsyncLoading before
  /// awaiting the request — cart_screen.dart's `.when(loading: ...)` shows
  /// a full-screen spinner for that state, which wiped the whole list on
  /// every tap. Leaving the previous cart in state while the request is
  /// in flight keeps the list visible and swaps in the new cart on success.
  Future<void> addItem(int productId, {int qty = 1}) async {
    final slug = await _storeSlug();
    if (slug == null) return;
    state = await AsyncValue.guard(() => _repository.addItem(storeSlug: slug, productId: productId, qty: qty));
  }

  Future<void> updateQty(int productId, int qty) async {
    final slug = await _storeSlug();
    if (slug == null) return;
    state = await AsyncValue.guard(() => _repository.updateItemQty(storeSlug: slug, productId: productId, qty: qty));
  }

  Future<void> removeItem(int productId) async {
    final slug = await _storeSlug();
    if (slug == null) return;
    state = await AsyncValue.guard(() => _repository.removeItem(storeSlug: slug, productId: productId));
  }

  /// Matches pages/account/orders.js's reorder() — adds a past order's
  /// still-purchasable items to the active store's cart.
  Future<void> reorder(int orderId) async {
    final slug = await _storeSlug();
    if (slug == null) return;
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => ref.read(ordersRepositoryProvider).reorder(orderId, storeSlug: slug));
  }
}

/// Checkout submission state — separate from [CartController] since a
/// successful checkout produces an [MkOrder], not an [MkCart].
class CheckoutController extends AsyncNotifier<MkOrder?> {
  @override
  Future<MkOrder?> build() async => null;

  Future<void> placeOrder({
    required String storeSlug,
    required String fulfilment,
    String? fulfilmentSlot,
    required String contactName,
    required String contactEmail,
    String? contactPhone,
    String? deliveryAddress,
    String? deliveryPostal,
    String? deliveryUnitNumber,
    String? deliveryBuzzerCode,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => ref.read(ordersRepositoryProvider).createOrder(
          storeSlug: storeSlug,
          fulfilment: fulfilment,
          fulfilmentSlot: fulfilmentSlot,
          contactName: contactName,
          contactEmail: contactEmail,
          contactPhone: contactPhone,
          deliveryAddress: deliveryAddress,
          deliveryPostal: deliveryPostal,
          deliveryUnitNumber: deliveryUnitNumber,
          deliveryBuzzerCode: deliveryBuzzerCode,
        ));
    // A successful checkout empties the cart server-side (see
    // CreateOrderRequest's docstring) — refresh local cart state, and
    // the order list so the new order appears without a manual refresh.
    if (state.hasValue && state.value != null) {
      ref.invalidate(cartControllerProvider);
      ref.invalidate(ordersListProvider);
    }
  }
}

final checkoutControllerProvider = AsyncNotifierProvider<CheckoutController, MkOrder?>(CheckoutController.new);
