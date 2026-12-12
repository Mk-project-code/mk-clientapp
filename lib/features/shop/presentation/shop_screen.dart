import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/mk_colors.dart';
import '../../../core/theme/mk_text.dart';
import '../../cart/application/cart_controller.dart';
import '../../wishlist/application/wishlist_controller.dart';
import '../application/shop_providers.dart';
import '../data/product_models.dart';
import 'product_display.dart';
import 'shop_filters_sheet.dart';

/// Screen 3 of the UX/UI mockup ("Shop & search") — search, a small set
/// of practical filter chips, a store-scoped freshness note, a 2-up
/// product grid, and the compare tray.
///
/// Scope note: the mockup's fuller filter drawer (Filters·2 opening a
/// sheet with price/THC ranges, multi-select, etc.) is not built yet —
/// GET /products/facets exists on the backend but isn't wired into this
/// screen. The chips here map directly to real `category`/`plant_type`
/// query params, not placeholders.
class ShopScreen extends ConsumerWidget {
  const ShopScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final resultsAsync = ref.watch(shopResultsProvider);
    final storeAsync = ref.watch(selectedStoreProvider);
    final compareCount = ref.watch(compareSelectionProvider).length;
    final shopQuery = ref.watch(shopQueryProvider);

    return Scaffold(
      backgroundColor: MkColors.cream,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Row(
                children: [
                  Text('Shop', style: MkText.h1),
                  const Spacer(),
                  IconButton(
                    onPressed: () => showShopFiltersSheet(context),
                    icon: Badge(
                      // Small dot (no count - unlike Compare's badge,
                      // this isn't counting discrete selections) to show
                      // when any sheet filter is active, same role as
                      // web's filters-mobile-trigger teal dot.
                      smallSize: 7,
                      isLabelVisible: shopQuery.hasSheetFilters,
                      backgroundColor: MkColors.teal,
                      child: const Icon(Icons.tune),
                    ),
                  ),
                  IconButton(
                    onPressed: compareCount == 0 ? null : () => context.push('/compare'),
                    icon: Badge(
                      label: Text('$compareCount'),
                      isLabelVisible: compareCount > 0,
                      child: const Icon(Icons.balance_outlined),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              // Same visual treatment as Home's search bar, by explicit
              // request — one consistent search style across the whole
              // app rather than matching web's two different CSS classes
              // (.mk-search vs .mk-search-inline) per page: light-gray
              // pill fill, no border, no leading icon, a circular
              // search-icon affordance on the right.
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 0, 6, 0),
                decoration: BoxDecoration(color: MkColors.lightGray, borderRadius: BorderRadius.circular(999)),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        onChanged: (value) => ref.read(shopQueryProvider.notifier).setSearch(value),
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          isCollapsed: true,
                          filled: false,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(vertical: 10),
                          hintText: 'Search products, brands, formats…',
                          hintStyle: MkText.bodySmall.copyWith(fontSize: 13.5),
                        ),
                        style: MkText.bodySmall.copyWith(fontSize: 13.5, color: MkColors.charcoal),
                      ),
                    ),
                    const SizedBox(width: 6),
                    const SizedBox(
                      width: 32,
                      height: 32,
                      child: Center(child: Icon(Icons.search, size: 15, color: MkColors.darkGray)),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            const _ShopFunnel(),
            const SizedBox(height: 8),
            storeAsync.when(
              loading: () => const SizedBox.shrink(),
              error: (e, s) => const SizedBox.shrink(),
              data: (store) => store == null
                  ? const SizedBox.shrink()
                  : Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Row(
                        children: [
                          Icon(Icons.info_outline, size: 14, color: MkColors.mutedGray),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Prices and stock shown for ${store.name}.',
                              style: MkText.caption,
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: resultsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, stackTrace) =>
                    Center(child: Text('Could not load products.', style: MkText.body)),
                data: (results) {
                  if (results.items.isEmpty) {
                    return Center(child: Text('No products match your filters.', style: MkText.body));
                  }
                  // A 2-up grid of rows (not GridView.builder) — a fixed
                  // childAspectRatio forces every cell to the same guessed
                  // height, which either overflows (guessed too small, as
                  // happened repeatedly) or leaves dead space under
                  // shorter cards (guessed too large, as happened right
                  // after). Each Row here sizes itself to its own two
                  // cards' actual content instead, so correctness stops
                  // depending on guessing a number right at all.
                  final items = results.items;
                  final rowCount = (items.length / 2).ceil();
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    itemCount: rowCount,
                    separatorBuilder: (context, index) => const SizedBox(height: 12),
                    itemBuilder: (context, rowIndex) {
                      final firstIndex = rowIndex * 2;
                      final secondIndex = firstIndex + 1;
                      // IntrinsicHeight, not a bare Row with .stretch - this
                      // Row's own height comes from its children (it's
                      // inside an unbounded ListView, not a fixed-height
                      // parent), so asking children to "stretch to the
                      // Row's height" is circular and crashes layout
                      // ("BoxConstraints forces an infinite height",
                      // confirmed live). IntrinsicHeight measures both
                      // cards' natural heights first, takes the max, then
                      // gives every child that as a real, finite height -
                      // which .stretch can then fill. ProductCard's own
                      // Container already has `alignment: Alignment.
                      // topCenter` built for being handed a taller-than-
                      // content height (see its comment), so no change
                      // needed there.
                      return IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(child: ProductCard(product: items[firstIndex])),
                            const SizedBox(width: 12),
                            Expanded(
                              child: secondIndex < items.length ? ProductCard(product: items[secondIndex]) : const SizedBox.shrink(),
                            ),
                          ],
                        ),
                      );
                    },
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

/// The Shop screen's step-by-step funnel: category
/// -> sub-category -> plant type -> size -> product grid, hiding earlier
/// steps once you've moved past them, with any empty-count option left out
/// entirely rather than shown as a dead end. A breadcrumb row (shown once
/// anything's been picked) is this funnel's only way back - tapping a
/// crumb clears that step and everything after it.
class _ShopFunnel extends ConsumerWidget {
  const _ShopFunnel();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = ref.watch(shopQueryProvider);
    final controller = ref.read(shopQueryProvider.notifier);
    final step = shopFunnelStepFor(query);

    if (step == ShopFunnelStep.results) {
      // A plain search bypasses the funnel - no breadcrumb, no chip row,
      // straight to the grid below, same as before this redesign.
      return query.search.isNotEmpty ? const SizedBox.shrink() : _ShopBreadcrumb(query: query, controller: controller);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ShopBreadcrumb(query: query, controller: controller),
        if (query.category != null || query.subCategory != null || query.plantType != null) const SizedBox(height: 8),
        switch (step) {
          ShopFunnelStep.category => _CategoryStep(controller: controller),
          ShopFunnelStep.subCategory => _SubCategoryStep(query: query, controller: controller),
          ShopFunnelStep.plantType => _PlantTypeStep(query: query, controller: controller),
          ShopFunnelStep.size => _SizeStep(query: query, controller: controller),
          ShopFunnelStep.results => const SizedBox.shrink(),
        },
      ],
    );
  }
}

class _ShopBreadcrumb extends StatelessWidget {
  const _ShopBreadcrumb({required this.query, required this.controller});
  final ShopQuery query;
  final ShopQueryController controller;

  @override
  Widget build(BuildContext context) {
    final filter = topFilterFor(query.category);
    final subLabel = subCategoryLabelFor(filter, query.subCategory);
    final crumbs = <(String, ShopFunnelStep)>[
      if (query.category != null) (query.category!, ShopFunnelStep.category),
      if (subLabel != null) (subLabel, ShopFunnelStep.subCategory),
      if (query.plantType != null) (query.plantType!, ShopFunnelStep.plantType),
      if (query.size != null && query.size!.isNotEmpty) (query.size!, ShopFunnelStep.size),
    ];
    if (crumbs.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (final (label, step) in crumbs)
            InkWell(
              borderRadius: BorderRadius.circular(999),
              onTap: () => controller.goBackTo(step),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(color: MkColors.tealTint, borderRadius: BorderRadius.circular(999)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(label, style: MkText.caption.copyWith(fontWeight: FontWeight.w700, color: MkColors.teal700)),
                    const SizedBox(width: 4),
                    Icon(Icons.close, size: 13, color: MkColors.teal700),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CategoryStep extends ConsumerWidget {
  const _CategoryStep({required this.controller});
  final ShopQueryController controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final facetsAsync = ref.watch(shopGlobalFacetsProvider);
    return facetsAsync.when(
      loading: () => const SizedBox(height: 40, child: Center(child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)))),
      error: (e, s) => const SizedBox.shrink(),
      data: (facets) {
        final visible = kShopTopFilters.where((f) => topFilterProductCount(facets, f) > 0).toList();
        if (visible.isEmpty) return const SizedBox.shrink();
        return SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            children: [
              for (final filter in visible) ...[
                _FilterChip(label: filter.label, selected: false, onTap: () => controller.selectCategory(filter.label)),
                const SizedBox(width: 8),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _SubCategoryStep extends ConsumerWidget {
  const _SubCategoryStep({required this.query, required this.controller});
  final ShopQuery query;
  final ShopQueryController controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = topFilterFor(query.category)!;
    final facetsAsync = ref.watch(shopGlobalFacetsProvider);
    return facetsAsync.when(
      loading: () => const SizedBox(height: 40, child: Center(child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)))),
      error: (e, s) => const SizedBox.shrink(),
      data: (facets) {
        final visible = visibleSubCategories(facets, filter);
        if (visible.isEmpty) return const SizedBox.shrink();
        return SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            children: [
              for (final sub in visible) ...[
                _FilterChip(label: sub.label, selected: false, onTap: () => controller.selectSubCategory(sub.value)),
                const SizedBox(width: 8),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _PlantTypeStep extends ConsumerWidget {
  const _PlantTypeStep({required this.query, required this.controller});
  final ShopQuery query;
  final ShopQueryController controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = topFilterFor(query.category)!;
    final facetsAsync = ref.watch(shopScopedFacetsProvider((category: filter.category, subCategory: query.subCategory!, plantType: null)));
    return facetsAsync.when(
      loading: () => const SizedBox(height: 40, child: Center(child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)))),
      error: (e, s) => const SizedBox.shrink(),
      data: (facets) {
        final visible = facets.plantTypes.where((p) => p.count > 0).toList();
        if (visible.isEmpty) return const SizedBox.shrink();
        return SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            children: [
              for (final pt in visible) ...[
                _FilterChip(label: pt.value, selected: false, onTap: () => controller.selectPlantType(pt.value)),
                const SizedBox(width: 8),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _SizeStep extends ConsumerWidget {
  const _SizeStep({required this.query, required this.controller});
  final ShopQuery query;
  final ShopQueryController controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = topFilterFor(query.category)!;
    final facetsAsync = ref.watch(shopScopedFacetsProvider((category: filter.category, subCategory: query.subCategory!, plantType: query.plantType)));
    return facetsAsync.when(
      loading: () => const SizedBox(height: 40, child: Center(child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)))),
      error: (e, s) => const SizedBox.shrink(),
      data: (facets) {
        final visible = facets.sizes.where((s) => s.count > 0).toList();
        if (visible.isEmpty) {
          // Nothing real to filter by at this step - skip it rather than
          // show an empty chip row or make someone tap something that
          // leads nowhere.
          WidgetsBinding.instance.addPostFrameCallback((_) => controller.skipSizeStep());
          return const SizedBox.shrink();
        }
        return SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            children: [
              for (final s in visible) ...[
                _FilterChip(label: s.value, selected: false, onTap: () => controller.selectSize(s.value)),
                const SizedBox(width: 8),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: MkColors.tealTint,
      labelStyle: MkText.bodySmall.copyWith(
        color: selected ? MkColors.teal700 : MkColors.darkGray,
        fontWeight: FontWeight.w600,
      ),
      side: BorderSide(color: selected ? MkColors.teal : MkColors.lightGray),
      backgroundColor: Colors.white,
    );
  }
}

/// Matches ProductCard.js's real (non-compact) card exactly: wishlist
/// heart + badges floating over the photo, brand/name/size, plant-type
/// pill, THC/CBD range, stock dot + label, then price + Add — not the
/// stripped-down compact version an earlier pass here used everywhere.
class ProductCard extends ConsumerWidget {
  const ProductCard({required this.product, this.compact = false, super.key});

  final MkProduct product;

  /// Matches ProductCard.js's `compact` prop exactly: a leaner card for
  /// rail contexts (PDP's Similar products / Compatible accessories) —
  /// no floating wishlist heart, no variant chips, no stock row, a
  /// combined size+format line instead of a separate size line. Not just
  /// cosmetic: compact cards are naturally far shorter and much more
  /// consistent in height across a mix of accessories (no plant-type/
  /// THC/CBD) and full cannabis products, which is what a horizontal
  /// rail — one shared fixed height for every card — actually needs.
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inCompare = ref.watch(compareSelectionProvider).contains(product.id);
    final wishlistState = ref.watch(wishlistControllerProvider);
    final wishlisted = isWishlisted(wishlistState, product.id);
    final stock = stockMeta(product);
    final isAccessory = product.category == 'Accessories';
    final thcLabel = isAccessory ? null : potencyRange(product.thcMin, product.thcMax);
    final cbdLabel = isAccessory ? null : potencyRange(product.cbdMin, product.cbdMax);
    final hasPrice = product.retailPriceCad != null;
    final isOutOfStock = stock.label == 'Out of stock';
    final addDisabled = !hasPrice || isOutOfStock;
    final addLabel = isOutOfStock ? 'Out of stock' : (hasPrice ? 'Add' : 'Not priced yet');
    final compactSizeLine = [product.size, product.subCategory ?? product.category].whereType<String>().join(' ');

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => context.push('/products/${product.id}'),
      child: Container(
        // alignment: topCenter matters here, not just styling — without
        // it, a tight height from a parent (e.g. a fixed-height rail)
        // stretches this Container's child to fill that height
        // regardless of how much content a given card actually has.
        alignment: Alignment.topCenter,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: MkColors.lightGray),
        ),
        padding: EdgeInsets.all(compact ? 8 : 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                AspectRatio(
                  aspectRatio: compact ? 1.4 : 1,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: product.imageUrl == null
                        ? Container(color: MkColors.cream)
                        : CachedNetworkImage(
                            imageUrl: product.imageUrl!,
                            fit: BoxFit.contain,
                            placeholder: (context, url) => Container(color: MkColors.cream),
                            errorWidget: (context, url, error) => Container(color: MkColors.cream),
                          ),
                  ),
                ),
                if (product.badges.isNotEmpty)
                  Positioned(
                    top: 6,
                    left: 6,
                    child: _Badge(badge: product.badges.first),
                  ),
                if (!compact)
                  Positioned(
                    top: 6,
                    right: 6,
                    child: InkWell(
                      onTap: () => ref.read(wishlistControllerProvider.notifier).toggle(product.id),
                      borderRadius: BorderRadius.circular(13),
                      child: Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.9), shape: BoxShape.circle),
                        child: Icon(
                          wishlisted ? Icons.favorite : Icons.favorite_border,
                          size: 14,
                          color: wishlisted ? MkColors.red : MkColors.darkGray,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            SizedBox(height: compact ? 6 : 8),
            Text(
              product.brand ?? '',
              style: MkText.caption.copyWith(fontSize: compact ? 10 : 11, fontWeight: FontWeight.w600, color: MkColors.darkGray),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            // Fixed height regardless of whether the name wraps to one
            // line or two, so everything below (size/badge/stock/price/
            // button) lands at the same position across cards instead of
            // shifting down whenever a name happens to wrap - same fix as
            // Home's Buy Again row.
            SizedBox(
              height: compact ? 33 : 36,
              child: Text(
                product.productName,
                style: MkText.body.copyWith(fontSize: compact ? 12.5 : 13.5, fontWeight: FontWeight.w700, color: MkColors.charcoal, height: 1.3),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (compact) ...[
              if (compactSizeLine.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(compactSizeLine, style: MkText.caption.copyWith(fontSize: 11, fontWeight: FontWeight.w400, color: MkColors.darkGray)),
              ],
            ] else ...[
              if (product.size != null) ...[
                const SizedBox(height: 2),
                Text(product.size!, style: MkText.caption.copyWith(fontSize: 11.5, fontWeight: FontWeight.w400, color: MkColors.darkGray)),
              ],
              if (product.plantType != null) ...[
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
                  decoration: BoxDecoration(color: MkColors.tealTint, borderRadius: BorderRadius.circular(999)),
                  child: Text(product.plantType!, style: MkText.caption.copyWith(fontSize: 10.5, fontWeight: FontWeight.w700, color: MkColors.teal700)),
                ),
              ],
              if (thcLabel != null) ...[
                const SizedBox(height: 4),
                Text('THC $thcLabel', style: MkText.caption.copyWith(fontSize: 11, fontWeight: FontWeight.w600, color: MkColors.darkGray)),
              ],
              if (cbdLabel != null) ...[
                const SizedBox(height: 2),
                Text('CBD $cbdLabel', style: MkText.caption.copyWith(fontSize: 11, fontWeight: FontWeight.w600, color: MkColors.darkGray)),
              ],
              const SizedBox(height: 6),
              Row(
                children: [
                  Container(width: 7, height: 7, decoration: BoxDecoration(color: stock.color, shape: BoxShape.circle)),
                  const SizedBox(width: 6),
                  Expanded(child: Text(stock.label, style: MkText.caption.copyWith(fontSize: 11, fontWeight: FontWeight.w600, color: MkColors.darkGray), maxLines: 1, overflow: TextOverflow.ellipsis)),
                ],
              ),
            ],
            SizedBox(height: compact ? 6 : 8),
            if (compact) ...[
              // Price + wishlist heart on their own row, then a
              // full-width Add button below — squeezing all three onto
              // one row left "Out of stock"/"Not priced yet" truncated
              // or the button crushed down to almost nothing at this
              // card width (180px). Each element gets real room instead.
              Row(
                children: [
                  Expanded(
                    child: Text(
                      hasPrice ? '\$${product.retailPriceCad!.toStringAsFixed(2)}' : '—',
                      style: MkText.price(fontSize: 15),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  InkWell(
                    onTap: () => ref.read(wishlistControllerProvider.notifier).toggle(product.id),
                    child: Icon(
                      wishlisted ? Icons.favorite : Icons.favorite_border,
                      size: 18,
                      color: wishlisted ? MkColors.red : MkColors.darkGray,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 32,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: addDisabled ? MkColors.lightGray : MkColors.teal,
                    foregroundColor: addDisabled ? MkColors.darkGray : Colors.white,
                    disabledBackgroundColor: MkColors.lightGray,
                    padding: EdgeInsets.zero,
                    textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                  onPressed: addDisabled
                      ? null
                      : () {
                          ref.read(cartControllerProvider.notifier).addItem(product.id);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Added ${product.productName} to cart')),
                          );
                        },
                  child: Text(addLabel, maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
              ),
            ] else ...[
              // Same two-row structure as the PDP's compact rail cards:
              // price + compare icon on their own row, then a full-width
              // Add button below — crushing all three into one row (the
              // Shop grid's cell is ~170-180px wide, barely any roomier
              // than the PDP rail) truncated longer labels like "Not
              // priced yet"/"Out of stock" the same way the rail cards did.
              Row(
                children: [
                  Expanded(
                    child: Text(
                      hasPrice ? '\$${product.retailPriceCad!.toStringAsFixed(2)}' : '—',
                      style: MkText.price(fontSize: 17),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  InkWell(
                    onTap: () => ref.read(compareSelectionProvider.notifier).toggle(product.id),
                    child: Icon(
                      inCompare ? Icons.check_box : Icons.add_box_outlined,
                      size: 20,
                      color: inCompare ? MkColors.teal : MkColors.mutedGray,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 32,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: addDisabled ? MkColors.lightGray : MkColors.teal,
                    foregroundColor: addDisabled ? MkColors.darkGray : Colors.white,
                    disabledBackgroundColor: MkColors.lightGray,
                    padding: EdgeInsets.zero,
                    textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                  onPressed: addDisabled
                      ? null
                      : () {
                          ref.read(cartControllerProvider.notifier).addItem(product.id);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Added ${product.productName} to cart')),
                          );
                        },
                  child: Text(addLabel, maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.badge});

  final MkBadge badge;

  @override
  Widget build(BuildContext context) {
    Color parseHex(String hex) => Color(int.parse(hex.replaceFirst('#', 'FF'), radix: 16));
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: parseHex(badge.bgColor),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        badge.label,
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: parseHex(badge.textColor)),
      ),
    );
  }
}
