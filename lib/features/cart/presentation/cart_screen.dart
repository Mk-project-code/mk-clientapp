import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/mk_colors.dart';
import '../../../core/theme/mk_text.dart';
import '../../../core/widgets/mk_screen_header.dart';
import '../application/cart_controller.dart';
import '../data/cart_models.dart';

/// Screen 5 of the UX/UI mockup ("Cart").
///
/// Scope note: the mockup's price-change notice and 30g possession-limit
/// check aren't shown — mk-backend enforces neither yet (only a flat
/// per-line quantity cap; see app/routers/cart.py's MAX_QTY_PER_LINE),
/// so there is no real data to surface for either. Points/accessory
/// suggestions are Stage 5 (Rewards) territory.
class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cartAsync = ref.watch(cartControllerProvider);

    return Scaffold(
      backgroundColor: MkColors.cream,
      body: SafeArea(
        child: Column(
          children: [
            const MkScreenHeader(title: 'Cart'),
            Expanded(
              child: cartAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, stackTrace) => Center(child: Text('Could not load your cart.', style: MkText.body)),
                data: (cart) {
                  if (cart == null || cart.items.isEmpty) {
                    return Center(child: Text('Your cart is empty.', style: MkText.body));
                  }
                  return Column(
                    children: [
                      Expanded(
                        child: ListView(
                          padding: const EdgeInsets.all(16),
                          children: [
                            Text('${cart.store.name} · ${cart.itemCount} item${cart.itemCount == 1 ? '' : 's'}',
                                style: MkText.caption),
                            const SizedBox(height: 10),
                            for (final item in cart.items) _CartLine(item: item),
                          ],
                        ),
                      ),
                      _CartSummary(cart: cart),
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

/// mk-backend caps a line at 50 (see MAX_QTY_PER_LINE in app/routers/cart.py)
/// and treats qty <= 0 as "remove the line" (UpdateCartItemRequest's
/// docstring) — mirrored here so inline edits match what the server
/// will actually accept.
const int _kMaxQtyPerLine = 50;

class _CartLine extends ConsumerStatefulWidget {
  const _CartLine({required this.item});

  final MkCartItem item;

  @override
  ConsumerState<_CartLine> createState() => _CartLineState();
}

class _CartLineState extends ConsumerState<_CartLine> {
  bool _editing = false;
  late final TextEditingController _qtyController = TextEditingController(text: '${widget.item.qty}');
  late final FocusNode _focusNode = FocusNode()..addListener(_onFocusChange);

  @override
  void dispose() {
    // Explicit unfocus before dispose (not just dispose() alone) - a
    // focused FocusNode being torn down mid-edit (e.g. switching bottom
    // nav tabs while this field still has focus) doesn't reliably tell
    // the platform to close the keyboard, confirmed live: it could be
    // left stuck open on whatever screen you navigated to, with no field
    // there to unfocus it from. unfocus() forces that synchronously
    // before the node goes away.
    _focusNode.unfocus();
    _focusNode.dispose();
    _qtyController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(_CartLine oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Keep the field in sync when qty changes via the +/- buttons instead
    // of this field, so a later tap-to-edit doesn't show a stale value.
    if (!_editing && widget.item.qty != oldWidget.item.qty) {
      _qtyController.text = '${widget.item.qty}';
    }
  }

  void _onFocusChange() {
    if (!_focusNode.hasFocus && _editing) _commit();
  }

  void _commit() {
    final qty = int.tryParse(_qtyController.text);
    setState(() => _editing = false);
    if (qty == null || qty == widget.item.qty) {
      _qtyController.text = '${widget.item.qty}';
      return;
    }
    ref.read(cartControllerProvider.notifier).updateQty(widget.item.product.id, qty.clamp(0, _kMaxQtyPerLine));
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final controller = ref.read(cartControllerProvider.notifier);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              width: 56,
              height: 56,
              child: item.product.imageUrl == null
                  ? Container(color: MkColors.cream)
                  : CachedNetworkImage(imageUrl: item.product.imageUrl!, fit: BoxFit.contain),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.product.productName, style: MkText.h3.copyWith(fontSize: 14)),
                Text(item.product.size ?? '', style: MkText.caption),
                const SizedBox(height: 6),
                Row(
                  children: [
                    _QtyButton(icon: Icons.remove, onTap: () => controller.updateQty(item.product.id, item.qty - 1)),
                    _editing
                        ? SizedBox(
                            width: 40,
                            child: TextField(
                              controller: _qtyController,
                              focusNode: _focusNode,
                              autofocus: true,
                              keyboardType: TextInputType.number,
                              textAlign: TextAlign.center,
                              style: MkText.body.copyWith(fontWeight: FontWeight.w700),
                              decoration: const InputDecoration(isDense: true, contentPadding: EdgeInsets.symmetric(vertical: 4)),
                              onSubmitted: (_) => _commit(),
                            ),
                          )
                        : InkWell(
                            borderRadius: BorderRadius.circular(6),
                            onTap: () => setState(() => _editing = true),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              child: Text('${item.qty}', style: MkText.body.copyWith(fontWeight: FontWeight.w700)),
                            ),
                          ),
                    _QtyButton(icon: Icons.add, onTap: () => controller.updateQty(item.product.id, item.qty + 1)),
                    const Spacer(),
                    Text(
                      item.lineTotal == null ? '' : '\$${item.lineTotal!.toStringAsFixed(2)}',
                      style: MkText.price(fontSize: 14),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QtyButton extends StatelessWidget {
  const _QtyButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(border: Border.all(color: MkColors.lightGray), borderRadius: BorderRadius.circular(6)),
        child: Icon(icon, size: 14),
      ),
    );
  }
}

class _CartSummary extends StatelessWidget {
  const _CartSummary({required this.cart});
  final MkCart cart;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
      decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: MkColors.lightGray))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text('Subtotal', style: MkText.body),
              const Spacer(),
              Text('\$${cart.subtotal.toStringAsFixed(2)}', style: MkText.price(fontSize: 16)),
            ],
          ),
          const SizedBox(height: 4),
          Text('Tax and any delivery fee are calculated at checkout.', style: MkText.caption),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () => context.push('/checkout'),
            child: const Text('Continue to checkout'),
          ),
        ],
      ),
    );
  }
}
