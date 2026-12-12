import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/mk_colors.dart';
import '../../../core/theme/mk_text.dart';
import '../../../core/widgets/mk_screen_header.dart';
import '../application/shop_providers.dart';
import 'product_display.dart';

/// Minimal compare view — one row per product the customer selected on
/// Screen 3, showing price/THC/CBD/format side by side. The mockup's
/// fuller compare layout (Screen 3's "Compare" affordance) can grow this
/// later; this is the real data wired end-to-end, not a placeholder.
class CompareScreen extends ConsumerWidget {
  const CompareScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedIds = ref.watch(compareSelectionProvider);

    return Scaffold(
      backgroundColor: MkColors.cream,
      body: SafeArea(
        child: Column(
          children: [
            const MkScreenHeader(title: 'Compare'),
            Expanded(
              child: selectedIds.isEmpty
                  ? Center(child: Text('No products selected to compare.', style: MkText.body))
                  : ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                for (final id in selectedIds)
                  Consumer(
                    builder: (context, ref, _) {
                      final productAsync = ref.watch(productDetailProvider(id));
                      return productAsync.when(
                        loading: () => const Padding(
                          padding: EdgeInsets.symmetric(vertical: 16),
                          child: LinearProgressIndicator(),
                        ),
                        error: (e, s) => const SizedBox.shrink(),
                        data: (product) => Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: SizedBox(
                                  width: 56,
                                  height: 56,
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
                                    Text(product.productName, style: MkText.h3),
                                    Text(
                                      '${product.brand ?? ''} · ${product.size ?? ''}',
                                      style: MkText.caption,
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      product.retailPriceCad == null
                                          ? 'Price unavailable'
                                          : '\$${product.retailPriceCad!.toStringAsFixed(2)}',
                                      style: MkText.price(fontSize: 16),
                                    ),
                                    if (pricePerGram(product) != null)
                                      Text('\$${pricePerGram(product)!.toStringAsFixed(2)}/g', style: MkText.caption.copyWith(color: MkColors.darkGray)),
                                    // Accessories (grinders, papers, etc.) aren't cannabis
                                    // products - the OCS catalogue import encodes their "not
                                    // applicable" THC/CBD as a literal 0/0 rather than blank,
                                    // so this excludes them here too instead of showing a
                                    // meaningless "THC 0.00-0.00%" row.
                                    if (product.category != 'Accessories' && (potencyRange(product.thcMin, product.thcMax) != null || potencyRange(product.cbdMin, product.cbdMax) != null)) ...[
                                      const SizedBox(height: 6),
                                      if (potencyRange(product.thcMin, product.thcMax) != null)
                                        Text('THC ${potencyRange(product.thcMin, product.thcMax)}', style: MkText.bodySmall),
                                      if (potencyRange(product.cbdMin, product.cbdMax) != null)
                                        Text('CBD ${potencyRange(product.cbdMin, product.cbdMax)}', style: MkText.bodySmall),
                                    ],
                                  ],
                                ),
                              ),
                              IconButton(
                                onPressed: () => ref.read(compareSelectionProvider.notifier).toggle(id),
                                icon: const Icon(Icons.close),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
              ],
            ),
            ),
          ],
        ),
      ),
    );
  }
}
