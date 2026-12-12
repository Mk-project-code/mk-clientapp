import 'package:flutter/material.dart';

import '../../../core/theme/mk_colors.dart';
import '../data/product_models.dart';

/// Shared product-display helpers, matching mk-frontend's
/// lib/productDisplay.js — used by both the Shop grid's ProductCard and
/// the product detail screen, so stock/potency rendering can't drift
/// between the two the way it previously did (the old PDP checked
/// store_stock_status against 'in_stock'/'out_of_stock', which never
/// matches the backend's real 'in'/'low'/'out'/'unknown' values).

/// Truncates (never rounds) a potency percentage string — a batch that
/// tested at 31.849% is legally 31.84%, and rounding up would overstate it.
String? truncatePotency(double? value) {
  if (value == null) return null;
  final str = value.toString();
  final dot = str.indexOf('.');
  if (dot == -1) return '$str.00';
  return str.substring(0, (dot + 3).clamp(0, str.length)).padRight(dot + 3, '0');
}

String? potencyRange(double? min, double? max) {
  final tMin = truncatePotency(min);
  final tMax = truncatePotency(max);
  if (tMin == null || tMax == null) return null;
  return tMin == tMax ? '$tMin%' : '$tMin-$tMax%';
}

/// Only meaningful when the size string's own unit is actually grams - not
/// mg, capsule/pack counts, or mL, where "$/g" doesn't mean anything
/// comparable (an edible's "$/g" would be dominated by inert filler
/// weight, not the active ingredient). `netWeight` itself is unreliable
/// (null for almost every product in the OCS import), so this parses the
/// gram quantity straight out of the size string instead, matching
/// mk-frontend's lib/productDisplay.js pricePerGram exactly.
double? pricePerGram(MkProduct product) {
  final price = product.retailPriceCad;
  final size = product.size;
  if (price == null || size == null) return null;
  final s = size.trim().toLowerCase();
  final compound = RegExp(r'^(\d+(?:\.\d+)?)\s*x\s*(\d+(?:\.\d+)?)\s*g\b').firstMatch(s);
  double? grams;
  if (compound != null) {
    grams = double.parse(compound.group(1)!) * double.parse(compound.group(2)!);
  } else {
    final single = RegExp(r'^(\d+(?:\.\d+)?)\s*g\b').firstMatch(s);
    grams = single != null ? double.parse(single.group(1)!) : null;
  }
  return (grams != null && grams > 0) ? price / grams : null;
}

/// Store-specific status wins when known, falling back to the
/// catalogue-wide flag, then an honest "not confirmed" rather than
/// guessing.
({String label, Color color}) stockMeta(MkProduct product) {
  switch (product.storeStockStatus) {
    case 'in':
      return (label: 'In stock', color: MkColors.teal);
    case 'low':
      return (label: 'Limited stock', color: MkColors.amber);
    case 'out':
      return (label: 'Out of stock', color: MkColors.red);
  }
  if (product.catalogueStockStatus == 'YES') return (label: 'In stock', color: MkColors.teal);
  if (product.catalogueStockStatus == 'NO') return (label: 'Out of stock', color: MkColors.red);
  return (label: 'Availability not confirmed', color: MkColors.mutedGray);
}

/// Strips HTML tags from the OCS catalogue's description fields down to
/// plain text with real line breaks — not a full sanitized-HTML renderer
/// (web's sanitizeDescriptionHtml + dangerouslySetInnerHTML), since most
/// descriptions in this catalogue are already plain text and pulling in
/// an HTML-rendering package for the rare tagged one isn't worth it here.
String plainTextDescription(String html) {
  var text = html.replaceAll(RegExp(r'<\s*(br|p|li)[^>]*>', caseSensitive: false), '\n');
  text = text.replaceAll(RegExp(r'<[^>]+>'), '');
  text = text.replaceAll(RegExp(r'\n{3,}'), '\n\n');
  return text.trim();
}
