/// Mirrors mk-backend's ClaimEligibleItemPublic (app/schemas.py) - a past
/// order item currently eligible to file a claim against (Vapes, within
/// 48h of purchase, no active claim already filed - see routers/claims.py
/// for the server-side rule this list is already filtered by).
class MkClaimEligibleItem {
  const MkClaimEligibleItem({
    required this.orderItemId,
    required this.orderId,
    required this.orderNumber,
    required this.placedAt,
    required this.productId,
    required this.productName,
    this.brand,
    this.imageUrl,
    this.sku,
    this.gtin,
    this.size,
    required this.qty,
  });

  final int orderItemId;
  final int orderId;
  final String orderNumber;
  final DateTime placedAt;
  final int productId;
  final String productName;
  final String? brand;
  final String? imageUrl;
  final String? sku;
  final String? gtin;
  final String? size;
  final int qty;

  factory MkClaimEligibleItem.fromJson(Map<String, dynamic> json) => MkClaimEligibleItem(
        orderItemId: json['order_item_id'] as int,
        orderId: json['order_id'] as int,
        orderNumber: json['order_number'] as String,
        placedAt: DateTime.parse(json['placed_at'] as String),
        productId: json['product_id'] as int,
        productName: json['product_name'] as String,
        brand: json['brand'] as String?,
        imageUrl: json['image_url'] as String?,
        sku: json['sku'] as String?,
        gtin: json['gtin'] as String?,
        size: json['size'] as String?,
        qty: json['qty'] as int,
      );
}

class MkClaimPhoto {
  const MkClaimPhoto({required this.id, required this.photoType, required this.url});

  final int id;
  final String photoType; // product | packaging
  final String url;

  factory MkClaimPhoto.fromJson(Map<String, dynamic> json) =>
      MkClaimPhoto(id: json['id'] as int, photoType: json['photo_type'] as String, url: json['url'] as String);
}

/// Mirrors mk-backend's ClaimPublic.
class MkClaim {
  const MkClaim({
    required this.id,
    required this.claimNumber,
    required this.status,
    required this.productName,
    this.brand,
    required this.category,
    this.sku,
    this.gtin,
    this.size,
    required this.reasonCode,
    required this.units,
    required this.lotNumber,
    this.additionalComments,
    required this.orderId,
    required this.orderNumber,
    required this.storeName,
    this.storeAddress,
    this.resolutionNotes,
    this.resolvedAt,
    required this.createdAt,
    required this.photos,
  });

  final int id;
  final String claimNumber;
  final String status; // submitted | approved | denied
  final String productName;
  final String? brand;
  final String category;
  final String? sku;
  final String? gtin;
  final String? size;
  final String reasonCode;
  final int units;
  final String lotNumber;
  final String? additionalComments;
  final int orderId;
  final String orderNumber;
  final String storeName;
  final String? storeAddress;
  final String? resolutionNotes;
  final DateTime? resolvedAt;
  final DateTime createdAt;
  final List<MkClaimPhoto> photos;

  factory MkClaim.fromJson(Map<String, dynamic> json) => MkClaim(
        id: json['id'] as int,
        claimNumber: json['claim_number'] as String,
        status: json['status'] as String,
        productName: json['product_name'] as String,
        brand: json['brand'] as String?,
        category: json['category'] as String,
        sku: json['sku'] as String?,
        gtin: json['gtin'] as String?,
        size: json['size'] as String?,
        reasonCode: json['reason_code'] as String,
        units: json['units'] as int,
        lotNumber: json['lot_number'] as String,
        additionalComments: json['additional_comments'] as String?,
        orderId: json['order_id'] as int,
        orderNumber: json['order_number'] as String,
        storeName: json['store_name'] as String,
        storeAddress: json['store_address'] as String?,
        resolutionNotes: json['resolution_notes'] as String?,
        resolvedAt: json['resolved_at'] == null ? null : DateTime.parse(json['resolved_at'] as String),
        createdAt: DateTime.parse(json['created_at'] as String),
        photos: (json['photos'] as List<dynamic>).map((p) => MkClaimPhoto.fromJson(p as Map<String, dynamic>)).toList(),
      );
}

/// Lighter shape for the "My claims" list - mirrors ClaimListItemPublic.
class MkClaimListItem {
  const MkClaimListItem({
    required this.id,
    required this.claimNumber,
    required this.status,
    required this.productName,
    required this.reasonCode,
    required this.createdAt,
  });

  final int id;
  final String claimNumber;
  final String status;
  final String productName;
  final String reasonCode;
  final DateTime createdAt;

  factory MkClaimListItem.fromJson(Map<String, dynamic> json) => MkClaimListItem(
        id: json['id'] as int,
        claimNumber: json['claim_number'] as String,
        status: json['status'] as String,
        productName: json['product_name'] as String,
        reasonCode: json['reason_code'] as String,
        createdAt: DateTime.parse(json['created_at'] as String),
      );
}
