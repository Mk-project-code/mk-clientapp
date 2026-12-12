import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/mk_colors.dart';
import '../../../core/theme/mk_text.dart';
import '../application/shop_providers.dart';

/// The Shop screen's secondary filter drawer - everything *not* already
/// covered by the top chip funnel (category/sub-category/plant type/size,
/// see shop_screen.dart), matching web's ProductFilters.js mobile Sheet
/// section-for-section: Availability, Max price, Brand, Grown, THC %,
/// Sort by. Deliberately does not duplicate Format/Plant type/Size here -
/// the funnel chips already own those on this platform, and showing the
/// same field in two different controls would just be confusing, not
/// genuine parity.
Future<void> showShopFiltersSheet(BuildContext context) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (context) => const _ShopFiltersSheet(),
  );
}

const _sortOptions = [
  ('relevance', 'Relevance'),
  ('price_asc', 'Price: Low to High'),
  ('price_desc', 'Price: High to Low'),
  ('new', 'Newest'),
  ('price_drop', 'Price drops'),
  ('trending', 'Trending this week'),
];

const _maxBrandCheckboxes = 12; // facets.brands is already sorted by count desc - show the most common, not a search-within-filter UI

class _ShopFiltersSheet extends ConsumerStatefulWidget {
  const _ShopFiltersSheet();

  @override
  ConsumerState<_ShopFiltersSheet> createState() => _ShopFiltersSheetState();
}

class _ShopFiltersSheetState extends ConsumerState<_ShopFiltersSheet> {
  bool _showAllBrands = false;

  @override
  Widget build(BuildContext context) {
    final query = ref.watch(shopQueryProvider);
    final controller = ref.read(shopQueryProvider.notifier);
    final facetsAsync = ref.watch(shopGlobalFacetsProvider);

    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.85,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 8, 8),
            child: Row(
              children: [
                Text('Filters', style: MkText.h3),
                const Spacer(),
                IconButton(onPressed: () => Navigator.of(context).pop(), icon: const Icon(Icons.close)),
              ],
            ),
          ),
          const Divider(height: 1, color: MkColors.hairline),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sectionLabel('Availability'),
                  _switchRow(
                    label: 'Show out of stock',
                    value: !query.hideOutOfStock,
                    onChanged: (v) => controller.setHideOutOfStock(!v),
                  ),
                  _switchRow(
                    label: 'Show items not priced yet',
                    value: query.hideUnpriced,
                    onChanged: controller.setHideUnpriced,
                  ),
                  const SizedBox(height: 20),
                  _sectionLabel('Max price'),
                  Text(
                    query.maxPrice == null ? 'No limit' : '\$${query.maxPrice!.toStringAsFixed(0)}',
                    style: MkText.bodySmall.copyWith(color: MkColors.darkGray),
                  ),
                  Slider(
                    value: query.maxPrice ?? 200,
                    min: 10,
                    max: 200,
                    divisions: 19,
                    activeColor: MkColors.teal,
                    label: query.maxPrice == null ? 'No limit' : '\$${query.maxPrice!.toStringAsFixed(0)}',
                    onChanged: (v) => setState(() {}), // live label only - commits on release, same as web's onMouseUp commit
                    onChangeEnd: (v) => controller.setMaxPrice(v >= 200 ? null : v),
                  ),
                  const SizedBox(height: 12),
                  facetsAsync.when(
                    loading: () => const SizedBox.shrink(),
                    error: (e, s) => const SizedBox.shrink(),
                    data: (facets) {
                      if (facets.thcBounds.min == null || facets.thcBounds.max == null) return const SizedBox.shrink();
                      final lo = facets.thcBounds.min!;
                      final hi = facets.thcBounds.max!;
                      final range = RangeValues(query.thcMin ?? lo, query.thcMax ?? hi);
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _sectionLabel('THC %'),
                          Text(
                            '${range.start.toStringAsFixed(0)}–${range.end.toStringAsFixed(0)}%',
                            style: MkText.bodySmall.copyWith(color: MkColors.darkGray),
                          ),
                          RangeSlider(
                            values: range,
                            min: lo,
                            max: hi,
                            divisions: (hi - lo).clamp(1, 100).round(),
                            activeColor: MkColors.teal,
                            onChanged: (v) => setState(() {}),
                            onChangeEnd: (v) => controller.setThcRange(
                              v.start <= lo ? null : v.start,
                              v.end >= hi ? null : v.end,
                            ),
                          ),
                          const SizedBox(height: 20),
                        ],
                      );
                    },
                  ),
                  _sectionLabel('Grown'),
                  _switchRow(label: 'Craft', value: query.craftOnly, onChanged: controller.setCraftOnly),
                  _switchRow(label: 'Ontario grown', value: query.ontarioGrownOnly, onChanged: controller.setOntarioGrownOnly),
                  const SizedBox(height: 20),
                  facetsAsync.when(
                    loading: () => const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator())),
                    error: (e, s) => const SizedBox.shrink(),
                    data: (facets) {
                      if (facets.brands.isEmpty) return const SizedBox.shrink();
                      final selected = (query.brand?.isEmpty ?? true) ? <String>{} : query.brand!.split(',').toSet();
                      final shown = _showAllBrands ? facets.brands : facets.brands.take(_maxBrandCheckboxes).toList();
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _sectionLabel('Brand'),
                          for (final b in shown)
                            _checkboxRow(
                              label: '${b.value} (${b.count})',
                              value: selected.contains(b.value),
                              onChanged: (checked) {
                                final next = {...selected};
                                checked ? next.add(b.value) : next.remove(b.value);
                                controller.setBrand(next.isEmpty ? null : next.join(','));
                              },
                            ),
                          if (!_showAllBrands && facets.brands.length > _maxBrandCheckboxes)
                            TextButton(
                              onPressed: () => setState(() => _showAllBrands = true),
                              child: Text('Show more', style: MkText.bodySmall.copyWith(color: MkColors.teal700)),
                            ),
                          const SizedBox(height: 20),
                        ],
                      );
                    },
                  ),
                  _sectionLabel('Sort by'),
                  DropdownButtonFormField<String>(
                    initialValue: query.sort,
                    isExpanded: true,
                    decoration: const InputDecoration(border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
                    items: [for (final (value, label) in _sortOptions) DropdownMenuItem(value: value, child: Text(label, style: MkText.body))],
                    onChanged: (v) => v == null ? null : controller.setSort(v),
                  ),
                  if (query.hasSheetFilters) ...[
                    const SizedBox(height: 16),
                    OutlinedButton(
                      onPressed: () => controller.clearSheetFilters(),
                      style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(44)),
                      child: const Text('Clear all'),
                    ),
                  ],
                ],
              ),
            ),
          ),
          // Explicit, always-visible way to dismiss - matches web's own
          // reasoning (ProductFilters.js) for not relying solely on a
          // small top-right X once this scrolls past a full filter list.
          Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            decoration: const BoxDecoration(border: Border(top: BorderSide(color: MkColors.hairline))),
            child: ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(48), backgroundColor: MkColors.teal, foregroundColor: Colors.white),
              child: const Text('Show results'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionLabel(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text, style: MkText.bodySmall.copyWith(color: MkColors.charcoal, fontWeight: FontWeight.w700)),
      );

  Widget _switchRow({required String label, required bool value, required ValueChanged<bool> onChanged}) => InkWell(
        onTap: () => onChanged(!value),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              Expanded(child: Text(label, style: MkText.body)),
              Switch(value: value, onChanged: onChanged, activeTrackColor: MkColors.teal),
            ],
          ),
        ),
      );

  Widget _checkboxRow({required String label, required bool value, required ValueChanged<bool> onChanged}) => InkWell(
        onTap: () => onChanged(!value),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              Checkbox(value: value, onChanged: (v) => onChanged(v ?? false), activeColor: MkColors.teal),
              Expanded(child: Text(label, style: MkText.body)),
            ],
          ),
        ),
      );
}
