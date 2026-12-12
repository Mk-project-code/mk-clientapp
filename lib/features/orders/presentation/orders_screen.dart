import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/mk_colors.dart';
import '../../../core/theme/mk_text.dart';
import '../../../core/widgets/mk_screen_header.dart';
import '../../cart/application/cart_controller.dart';
import '../../rewards/application/rewards_controller.dart';
import '../application/orders_controller.dart';
import '../data/order_models.dart';

/// Matches pages/account/orders.js exactly: a points-earned summary line,
/// expandable order cards (tap to reveal items + Reorder + Track order),
/// real per-status chip colors, and a proper empty state — not the flat,
/// non-interactive list an earlier version of this screen had.
class OrdersScreen extends ConsumerWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersAsync = ref.watch(ordersListProvider);
    final rewardsAsync = ref.watch(rewardsControllerProvider);

    return Scaffold(
      backgroundColor: MkColors.cream,
      body: SafeArea(
        child: Column(
          children: [
            const MkScreenHeader(title: 'Orders & Receipts', showBackButton: false),
            Expanded(
              child: ordersAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, stackTrace) => Center(child: Text('Could not load your orders.', style: MkText.body)),
                data: (orders) {
                  if (orders.isEmpty) {
                    return _EmptyOrders(onStartShopping: () => context.go(MkRoutes.shop));
                  }
                  return ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      rewardsAsync.when(
                        loading: () => const SizedBox.shrink(),
                        error: (e, s) => const SizedBox.shrink(),
                        data: (rewards) => Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Text(
                            'Points earned: ${rewards.pointsBalance} pts (≈ \$${rewards.pointsValue.toStringAsFixed(2)})',
                            style: MkText.bodySmall.copyWith(fontSize: 13, color: MkColors.darkGray),
                          ),
                        ),
                      ),
                      for (final order in orders)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _OrderCard(order: order),
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Matches lib/statusChips.js's orderStatusChip exactly: "preparing"
/// reads as in-progress/amber, "cancelled" as a stop/red, everything else
/// (placed, delivered, picked_up, out_for_delivery, ready_for_pickup) as
/// a normal on-track teal — not a single color regardless of status.
({Color bg, Color fg}) _statusChipColors(String status) {
  if (status == 'preparing') return (bg: MkColors.amberBg, fg: MkColors.amber);
  if (status == 'cancelled') return (bg: MkColors.redBg, fg: MkColors.red);
  return (bg: MkColors.tealTint, fg: MkColors.teal700);
}

class _OrderCard extends ConsumerStatefulWidget {
  const _OrderCard({required this.order});
  final MkOrder order;

  @override
  ConsumerState<_OrderCard> createState() => _OrderCardState();
}

class _OrderCardState extends ConsumerState<_OrderCard> {
  bool _expanded = false;
  bool _reordering = false;

  Future<void> _reorder() async {
    setState(() => _reordering = true);
    try {
      await ref.read(cartControllerProvider.notifier).reorder(widget.order.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Available items added to your cart')),
        );
      }
    } finally {
      if (mounted) setState(() => _reordering = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final chip = _statusChipColors(order.status);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: MkColors.lightGray),
        boxShadow: [BoxShadow(color: MkColors.deepNavy.withValues(alpha: 0.06), blurRadius: 2, offset: const Offset(0, 1))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipOval(
                  child: SizedBox(
                    width: 36,
                    height: 36,
                    child: order.items.isNotEmpty && order.items.first.imageUrl != null
                        ? CachedNetworkImage(imageUrl: order.items.first.imageUrl!, fit: BoxFit.cover)
                        : Container(
                            color: MkColors.tealTint,
                            alignment: Alignment.center,
                            child: const Icon(Icons.inventory_2_outlined, size: 16, color: MkColors.teal700),
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${order.orderNumber} · ${_formatDate(order.placedAt)}', style: MkText.body.copyWith(fontSize: 14, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(
                        '${order.items.length} item${order.items.length == 1 ? '' : 's'} · ${order.fulfilment == 'delivery' ? 'Delivery' : 'Pickup'}',
                        style: MkText.caption.copyWith(fontSize: 12, fontWeight: FontWeight.w400, color: MkColors.darkGray),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('\$${order.total.toStringAsFixed(2)}', style: MkText.price(fontSize: 14)),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(color: chip.bg, borderRadius: BorderRadius.circular(999)),
                      child: Text(order.statusLabel, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: chip.fg)),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (_expanded) ...[
            const SizedBox(height: 12),
            const Divider(height: 1, color: MkColors.hairline),
            const SizedBox(height: 12),
            for (final item in order.items)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: SizedBox(
                        width: 28,
                        height: 28,
                        child: item.imageUrl != null
                            ? CachedNetworkImage(imageUrl: item.imageUrl!, fit: BoxFit.cover)
                            : Container(color: MkColors.cream),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: Text('${item.productName} ×${item.qty}', style: MkText.bodySmall.copyWith(fontSize: 12.5))),
                    Text('\$${item.lineTotal.toStringAsFixed(2)}', style: MkText.bodySmall.copyWith(fontSize: 12.5)),
                  ],
                ),
              ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: _reordering ? null : _reorder,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                      textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                    ),
                    child: _reordering
                        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Text('Reorder', maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => context.push(MkRoutes.order(order.id)),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                      textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                    ),
                    icon: const Icon(Icons.local_shipping_outlined, size: 15),
                    label: const Text('Track order', maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  String _formatDate(DateTime d) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${months[d.month - 1]} ${d.day}';
  }
}

class _EmptyOrders extends StatelessWidget {
  const _EmptyOrders({required this.onStartShopping});
  final VoidCallback onStartShopping;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: const BoxDecoration(color: MkColors.tealTint, shape: BoxShape.circle),
              alignment: Alignment.center,
              child: const Icon(Icons.inventory_2_outlined, size: 28, color: MkColors.teal700),
            ),
            const SizedBox(height: 16),
            Text('No orders yet', style: MkText.h3),
            const SizedBox(height: 6),
            Text(
              'Your placed orders and receipts will show up here.',
              textAlign: TextAlign.center,
              style: MkText.bodySmall.copyWith(color: MkColors.darkGray),
            ),
            const SizedBox(height: 20),
            ElevatedButton(onPressed: onStartShopping, child: const Text('Start shopping')),
          ],
        ),
      ),
    );
  }
}
