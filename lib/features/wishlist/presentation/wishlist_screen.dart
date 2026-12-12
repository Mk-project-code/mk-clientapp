import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/mk_colors.dart';
import '../../../core/theme/mk_text.dart';
import '../../../core/widgets/mk_screen_header.dart';
import '../application/wishlist_controller.dart';
import '../data/wishlist_repository.dart';

/// Saved products — mirrors mk-frontend's pages/account/wishlist.js
/// (app/routers/wishlist.py).
class WishlistScreen extends ConsumerWidget {
  const WishlistScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wishlistAsync = ref.watch(wishlistControllerProvider);

    return Scaffold(
      backgroundColor: MkColors.cream,
      body: SafeArea(
        child: Column(
          children: [
            const MkScreenHeader(title: 'Saved products'),
            Expanded(
              child: wishlistAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, s) => Center(child: Text('Could not load your saved products.', style: MkText.body)),
                data: (items) {
                  if (items.isEmpty) {
                    return Center(child: Text('Nothing saved yet.', style: MkText.body));
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: items.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 10),
                    itemBuilder: (context, index) => _WishlistRow(item: items[index]),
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

class _WishlistRow extends ConsumerWidget {
  const _WishlistRow({required this.item});
  final MkWishlistItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final product = item.product;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => context.push('/products/${product.id}'),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                width: 52,
                height: 52,
                child: product.imageUrl == null
                    ? Container(color: MkColors.cream)
                    : CachedNetworkImage(imageUrl: product.imageUrl!, fit: BoxFit.contain),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(product.productName, style: MkText.h3.copyWith(fontSize: 13), maxLines: 2, overflow: TextOverflow.ellipsis),
                  Text(
                    product.retailPriceCad == null ? 'Price unavailable' : '\$${product.retailPriceCad!.toStringAsFixed(2)}',
                    style: MkText.price(fontSize: 14),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: () => ref.read(wishlistControllerProvider.notifier).toggle(product.id),
              icon: const Icon(Icons.favorite, color: MkColors.red, size: 20),
            ),
          ],
        ),
      ),
    );
  }
}
