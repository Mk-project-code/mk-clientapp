/// Mirrors mk-backend's schemas.py — field names match exactly so no
/// translation layer is needed between wire JSON and these models.
library;

import '../../../core/network/json_utils.dart';

class MkBadge {
  const MkBadge({required this.key, required this.label, required this.bgColor, required this.textColor});

  final String key;
  final String label;
  final String bgColor;
  final String textColor;

  factory MkBadge.fromJson(Map<String, dynamic> json) => MkBadge(
        key: json['key'] as String,
        label: json['label'] as String,
        bgColor: json['bg_color'] as String,
        textColor: json['text_color'] as String,
      );
}

class MkVariant {
  const MkVariant({
    required this.id,
    required this.size,
    required this.retailPriceCad,
    required this.thcMax,
    required this.isDelisted,
  });

  final int id;
  final String? size;
  final double? retailPriceCad;
  final double? thcMax;
  final bool isDelisted;

  factory MkVariant.fromJson(Map<String, dynamic> json) => MkVariant(
        id: json['id'] as int,
        size: json['size'] as String?,
        retailPriceCad: parseDecimal(json['retail_price_cad']),
        thcMax: parseDecimal(json['thc_max']),
        isDelisted: json['is_delisted'] as bool? ?? false,
      );
}

class MkProduct {
  const MkProduct({
    required this.id,
    required this.ocsItemNumber,
    required this.productName,
    required this.brand,
    required this.category,
    required this.subCategory,
    required this.size,
    required this.netWeight,
    required this.plantType,
    required this.terpenes,
    required this.shortDescription,
    required this.longDescription,
    required this.thcMin,
    required this.thcMax,
    required this.cbdMin,
    required this.cbdMax,
    required this.imageUrl,
    required this.retailPriceCad,
    required this.catalogueStockStatus,
    required this.storeStockStatus,
    required this.isDelisted,
    required this.variantOptions,
    required this.badges,
  });

  final int id;
  final String ocsItemNumber;
  final String productName;
  final String? brand;
  final String? category;
  final String? subCategory;
  final String? size;
  final double? netWeight;
  final String? plantType;
  final String? terpenes;
  final String? shortDescription;
  final String? longDescription;
  final double? thcMin;
  final double? thcMax;
  final double? cbdMin;
  final double? cbdMax;
  final String? imageUrl;
  final double? retailPriceCad;
  final String? catalogueStockStatus;
  final String? storeStockStatus;
  final bool isDelisted;
  final List<MkVariant> variantOptions;
  final List<MkBadge> badges;

  factory MkProduct.fromJson(Map<String, dynamic> json) => MkProduct(
        id: json['id'] as int,
        ocsItemNumber: json['ocs_item_number'] as String,
        productName: json['product_name'] as String,
        brand: json['brand'] as String?,
        category: json['category'] as String?,
        subCategory: json['sub_category'] as String?,
        size: json['size'] as String?,
        netWeight: parseDecimal(json['net_weight']),
        plantType: json['plant_type'] as String?,
        terpenes: json['terpenes'] as String?,
        shortDescription: json['short_description'] as String?,
        longDescription: json['long_description'] as String?,
        thcMin: parseDecimal(json['thc_min']),
        thcMax: parseDecimal(json['thc_max']),
        cbdMin: parseDecimal(json['cbd_min']),
        cbdMax: parseDecimal(json['cbd_max']),
        imageUrl: json['image_url'] as String?,
        retailPriceCad: parseDecimal(json['retail_price_cad']),
        catalogueStockStatus: json['catalogue_stock_status'] as String?,
        storeStockStatus: json['store_stock_status'] as String?,
        isDelisted: json['is_delisted'] as bool? ?? false,
        variantOptions: (json['variant_options'] as List<dynamic>?)
                ?.map((v) => MkVariant.fromJson(v as Map<String, dynamic>))
                .toList() ??
            const [],
        badges: (json['badges'] as List<dynamic>?)
                ?.map((b) => MkBadge.fromJson(b as Map<String, dynamic>))
                .toList() ??
            const [],
      );
}

class MkProductList {
  const MkProductList({required this.total, required this.items});

  final int total;
  final List<MkProduct> items;

  factory MkProductList.fromJson(Map<String, dynamic> json) => MkProductList(
        total: json['total'] as int,
        items: (json['items'] as List<dynamic>)
            .map((p) => MkProduct.fromJson(p as Map<String, dynamic>))
            .toList(),
      );
}

class MkCompetitorStore {
  const MkCompetitorStore({required this.name, required this.city});
  final String name;
  final String? city;

  factory MkCompetitorStore.fromJson(Map<String, dynamic> json) => MkCompetitorStore(
        name: json['name'] as String? ?? 'Unknown store',
        city: json['city'] as String?,
      );
}

class MkCompetitorOffer {
  const MkCompetitorOffer({required this.store, required this.price, required this.distanceKm, required this.scrapedAt});

  final MkCompetitorStore store;
  final double price;
  final double? distanceKm;
  final DateTime? scrapedAt;

  factory MkCompetitorOffer.fromJson(Map<String, dynamic> json) => MkCompetitorOffer(
        store: MkCompetitorStore.fromJson(json['store'] as Map<String, dynamic>),
        price: parseDecimalRequired(json['price']),
        distanceKm: parseDecimal(json['distance_km']),
        scrapedAt: json['scraped_at'] == null ? null : DateTime.parse(json['scraped_at'] as String),
      );
}

/// Real current competitor offers only — mk-backend has no customer-facing
/// historical price series endpoint yet (only the admin market desk does),
/// so there is no trend chart here. See ProductMarketPublic's docstring:
/// "never estimated/fabricated."
class MkProductMarket {
  const MkProductMarket({required this.low, required this.median, required this.high, required this.offers});

  final double? low;
  final double? median;
  final double? high;
  final List<MkCompetitorOffer> offers;

  factory MkProductMarket.fromJson(Map<String, dynamic> json) => MkProductMarket(
        low: parseDecimal(json['low']),
        median: parseDecimal(json['median']),
        high: parseDecimal(json['high']),
        offers: (json['offers'] as List<dynamic>)
            .map((o) => MkCompetitorOffer.fromJson(o as Map<String, dynamic>))
            .toList(),
      );
}

/// Sitewide "how do our prices compare to nearby competitors" aggregate -
/// mirrors mk-backend's MarketSavingsSummaryPublic exactly (see
/// routers/products.py's get_market_savings_summary for how it's
/// computed: real per-product median comparisons only, never estimated).
class MkMarketSavingsSummary {
  const MkMarketSavingsSummary({required this.comparedCount, required this.cheaperCount, required this.avgSavingsPct});

  final int comparedCount;
  final int cheaperCount;
  final double? avgSavingsPct;

  factory MkMarketSavingsSummary.fromJson(Map<String, dynamic> json) => MkMarketSavingsSummary(
        comparedCount: json['compared_count'] as int,
        cheaperCount: json['cheaper_count'] as int,
        avgSavingsPct: (json['avg_savings_pct'] as num?)?.toDouble(),
      );
}
