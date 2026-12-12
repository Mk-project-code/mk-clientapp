/// mk-backend serializes Pydantic `Decimal` fields as JSON **strings**
/// (e.g. `"retail_price_cad": "31.49"`, `"thc_min": "22.0000"`), not JSON
/// numbers — confirmed directly against a live response, not assumed.
/// Every model field backed by a `Decimal` on the backend (prices,
/// THC/CBD ranges, cart/order totals, competitor offer prices, pack
/// size/net weight) must parse through this helper instead of a bare
/// `as num?` cast, which throws a TypeError on the string form and —
/// inside a FutureProvider — fails silently into AsyncError with no
/// visible symptom beyond "the data just isn't there."
double? parseDecimal(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value);
  return null;
}

/// Non-nullable variant for fields the backend never actually omits
/// (e.g. RewardsPublic.points_value) — throws with a clear message
/// instead of silently coercing to 0 if the field is ever truly absent.
double parseDecimalRequired(dynamic value) {
  final parsed = parseDecimal(value);
  if (parsed == null) {
    throw FormatException('Expected a Decimal-shaped value, got: $value');
  }
  return parsed;
}
