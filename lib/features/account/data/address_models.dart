/// Mirrors mk-backend's AddressPublic (app/schemas.py).
class MkAddress {
  const MkAddress({
    required this.id,
    required this.label,
    required this.address,
    required this.postalCode,
    required this.unitNumber,
    required this.buzzerCode,
    required this.isDefault,
  });

  final int id;
  final String label;
  final String address;
  final String postalCode;
  final String? unitNumber;
  final String? buzzerCode;
  final bool isDefault;

  factory MkAddress.fromJson(Map<String, dynamic> json) => MkAddress(
        id: json['id'] as int,
        label: json['label'] as String,
        address: json['address'] as String,
        postalCode: json['postal_code'] as String,
        unitNumber: json['unit_number'] as String?,
        buzzerCode: json['buzzer_code'] as String?,
        isDefault: json['is_default'] as bool,
      );
}

/// One free-text address search result - mirrors mk-backend's
/// AddressSuggestion (app/schemas.py), backing GET /geocode/search.
class MkAddressSuggestion {
  const MkAddressSuggestion({required this.address, required this.postalCode, required this.latitude, required this.longitude});

  final String address;
  final String? postalCode;
  final double latitude;
  final double longitude;

  factory MkAddressSuggestion.fromJson(Map<String, dynamic> json) => MkAddressSuggestion(
        address: json['address'] as String,
        postalCode: json['postal_code'] as String?,
        latitude: double.parse(json['latitude'].toString()),
        longitude: double.parse(json['longitude'].toString()),
      );
}
