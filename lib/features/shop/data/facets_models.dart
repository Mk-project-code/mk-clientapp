/// Mirrors mk-backend's ProductFacetsResponse (app/schemas.py). Originally
/// only modeled what the Shop screen's step funnel needed
/// (sub_categories, plant_types, sizes) - brands/thc_bounds added for the
/// Filters sheet (shop_filters_sheet.dart), matching web's
/// ProductFilters.js feature set. cbd_bounds still isn't modeled - web's
/// own filter UI doesn't expose a CBD range either, so there's nothing on
/// either platform that needs it yet.
class MkFacetBounds {
  const MkFacetBounds({this.min, this.max});

  final double? min;
  final double? max;

  factory MkFacetBounds.fromJson(Map<String, dynamic> json) => MkFacetBounds(
        min: (json['min'] as num?)?.toDouble(),
        max: (json['max'] as num?)?.toDouble(),
      );
}

class MkFacetCount {
  const MkFacetCount({required this.value, required this.count});

  final String value;
  final int count;

  factory MkFacetCount.fromJson(Map<String, dynamic> json) =>
      MkFacetCount(value: json['value'] as String, count: json['count'] as int);
}

class MkSubCategoryFacet {
  const MkSubCategoryFacet({required this.category, required this.value, required this.count});

  final String category;
  final String value;
  final int count;

  factory MkSubCategoryFacet.fromJson(Map<String, dynamic> json) => MkSubCategoryFacet(
        category: json['category'] as String,
        value: json['value'] as String,
        count: json['count'] as int,
      );
}

class MkProductFacets {
  const MkProductFacets({
    required this.subCategories,
    required this.plantTypes,
    required this.sizes,
    this.brands = const [],
    this.thcBounds = const MkFacetBounds(),
  });

  final List<MkSubCategoryFacet> subCategories;
  final List<MkFacetCount> plantTypes;
  final List<MkFacetCount> sizes;
  final List<MkFacetCount> brands;
  final MkFacetBounds thcBounds;

  factory MkProductFacets.fromJson(Map<String, dynamic> json) => MkProductFacets(
        subCategories: (json['sub_categories'] as List)
            .map((e) => MkSubCategoryFacet.fromJson(e as Map<String, dynamic>))
            .toList(),
        plantTypes: (json['plant_types'] as List).map((e) => MkFacetCount.fromJson(e as Map<String, dynamic>)).toList(),
        sizes: (json['sizes'] as List).map((e) => MkFacetCount.fromJson(e as Map<String, dynamic>)).toList(),
        brands: ((json['brands'] as List?) ?? const [])
            .map((e) => MkFacetCount.fromJson(e as Map<String, dynamic>))
            .toList(),
        thcBounds: json['thc_bounds'] == null
            ? const MkFacetBounds()
            : MkFacetBounds.fromJson(json['thc_bounds'] as Map<String, dynamic>),
      );
}
