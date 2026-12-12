import '../../shop/data/product_models.dart';

/// Mirrors mk-backend's JournalEntryPublic (app/schemas.py). `product` is
/// null for a free-text entry not tied to a specific catalogue item.
class MkJournalEntry {
  const MkJournalEntry({
    required this.id,
    this.product,
    this.strainName,
    this.effects,
    this.rating,
    this.notes,
    required this.createdAt,
  });

  final int id;
  final MkProduct? product;
  final String? strainName;
  final String? effects;
  final int? rating;
  final String? notes;
  final DateTime createdAt;

  factory MkJournalEntry.fromJson(Map<String, dynamic> json) => MkJournalEntry(
        id: json['id'] as int,
        product: json['product'] == null ? null : MkProduct.fromJson(json['product'] as Map<String, dynamic>),
        strainName: json['strain_name'] as String?,
        effects: json['effects'] as String?,
        rating: json['rating'] as int?,
        notes: json['notes'] as String?,
        createdAt: DateTime.parse(json['created_at'] as String),
      );
}
