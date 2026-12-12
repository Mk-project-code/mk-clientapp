import '../../../core/network/json_utils.dart';
import '../../shop/data/product_models.dart';
import '../../shop/data/store_models.dart';

/// Mirrors mk-backend's CartItemPublic/CartPublic (app/schemas.py).
class MkCartItem {
  const MkCartItem({required this.product, required this.qty, required this.lineTotal});

  final MkProduct product;
  final int qty;
  final double? lineTotal;

  factory MkCartItem.fromJson(Map<String, dynamic> json) => MkCartItem(
        product: MkProduct.fromJson(json['product'] as Map<String, dynamic>),
        qty: json['qty'] as int,
        lineTotal: parseDecimal(json['line_total']),
      );
}

class MkCart {
  const MkCart({required this.id, required this.store, required this.items, required this.subtotal, required this.itemCount});

  final int id;
  final MkStore store;
  final List<MkCartItem> items;
  final double subtotal;
  final int itemCount;

  factory MkCart.fromJson(Map<String, dynamic> json) => MkCart(
        id: json['id'] as int,
        store: MkStore.fromJson(json['store'] as Map<String, dynamic>),
        items: (json['items'] as List<dynamic>)
            .map((i) => MkCartItem.fromJson(i as Map<String, dynamic>))
            .toList(),
        subtotal: parseDecimalRequired(json['subtotal']),
        itemCount: json['item_count'] as int,
      );
}
