import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/mk_colors.dart';
import '../../../core/theme/mk_text.dart';
import '../../../core/widgets/mk_screen_header.dart';
import '../../cart/application/cart_controller.dart';
import '../../reviews/application/reviews_providers.dart';
import '../../reviews/data/review_models.dart';
import '../../watches/application/watch_controller.dart';
import '../../wishlist/application/wishlist_controller.dart';
import '../application/shop_providers.dart';
import '../data/product_models.dart';
import 'product_display.dart';
import 'shop_screen.dart' show ProductCard;

/// Matches pages/products/[id].js's real feature set, not just the UX
/// mockup's screen 4: real description, product facts, LOW/MEDIAN/HIGH
/// price-market stats, Similar products and Compatible accessories rails
/// — all previously missing from this screen entirely.
///
/// Two deliberate departures from web, both because the real data/tooling
/// doesn't exist on this app yet:
///   - No competitor map view (web's Leaflet-based "Map" tab) — the table
///     view already shows the same real offers.
///   - No "price history · last 90 days" chart — mk-backend has no
///     customer-facing historical price series endpoint (only the admin
///     market desk does), so this only shows real current offers, never a
///     fabricated trend line.
class ProductDetailScreen extends ConsumerWidget {
  const ProductDetailScreen({required this.productId, super.key});

  final int productId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productAsync = ref.watch(productDetailProvider(productId));

    return Scaffold(
      backgroundColor: MkColors.cream,
      body: SafeArea(
        child: Column(
          children: [
            const MkScreenHeader(),
            Expanded(
              child: productAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, stackTrace) => Center(child: Text('Could not load this product.', style: MkText.body)),
                data: (product) => _ProductBody(product: product),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductBody extends ConsumerStatefulWidget {
  const _ProductBody({required this.product});

  final MkProduct product;

  @override
  ConsumerState<_ProductBody> createState() => _ProductBodyState();
}

class _ProductBodyState extends ConsumerState<_ProductBody> {
  late int? _selectedVariantId = widget.product.variantOptions.isEmpty ? null : widget.product.id;
  int _qty = 1;

  double? get _price {
    if (_selectedVariantId == widget.product.id || _selectedVariantId == null) {
      return widget.product.retailPriceCad;
    }
    final variant = widget.product.variantOptions.firstWhere((v) => v.id == _selectedVariantId);
    return variant.retailPriceCad;
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final marketAsync = ref.watch(productMarketProvider(product.id));
    final similarAsync = ref.watch(similarProductsProvider(product.id));
    final accessoriesAsync = ref.watch(accessoryProductsProvider);
    final wishlistState = ref.watch(wishlistControllerProvider);
    final watchState = ref.watch(watchControllerProvider);
    final compareSelected = ref.watch(compareSelectionProvider).contains(product.id);

    final stock = stockMeta(product);
    final isAccessory = product.category == 'Accessories';
    final thcLabel = isAccessory ? null : potencyRange(product.thcMin, product.thcMax);
    final cbdLabel = isAccessory ? null : potencyRange(product.cbdMin, product.cbdMax);
    final hasPrice = _price != null;
    final isOutOfStock = stock.label == 'Out of stock';
    final addDisabled = product.isDelisted || !hasPrice || isOutOfStock;
    final unitPrice = hasPrice && product.netWeight != null ? (_price! / product.netWeight!).toStringAsFixed(2) : null;
    final total = hasPrice ? (_price! * _qty).toStringAsFixed(2) : null;
    String addLabel = 'Not priced yet';
    if (product.isDelisted) {
      addLabel = 'Unavailable · recalled';
    } else if (isOutOfStock) {
      addLabel = 'Out of stock';
    } else if (hasPrice) {
      addLabel = 'Add to cart · \$$total';
    }

    return Stack(
      children: [
        ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 110),
          children: [
            AspectRatio(
              aspectRatio: 1.1,
              child: Container(
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                padding: const EdgeInsets.all(20),
                child: product.imageUrl == null
                    ? const SizedBox.shrink()
                    : CachedNetworkImage(imageUrl: product.imageUrl!, fit: BoxFit.contain),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              [product.brand, product.category].whereType<String>().join(' · '),
              style: MkText.caption.copyWith(fontSize: 12, fontWeight: FontWeight.w600, color: MkColors.darkGray),
            ),
            const SizedBox(height: 4),
            Text(product.productName, style: MkText.h1.copyWith(fontSize: 24)),
            const SizedBox(height: 4),
            Text(
              [if (product.plantType != null) 'Producer-declared ${product.plantType}', product.size]
                  .whereType<String>()
                  .join(' · '),
              style: MkText.bodySmall.copyWith(fontSize: 13, color: MkColors.darkGray),
            ),
            if (product.variantOptions.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text('Package', style: MkText.caption),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _PackageOption(
                    label: product.size ?? 'Standard',
                    price: product.retailPriceCad,
                    selected: _selectedVariantId == product.id,
                    isDelisted: product.isDelisted,
                    onTap: () => setState(() => _selectedVariantId = product.id),
                  ),
                  for (final variant in product.variantOptions)
                    _PackageOption(
                      label: variant.size ?? 'Package',
                      price: variant.retailPriceCad,
                      selected: _selectedVariantId == variant.id,
                      isDelisted: variant.isDelisted,
                      onTap: () => setState(() => _selectedVariantId = variant.id),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 18),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(hasPrice ? '\$${_price!.toStringAsFixed(2)}' : 'Not priced yet', style: MkText.price(fontSize: 28)),
                if (unitPrice != null) ...[
                  const SizedBox(width: 8),
                  Text('\$$unitPrice/g', style: MkText.bodySmall.copyWith(fontSize: 13, color: MkColors.darkGray)),
                ],
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Container(width: 8, height: 8, decoration: BoxDecoration(color: stock.color, shape: BoxShape.circle)),
                const SizedBox(width: 8),
                Text(stock.label, style: MkText.bodySmall.copyWith(fontSize: 13, fontWeight: FontWeight.w600)),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _ActionLink(
                  icon: isWishlisted(wishlistState, product.id) ? Icons.favorite : Icons.favorite_border,
                  label: isWishlisted(wishlistState, product.id) ? 'Saved' : 'Save',
                  color: isWishlisted(wishlistState, product.id) ? MkColors.red : MkColors.darkGray,
                  onTap: () => ref.read(wishlistControllerProvider.notifier).toggle(product.id),
                ),
                _ActionLink(
                  icon: compareSelected ? Icons.check_circle : Icons.compare_arrows,
                  label: compareSelected ? 'Added to compare' : 'Compare',
                  color: compareSelected ? MkColors.teal : MkColors.darkGray,
                  onTap: () => ref.read(compareSelectionProvider.notifier).toggle(product.id),
                ),
                _ActionLink(
                  icon: isWatched(watchState, product.id) ? Icons.notifications_active : Icons.notifications_none,
                  label: isWatched(watchState, product.id) ? 'Watching' : 'Watch price',
                  color: MkColors.teal,
                  onTap: isWatched(watchState, product.id)
                      ? null
                      : () => ref.read(watchControllerProvider.notifier).addWatch(product.id),
                ),
              ],
            ),
            if (!isAccessory && (thcLabel != null || cbdLabel != null || (product.terpenes?.isNotEmpty ?? false) || product.netWeight != null)) ...[
              const SizedBox(height: 22),
              _FactCard(
                title: 'Cannabinoids & terpenes',
                rows: [
                  if (thcLabel != null) ('THC range', thcLabel),
                  if (cbdLabel != null) ('CBD range', cbdLabel),
                  if (product.terpenes?.isNotEmpty ?? false) ('Terpene', product.terpenes!),
                  if (product.netWeight != null) ('Net weight', '${product.netWeight}'),
                ],
              ),
            ],
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Description & source', style: MkText.h3),
                  const SizedBox(height: 10),
                  Text(
                    (product.longDescription?.isNotEmpty ?? false)
                        ? plainTextDescription(product.longDescription!)
                        : (product.shortDescription?.isNotEmpty ?? false)
                            ? plainTextDescription(product.shortDescription!)
                            : 'No description available.',
                    style: MkText.bodySmall.copyWith(fontSize: 13, height: 1.6, color: MkColors.darkGray),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _FactCard(
              title: 'Product facts',
              rows: [
                ('Format', product.subCategory ?? product.category ?? '—'),
                if (product.size != null) ('Size', product.size!),
                ('OCS SKU', product.ocsItemNumber),
              ],
            ),
            const SizedBox(height: 22),
            Text('Price market', style: MkText.h3),
            const SizedBox(height: 10),
            marketAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (e, s) => Text('Could not load nearby prices.', style: MkText.bodySmall),
              data: (market) {
                if (market.offers.isEmpty) {
                  return Text('No comparison available yet for this product.', style: MkText.bodySmall);
                }
                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (market.low != null && market.median != null && market.high != null)
                        Row(
                          children: [
                            Expanded(child: _MarketStat(label: 'LOW', value: market.low!, color: MkColors.teal700)),
                            Expanded(child: _MarketStat(label: 'MEDIAN', value: market.median!, color: MkColors.charcoal)),
                            Expanded(child: _MarketStat(label: 'HIGH', value: market.high!, color: MkColors.charcoal)),
                          ],
                        ),
                      const SizedBox(height: 14),
                      for (final offer in market.offers.take(8))
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(offer.store.name, style: MkText.body.copyWith(fontSize: 13, fontWeight: FontWeight.w700)),
                                    Text(
                                      offer.distanceKm != null ? '${offer.distanceKm!.toStringAsFixed(1)} km' : (offer.store.city ?? '—'),
                                      style: MkText.caption.copyWith(fontSize: 11, color: MkColors.mutedGray),
                                    ),
                                  ],
                                ),
                              ),
                              Text('\$${offer.price.toStringAsFixed(2)}', style: MkText.price(fontSize: 14)),
                            ],
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 22),
            _ReviewsSection(productId: product.id),
            similarAsync.when(
              loading: () => const SizedBox.shrink(),
              error: (e, s) => const SizedBox.shrink(),
              data: (items) {
                if (items.isEmpty) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 28),
                  child: _ProductRail(title: 'Similar products', products: items),
                );
              },
            ),
            accessoriesAsync.when(
              loading: () => const SizedBox.shrink(),
              error: (e, s) => const SizedBox.shrink(),
              data: (items) {
                if (items.isEmpty) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 28),
                  child: _ProductRail(title: 'Compatible accessories', products: items),
                );
              },
            ),
          ],
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: MkColors.lightGray)),
            ),
            child: Row(
              children: [
                _QtyStepper(
                  qty: _qty,
                  onChanged: (next) => setState(() => _qty = next),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: addDisabled
                        ? null
                        : () {
                            ref.read(cartControllerProvider.notifier).addItem(product.id, qty: _qty);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Added ${product.productName} to cart')),
                            );
                          },
                    child: Text(addLabel, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ActionLink extends StatelessWidget {
  const _ActionLink({required this.icon, required this.label, required this.color, required this.onTap});
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 5),
            Text(label, style: MkText.bodySmall.copyWith(fontSize: 12.5, fontWeight: FontWeight.w600, color: color)),
          ],
        ),
      ),
    );
  }
}

class _FactCard extends StatelessWidget {
  const _FactCard({required this.title, required this.rows});
  final String title;
  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: MkText.h3),
          const SizedBox(height: 10),
          for (var i = 0; i < rows.length; i++)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: i == rows.length - 1
                  ? null
                  : const BoxDecoration(border: Border(bottom: BorderSide(color: MkColors.lightGray))),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(rows[i].$1, style: MkText.bodySmall.copyWith(fontSize: 13, color: MkColors.darkGray)),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Text(
                      rows[i].$2,
                      textAlign: TextAlign.right,
                      style: MkText.bodySmall.copyWith(fontSize: 13, fontWeight: FontWeight.w700, color: MkColors.charcoal),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _MarketStat extends StatelessWidget {
  const _MarketStat({required this.label, required this.value, required this.color});
  final String label;
  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: MkText.caption.copyWith(fontSize: 11, fontWeight: FontWeight.w600, color: MkColors.darkGray)),
        const SizedBox(height: 2),
        Text('\$${value.toStringAsFixed(2)}', style: MkText.price(fontSize: 16).copyWith(color: color)),
      ],
    );
  }
}

/// Matches pages/products/[id].js's Reviews card: verified-purchase only
/// (can_review comes back true from GET /products/{id}/reviews only when
/// this customer has a real delivered/picked-up order for this product -
/// see mk-backend's _eligible_order_item_for_review), and a submitted
/// review renders immediately with no visible "pending" state - same
/// "feels instant" rule as web.
class _ReviewsSection extends ConsumerStatefulWidget {
  const _ReviewsSection({required this.productId});
  final int productId;

  @override
  ConsumerState<_ReviewsSection> createState() => _ReviewsSectionState();
}

class _ReviewsSectionState extends ConsumerState<_ReviewsSection> {
  bool _showForm = false;
  int _rating = 5;
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_bodyController.text.trim().isEmpty) return;
    setState(() => _submitting = true);
    try {
      await ref.read(submitReviewControllerProvider.notifier).submit(
            widget.productId,
            rating: _rating,
            title: _titleController.text.trim().isEmpty ? null : _titleController.text.trim(),
            body: _bodyController.text.trim(),
          );
      final result = ref.read(submitReviewControllerProvider);
      if (result.hasError) {
        if (mounted) {
          final message = result.error is ApiException ? (result.error! as ApiException).message : "Couldn't submit your review.";
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
        }
        return;
      }
      ref.invalidate(productReviewsProvider(widget.productId));
      if (mounted) {
        setState(() {
          _showForm = false;
          _titleController.clear();
          _bodyController.clear();
          _rating = 5;
        });
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Thanks for your review!')));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final reviewsAsync = ref.watch(productReviewsProvider(widget.productId));

    return reviewsAsync.when(
      loading: () => const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Center(child: CircularProgressIndicator())),
      error: (e, s) => const SizedBox.shrink(),
      data: (data) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('Reviews', style: MkText.h3),
                const Spacer(),
                if (data.reviewCount > 0) ...[
                  _StarRow(rating: data.averageRating!.round()),
                  const SizedBox(width: 6),
                  Text(
                    '${data.averageRating} (${data.reviewCount})',
                    style: MkText.bodySmall.copyWith(fontWeight: FontWeight.w700),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 10),
            if (data.canReview && !_showForm)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: OutlinedButton(onPressed: () => setState(() => _showForm = true), child: const Text('Write a review')),
              ),
            if (_showForm)
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: MkColors.cream, borderRadius: BorderRadius.circular(12)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var n = 1; n <= 5; n++)
                          IconButton(
                            onPressed: () => setState(() => _rating = n),
                            icon: Icon(n <= _rating ? Icons.star : Icons.star_border, color: MkColors.amber),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                          ),
                      ],
                    ),
                    TextField(controller: _titleController, decoration: const InputDecoration(hintText: 'Title (optional)')),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _bodyController,
                      maxLines: 3,
                      decoration: const InputDecoration(hintText: 'Share your experience with this product…'),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        ElevatedButton(
                          onPressed: _submitting ? null : _submit,
                          child: Text(_submitting ? 'Submitting…' : 'Submit review'),
                        ),
                        const SizedBox(width: 8),
                        TextButton(onPressed: () => setState(() => _showForm = false), child: const Text('Cancel')),
                      ],
                    ),
                  ],
                ),
              ),
            if (data.reviews.isEmpty)
              Text(
                data.canReview ? 'No reviews yet — be the first to share your experience.' : 'No reviews yet.',
                style: MkText.bodySmall.copyWith(color: MkColors.darkGray),
              )
            else
              for (final r in data.reviews) _ReviewTile(review: r),
          ],
        );
      },
    );
  }
}

class _StarRow extends StatelessWidget {
  const _StarRow({required this.rating, this.size = 14});
  final int rating;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var n = 1; n <= 5; n++) Icon(n <= rating ? Icons.star : Icons.star_border, size: size, color: MkColors.amber),
      ],
    );
  }
}

class _ReviewTile extends StatelessWidget {
  const _ReviewTile({required this.review});
  final MkProductReview review;

  static const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _StarRow(rating: review.rating, size: 13),
              const SizedBox(width: 8),
              Text(review.reviewerName, style: MkText.caption.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(width: 6),
              Text(
                '${_months[review.createdAt.month - 1]} ${review.createdAt.day}, ${review.createdAt.year}',
                style: MkText.caption.copyWith(color: MkColors.mutedGray),
              ),
            ],
          ),
          if (review.title != null) ...[
            const SizedBox(height: 2),
            Text(review.title!, style: MkText.bodySmall.copyWith(fontWeight: FontWeight.w700)),
          ],
          const SizedBox(height: 2),
          Text(review.body, style: MkText.bodySmall.copyWith(color: MkColors.darkGray)),
        ],
      ),
    );
  }
}

class _ProductRail extends StatelessWidget {
  const _ProductRail({required this.title, required this.products});
  final String title;
  final List<MkProduct> products;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: MkText.h3),
        const SizedBox(height: 10),
        // A Row in a horizontal SingleChildScrollView sizes itself to its
        // tallest child automatically — unlike a height-constrained
        // ListView.separated, which needs that height guessed up front
        // and either overflows (guessed too small) or leaves dead space
        // (guessed too large). compact: true (ProductCard.js's own
        // leaner rail variant — no stock row/variant chips/floating
        // heart) still keeps these shorter than the Shop grid's full
        // card, but correctness no longer depends on guessing right.
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < products.length; i++) ...[
                if (i > 0) const SizedBox(width: 12),
                SizedBox(
                  width: 180,
                  child: ProductCard(product: products[i], compact: true),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _PackageOption extends StatelessWidget {
  const _PackageOption({
    required this.label,
    required this.price,
    required this.selected,
    required this.isDelisted,
    required this.onTap,
  });

  final String label;
  final double? price;
  final bool selected;
  final bool isDelisted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: isDelisted ? null : onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? MkColors.tealTint : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: selected ? MkColors.teal : MkColors.lightGray, width: selected ? 1.5 : 1),
        ),
        child: Column(
          children: [
            Text(label, style: MkText.bodySmall.copyWith(fontWeight: FontWeight.w700)),
            Text(
              isDelisted ? 'Unavailable' : (price == null ? '—' : '\$${price!.toStringAsFixed(2)}'),
              style: MkText.caption,
            ),
          ],
        ),
      ),
    );
  }
}

// mk-backend caps a cart line at 50 (MAX_QTY_PER_LINE, app/routers/cart.py)
// - mirrored here so the stepper/inline edit can't drive qty past what
// addItem() would actually accept.
const int _kMaxQtyPerLine = 50;

class _QtyStepper extends StatefulWidget {
  const _QtyStepper({required this.qty, required this.onChanged});
  final int qty;
  final ValueChanged<int> onChanged;

  @override
  State<_QtyStepper> createState() => _QtyStepperState();
}

class _QtyStepperState extends State<_QtyStepper> {
  bool _editing = false;
  late final TextEditingController _qtyController = TextEditingController(text: '${widget.qty}');
  late final FocusNode _focusNode = FocusNode()..addListener(_onFocusChange);

  @override
  void dispose() {
    // See cart_screen.dart's _CartLineState.dispose() - same "stuck
    // keyboard after navigating away mid-edit" fix, same cause (this is
    // the PDP's own tap-quantity-to-edit field).
    _focusNode.unfocus();
    _focusNode.dispose();
    _qtyController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(_QtyStepper oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_editing && widget.qty != oldWidget.qty) {
      _qtyController.text = '${widget.qty}';
    }
  }

  void _onFocusChange() {
    if (!_focusNode.hasFocus && _editing) _commit();
  }

  void _commit() {
    final qty = int.tryParse(_qtyController.text);
    setState(() => _editing = false);
    if (qty == null || qty < 1) {
      _qtyController.text = '${widget.qty}';
      return;
    }
    widget.onChanged(qty.clamp(1, _kMaxQtyPerLine));
  }

  @override
  Widget build(BuildContext context) {
    final qty = widget.qty;
    return Container(
      decoration: BoxDecoration(border: Border.all(color: MkColors.lightGray), borderRadius: BorderRadius.circular(10)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            onPressed: qty > 1 ? () => widget.onChanged(qty - 1) : null,
            icon: const Icon(Icons.remove, size: 18),
          ),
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
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                    child: Text('$qty', style: MkText.body.copyWith(fontWeight: FontWeight.w700)),
                  ),
                ),
          IconButton(
            onPressed: qty < _kMaxQtyPerLine ? () => widget.onChanged(qty + 1) : null,
            icon: const Icon(Icons.add, size: 18),
          ),
        ],
      ),
    );
  }
}
