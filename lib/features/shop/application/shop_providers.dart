import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/providers.dart';
import '../data/facets_models.dart';
import '../data/product_models.dart';
import '../data/products_repository.dart';
import '../data/store_models.dart';

final productsRepositoryProvider = Provider<ProductsRepository>((ref) {
  return ProductsRepository(ref.watch(apiClientProvider));
});

final storesRepositoryProvider = Provider<StoresRepository>((ref) {
  return StoresRepository(ref.watch(apiClientProvider));
});

/// The customer's active store, scoping every product/stock query — MK is
/// store-bound commerce throughout (see mk-backend's stores note: a cart
/// belongs to one store). Defaults to the first store mk-backend returns.
/// A real store picker is introduced once account/settings screens exist;
/// until then this is the only selection mechanism.
final selectedStoreProvider = AsyncNotifierProvider<SelectedStoreController, MkStore?>(
  SelectedStoreController.new,
);

class SelectedStoreController extends AsyncNotifier<MkStore?> {
  @override
  Future<MkStore?> build() async {
    final stores = await ref.read(storesRepositoryProvider).listStores();
    return stores.isEmpty ? null : stores.first;
  }

  void select(MkStore store) => state = AsyncData(store);
}

/// Search + filter state for the Shop screen. A plain value class (not an
/// AsyncNotifier) — the query itself doesn't do I/O, [shopResultsProvider]
/// below does, keyed off this.
class ShopQuery {
  const ShopQuery({
    this.search = '',
    this.category,
    this.subCategory,
    this.plantType,
    this.size,
    this.sort = 'relevance',
    this.brand,
    this.craftOnly = false,
    this.ontarioGrownOnly = false,
    this.maxPrice,
    this.thcMin,
    this.thcMax,
    // Matches pages/products/index.js's own default (hideOutOfStock =
    // query.show_out_of_stock !== "1") - out-of-stock hidden unless the
    // customer explicitly reveals it via the Filters sheet, same as web.
    // mk-backend's own GET /products default is unfiltered (false) -
    // each client decides its own default UX, not the backend.
    this.hideOutOfStock = true,
    this.hideUnpriced = false,
  });

  final String search;
  final String? category;
  final String? subCategory;
  final String? plantType;
  final String? size;
  final String sort;
  // Comma-separated, same multi-select convention as category/sub_category
  // - see mk-backend's GET /products brand param.
  final String? brand;
  final bool craftOnly;
  final bool ontarioGrownOnly;
  final double? maxPrice;
  final double? thcMin;
  final double? thcMax;
  final bool hideOutOfStock;
  final bool hideUnpriced;

  ShopQuery copyWith({
    String? search,
    String? category,
    String? subCategory,
    String? plantType,
    String? size,
    String? sort,
    String? brand,
    bool? craftOnly,
    bool? ontarioGrownOnly,
    double? maxPrice,
    double? thcMin,
    double? thcMax,
    bool? hideOutOfStock,
    bool? hideUnpriced,
    bool clearCategory = false,
    bool clearSubCategory = false,
    bool clearPlantType = false,
    bool clearSize = false,
    bool clearBrand = false,
    bool clearMaxPrice = false,
    bool clearThc = false,
  }) {
    return ShopQuery(
      search: search ?? this.search,
      category: clearCategory ? null : (category ?? this.category),
      subCategory: clearSubCategory ? null : (subCategory ?? this.subCategory),
      plantType: clearPlantType ? null : (plantType ?? this.plantType),
      size: clearSize ? null : (size ?? this.size),
      sort: sort ?? this.sort,
      brand: clearBrand ? null : (brand ?? this.brand),
      craftOnly: craftOnly ?? this.craftOnly,
      ontarioGrownOnly: ontarioGrownOnly ?? this.ontarioGrownOnly,
      maxPrice: clearMaxPrice ? null : (maxPrice ?? this.maxPrice),
      thcMin: clearThc ? null : (thcMin ?? this.thcMin),
      thcMax: clearThc ? null : (thcMax ?? this.thcMax),
      hideOutOfStock: hideOutOfStock ?? this.hideOutOfStock,
      hideUnpriced: hideUnpriced ?? this.hideUnpriced,
    );
  }

  /// True if any filter the Filters sheet controls (not the step-funnel
  /// chips: category/subCategory/plantType/size) differs from its
  /// default - drives the "Clear all" button and a filter-count badge on
  /// the Filter icon, same purpose as web's clearFilters()/active-count.
  bool get hasSheetFilters =>
      (brand?.isNotEmpty ?? false) || craftOnly || ontarioGrownOnly || maxPrice != null || thcMin != null || thcMax != null || hideOutOfStock == false || sort != 'relevance';
}

/// Where the Shop screen's step funnel currently is: category ->
/// sub-category -> plant type -> size -> product grid, hiding earlier
/// steps once you've moved past them, for every category - not just
/// Pre-Rolls. A plain search bypasses the funnel entirely and goes
/// straight to results, same as before this redesign.
enum ShopFunnelStep { category, subCategory, plantType, size, results }

ShopFunnelStep shopFunnelStepFor(ShopQuery query) {
  if (query.search.isNotEmpty) return ShopFunnelStep.results;
  if (query.category == null) return ShopFunnelStep.category;
  final filter = topFilterFor(query.category);
  if (filter != null && filter.subCategories.length > 1 && query.subCategory == null) return ShopFunnelStep.subCategory;
  if (query.plantType == null) return ShopFunnelStep.plantType;
  if (query.size == null) return ShopFunnelStep.size;
  return ShopFunnelStep.results;
}

final shopQueryProvider = NotifierProvider<ShopQueryController, ShopQuery>(ShopQueryController.new);

class ShopQueryController extends Notifier<ShopQuery> {
  @override
  ShopQuery build() => const ShopQuery();

  void setSearch(String value) => state = state.copyWith(search: value);

  void selectCategory(String category) {
    // Starts the funnel over for every downstream step - a top-level
    // category switch (Flower -> Vapes) shouldn't carry over a
    // sub-category/plant-type/size that doesn't even exist under the new
    // category.
    state = ShopQuery(search: state.search, sort: state.sort, category: category);
  }

  void selectSubCategory(String subCategory) {
    state = state.copyWith(subCategory: subCategory, clearPlantType: true, clearSize: true);
  }

  void selectPlantType(String plantType) {
    state = state.copyWith(plantType: plantType, clearSize: true);
  }

  void selectSize(String size) {
    state = state.copyWith(size: size);
  }

  /// `query.size == ''` means "the size step is done, but there was
  /// nothing real to filter by" - distinct from `null` ("not decided
  /// yet"), so the funnel can advance straight to results without
  /// fabricating a size filter that doesn't correspond to anything (see
  /// shopFunnelStepFor/shopResultsProvider for the two places that treat
  /// '' specially).
  void skipSizeStep() {
    state = state.copyWith(size: '');
  }

  /// Breadcrumb "go back to this step" - clears that step and everything
  /// after it, same semantics as picking a *different* value at that step
  /// (see selectCategory/selectSubCategory/selectPlantType above), just
  /// landing on "nothing chosen yet" instead of a new value.
  void goBackTo(ShopFunnelStep step) {
    switch (step) {
      case ShopFunnelStep.category:
        state = ShopQuery(search: state.search, sort: state.sort);
      case ShopFunnelStep.subCategory:
        state = state.copyWith(clearSubCategory: true, clearPlantType: true, clearSize: true);
      case ShopFunnelStep.plantType:
        state = state.copyWith(clearPlantType: true, clearSize: true);
      case ShopFunnelStep.size:
        state = state.copyWith(clearSize: true);
      case ShopFunnelStep.results:
        break;
    }
  }

  // Below: the Filters sheet (shop_filters_sheet.dart) - separate from the
  // step-funnel setters above, which drive category/subCategory/plantType/
  // size instead. These don't reset any funnel step on change, matching
  // web's ProductFilters.js (picking a brand doesn't also clear category).
  void setSort(String value) => state = state.copyWith(sort: value);
  void setBrand(String? value) => state = value == null ? state.copyWith(clearBrand: true) : state.copyWith(brand: value);
  void setCraftOnly(bool value) => state = state.copyWith(craftOnly: value);
  void setOntarioGrownOnly(bool value) => state = state.copyWith(ontarioGrownOnly: value);
  void setMaxPrice(double? value) => state = value == null ? state.copyWith(clearMaxPrice: true) : state.copyWith(maxPrice: value);
  void setThcRange(double? min, double? max) =>
      state = (min == null && max == null) ? state.copyWith(clearThc: true) : state.copyWith(thcMin: min, thcMax: max);
  void setHideOutOfStock(bool value) => state = state.copyWith(hideOutOfStock: value);
  void setHideUnpriced(bool value) => state = state.copyWith(hideUnpriced: value);

  /// "Clear all" in the Filters sheet - only resets what the sheet itself
  /// controls, leaving the step-funnel choices (category/subCategory/
  /// plantType/size) and search term untouched, same split web's own
  /// clearFilters() keeps (it doesn't reset the Format section either).
  void clearSheetFilters() {
    state = state.copyWith(
      clearBrand: true,
      clearMaxPrice: true,
      clearThc: true,
      craftOnly: false,
      ontarioGrownOnly: false,
      hideOutOfStock: true,
      hideUnpriced: false,
      sort: 'relevance',
    );
  }
}

/// A Shop screen top-level filter chip. `label` is also the id stored in
/// [ShopQuery.category] and shown in the chip. `category` is the real
/// value sent to GET /products?category= - usually the same as `label`,
/// but "Pre-Rolls" is deliberately a product request, not a real OCS
/// category (pre-rolls are a sub_category *of* Flower in mk-backend's
/// actual data - see kShopTopFilters' Flower/Pre-Rolls split below), so it
/// maps to category=Flower plus a restricted sub_category set instead.
class ShopSubCategory {
  const ShopSubCategory(this.value, [String? label]) : label = label ?? value;

  /// The real sub_category value sent to GET /products?sub_category= and
  /// used for the chip's selected-state comparison.
  final String value;
  /// What's actually shown on the chip - only differs from `value` for
  /// "Pre-Rolls", displayed as "Non Infused Pre-Rolls" to read clearly
  /// next to its sibling "Infused Pre-Rolls", even though the catalogue's
  /// own field value is still plain "Pre-Rolls".
  final String label;
}

class ShopTopFilter {
  const ShopTopFilter({required this.label, required this.category, required this.subCategories});

  final String label;
  final String category;
  /// Shown as sub-chips once this filter is selected. Also sent as the
  /// default sub_category set (comma-joined, by `.value`) when the user
  /// hasn't picked one of them specifically - this is what makes "Flower"
  /// mean "Dried Flower + Seeds only" and "Pre-Rolls" mean "Pre-Rolls +
  /// Infused Pre-Rolls + Blunts only", rather than both just meaning
  /// "everything in the Flower category" the way the raw OCS taxonomy
  /// would.
  final List<ShopSubCategory> subCategories;
}

/// Confirmed live against mk-backend's real product data, except
/// "Blunts" - that sub_category doesn't exist in the catalogue yet.
/// Pre-Rolls is its own top-level filter here covering Pre-Rolls/Infused
/// Pre-Rolls/Blunts, not nested under Flower the way raw OCS data has it -
/// selecting Blunts legitimately returns zero results until products are
/// tagged that way, rather than fabricating matches.
const kShopTopFilters = [
  ShopTopFilter(label: 'Flower', category: 'Flower', subCategories: [ShopSubCategory('Dried Flower'), ShopSubCategory('Seeds')]),
  ShopTopFilter(
    label: 'Pre-Rolls',
    category: 'Flower',
    subCategories: [
      ShopSubCategory('Pre-Rolls', 'Non Infused Pre-Rolls'),
      ShopSubCategory('Infused Pre-Rolls'),
      ShopSubCategory('Blunts'),
    ],
  ),
  ShopTopFilter(
    label: 'Vapes',
    category: 'Vapes',
    subCategories: [
      ShopSubCategory('510 Thread Cartridges'),
      ShopSubCategory('Disposable Pens'),
      ShopSubCategory('Cartridges'),
      ShopSubCategory('Pax Pods'),
      ShopSubCategory('Closed Loop Pods'),
      ShopSubCategory('Vape Starter Kits'),
    ],
  ),
  ShopTopFilter(
    label: 'Edibles',
    category: 'Edibles',
    subCategories: [
      ShopSubCategory('Soft Chews'),
      ShopSubCategory('Beverages'),
      ShopSubCategory('Chocolates'),
      ShopSubCategory('Baked Goods'),
      ShopSubCategory('Hard Edibles'),
      ShopSubCategory('Pantry'),
      ShopSubCategory('Savory Snacks'),
    ],
  ),
];

ShopTopFilter? topFilterFor(String? label) {
  if (label == null) return null;
  for (final filter in kShopTopFilters) {
    if (filter.label == label) return filter;
  }
  return null;
}

/// The display label for a sub-category value within a given top filter
/// (e.g. 'Pre-Rolls' -> 'Non Infused Pre-Rolls') - used by the breadcrumb,
/// which only has the real value (`ShopQuery.subCategory`) to work with.
String? subCategoryLabelFor(ShopTopFilter? filter, String? value) {
  if (filter == null || value == null) return null;
  for (final sub in filter.subCategories) {
    if (sub.value == value) return sub.label;
  }
  return null;
}

/// Re-fetches whenever the query or selected store changes — Riverpod's
/// standard "derive an async result from other providers" pattern. Shown
/// at every funnel step, not just the final one - narrowing further as
/// category/sub-category/plant-type/size get picked, rather than hiding
/// every product until the funnel is fully complete (an empty Shop screen
/// for 3 of the 4 steps isn't a good browsing experience, even though the
/// chip selection above it is still the intended step-by-step flow).
final shopResultsProvider = FutureProvider.autoDispose<MkProductList>((ref) async {
  final query = ref.watch(shopQueryProvider);
  final store = await ref.watch(selectedStoreProvider.future);
  if (store == null) return const MkProductList(total: 0, items: []);

  final topFilter = topFilterFor(query.category);

  return ref.watch(productsRepositoryProvider).listProducts(
        query: query.search,
        category: topFilter?.category ?? query.category,
        subCategory: query.subCategory,
        plantType: query.plantType,
        size: (query.size?.isEmpty ?? true) ? null : query.size,
        sort: query.sort,
        storeSlug: store.slug,
        hideOutOfStock: query.hideOutOfStock,
        hideUnpriced: query.hideUnpriced,
        brand: query.brand,
        craftOnly: query.craftOnly,
        ontarioGrownOnly: query.ontarioGrownOnly,
        maxPrice: query.maxPrice,
        thcMin: query.thcMin,
        thcMax: query.thcMax,
      );
});

/// Home screen's "Trending this week" rail - real 7-day sales volume
/// (mk-backend's sort=trending), mirrors mk-frontend's lib/dashboard.js
/// trendingProducts fetch exactly.
final trendingProductsProvider = FutureProvider.autoDispose<MkProductList>((ref) async {
  final store = await ref.watch(selectedStoreProvider.future);
  if (store == null) return const MkProductList(total: 0, items: []);
  return ref.watch(productsRepositoryProvider).listProducts(sort: 'trending', storeSlug: store.slug, limit: 12);
});

/// Home screen's "Price drops" rail - reuses the same sort=price_drop
/// GET /products already supports for the Shop screen's own sort option,
/// mirrors mk-frontend's priceDropProducts fetch exactly.
final priceDropProductsProvider = FutureProvider.autoDispose<MkProductList>((ref) async {
  final store = await ref.watch(selectedStoreProvider.future);
  if (store == null) return const MkProductList(total: 0, items: []);
  return ref.watch(productsRepositoryProvider).listProducts(sort: 'price_drop', storeSlug: store.slug, limit: 12);
});

/// Home screen's market-savings teaser - real sitewide aggregate, never
/// estimated. Mirrors mk-frontend's getMarketSavingsSummary() call.
final marketSavingsProvider = FutureProvider.autoDispose<MkMarketSavingsSummary>((ref) {
  return ref.watch(productsRepositoryProvider).getMarketSavingsSummary();
});

/// Home screen's "New arrivals" rail - the zero-order fallback shown in
/// place of "Buy again" for a brand-new account (see home_screen.dart),
/// mirrors mk-frontend's DashboardContent.js NewAccountRail exactly
/// (sort=new, same as Shop's own "Newest" sort option).
final newArrivalsProvider = FutureProvider.autoDispose<MkProductList>((ref) async {
  final store = await ref.watch(selectedStoreProvider.future);
  if (store == null) return const MkProductList(total: 0, items: []);
  return ref.watch(productsRepositoryProvider).listProducts(sort: 'new', storeSlug: store.slug, limit: 12);
});

/// Global (unscoped) facets - backs the category step (per-top-filter
/// counts, derived below from `sub_categories`) and the sub-category step
/// (same field, filtered to the selected top filter's category + known
/// sub-category values). Fetched once with no filters since neither step
/// needs anything scoped - see topFilterProductCount/visibleSubCategories.
final shopGlobalFacetsProvider = FutureProvider.autoDispose<MkProductFacets>((ref) {
  return ref.watch(productsRepositoryProvider).getFacets();
});

/// Scoped facets for the plant-type and size steps - both need real counts
/// for the category/sub-category (and, for size, plant-type) already
/// picked, which is exactly what mk-backend's product_facets() now scopes
/// `plant_types`/`sizes` by (see that endpoint's docstring).
final shopScopedFacetsProvider = FutureProvider.autoDispose.family<MkProductFacets, ({String category, String subCategory, String? plantType})>((ref, params) {
  return ref.watch(productsRepositoryProvider).getFacets(
        category: params.category,
        subCategory: params.subCategory,
        plantType: params.plantType,
      );
});

/// Sum of a top filter's own sub-category counts from the global facets
/// payload - "how many products does the Pre-Rolls chip actually lead to"
/// - used to hide a whole top-level chip when it would be a dead end.
int topFilterProductCount(MkProductFacets facets, ShopTopFilter filter) {
  final values = filter.subCategories.map((s) => s.value).toSet();
  return facets.subCategories
      .where((f) => f.category == filter.category && values.contains(f.value))
      .fold(0, (sum, f) => sum + f.count);
}

/// A top filter's own sub-categories, annotated with real counts from the
/// global facets payload and filtered to only the ones with count > 0 -
/// don't show e.g. Blunts as a tappable option if nothing is tagged that
/// way yet.
List<ShopSubCategory> visibleSubCategories(MkProductFacets facets, ShopTopFilter filter) {
  final counts = {
    for (final f in facets.subCategories)
      if (f.category == filter.category) f.value: f.count,
  };
  return filter.subCategories.where((s) => (counts[s.value] ?? 0) > 0).toList();
}

final productDetailProvider = FutureProvider.autoDispose.family<MkProduct, int>((ref, productId) async {
  final store = await ref.watch(selectedStoreProvider.future);
  return ref.watch(productsRepositoryProvider).getProduct(productId, storeSlug: store?.slug ?? '');
});

final productMarketProvider = FutureProvider.autoDispose.family<MkProductMarket, int>((ref, productId) async {
  return ref.watch(productsRepositoryProvider).getProductMarket(productId);
});

/// Ranks a pool of same-category/sub-category candidates, matching
/// pages/products/[id].js's rankSimilar exactly: same plant_type first
/// (when the current product has one), then closest retail_price_cad.
List<MkProduct> _rankSimilar(List<MkProduct> pool, MkProduct product, int limit) {
  final price = product.retailPriceCad;
  final filtered = pool.where((p) => p.id != product.id).toList()
    ..sort((a, b) {
      final aSameType = product.plantType != null && a.plantType == product.plantType ? 0 : 1;
      final bSameType = product.plantType != null && b.plantType == product.plantType ? 0 : 1;
      if (aSameType != bSameType) return aSameType - bSameType;
      if (price == null) return 0;
      final aDist = a.retailPriceCad != null ? (a.retailPriceCad! - price).abs() : double.infinity;
      final bDist = b.retailPriceCad != null ? (b.retailPriceCad! - price).abs() : double.infinity;
      return aDist.compareTo(bDist);
    });
  return filtered.take(limit).toList();
}

/// Matches getServerSideProps' similarProducts logic exactly: the tighter
/// sub_category pool first, topped up from the broader category pool
/// (deduped) if it doesn't have enough on its own.
final similarProductsProvider = FutureProvider.autoDispose.family<List<MkProduct>, int>((ref, productId) async {
  const limit = 6;
  const poolLimit = 20;
  final product = await ref.watch(productDetailProvider(productId).future);
  final store = await ref.watch(selectedStoreProvider.future);
  if (store == null) return const [];
  final repo = ref.watch(productsRepositoryProvider);

  final subPool = product.subCategory != null
      ? await repo.listProducts(
          subCategory: product.subCategory,
          storeSlug: store.slug,
          hideOutOfStock: true,
          hideUnpriced: true,
          limit: poolLimit,
        )
      : const MkProductList(total: 0, items: []);

  var similar = _rankSimilar(subPool.items, product, limit);
  if (similar.length < limit && product.category != null) {
    final catPool = await repo.listProducts(
      category: product.category,
      storeSlug: store.slug,
      hideOutOfStock: true,
      hideUnpriced: true,
      limit: poolLimit,
    );
    final haveIds = {product.id, ...similar.map((p) => p.id)};
    final topUp = _rankSimilar(catPool.items.where((p) => !haveIds.contains(p.id)).toList(), product, limit - similar.length);
    similar = [...similar, ...topUp];
  }
  return similar;
});

/// Matches getServerSideProps' accessoryData fetch: the first 6 products
/// in the Accessories category, shown regardless of the current product's
/// own category (web shows the same "Compatible accessories" rail
/// everywhere a PDP renders, not a per-product curated set).
final accessoryProductsProvider = FutureProvider.autoDispose<List<MkProduct>>((ref) async {
  final store = await ref.watch(selectedStoreProvider.future);
  if (store == null) return const [];
  final result = await ref.watch(productsRepositoryProvider).listProducts(
        category: 'Accessories',
        storeSlug: store.slug,
        limit: 6,
      );
  return result.items;
});

/// Compare-tray selection (Screen 3's "Compare · 1 selected"). Capped at
/// 4 — matches the UX mockup's balance-scale affordance, which only ever
/// makes sense for a small side-by-side set.
const kMaxCompareItems = 4;

final compareSelectionProvider = NotifierProvider<CompareSelectionController, Set<int>>(
  CompareSelectionController.new,
);

class CompareSelectionController extends Notifier<Set<int>> {
  @override
  Set<int> build() => {};

  void toggle(int productId) {
    final next = {...state};
    if (!next.remove(productId) && next.length < kMaxCompareItems) {
      next.add(productId);
    }
    state = next;
  }
}
