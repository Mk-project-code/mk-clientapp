import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/providers.dart';
import '../data/order_models.dart';
import '../data/orders_repository.dart';

final ordersRepositoryProvider = Provider<OrdersRepository>((ref) {
  return OrdersRepository(ref.watch(apiClientProvider));
});

/// Order history, newest first — see OrdersRepository.listOrders.
/// autoDispose + invalidated after a successful checkout (see
/// features/cart/application/cart_controller.dart's CheckoutController)
/// so a freshly placed order appears without a manual refresh.
final ordersListProvider = FutureProvider.autoDispose<List<MkOrder>>((ref) {
  return ref.watch(ordersRepositoryProvider).listOrders();
});

final orderDetailProvider = FutureProvider.autoDispose.family<MkOrder, int>((ref, orderId) {
  return ref.watch(ordersRepositoryProvider).getOrder(orderId);
});
