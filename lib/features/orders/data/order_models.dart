import 'package:flutter/material.dart';

import '../../../core/network/json_utils.dart';

/// Maps the backend's plain Unicode timeline glyphs (✓ / ● / ○ — see
/// order_timeline() in mk-backend's orders.py) to real vector icons.
/// The bundled Poppins/WorkSans font files don't include glyphs for
/// these characters, so rendering them as Text silently tofu-boxes —
/// same root cause as the emoji rendering bug found elsewhere this
/// session, same fix (vector icons instead of font glyphs).
IconData timelineIconData(String icon) {
  switch (icon) {
    case '✓':
      return Icons.check;
    case '●':
      return Icons.circle;
    default:
      return Icons.circle_outlined;
  }
}

/// Mirrors mk-backend's OrderItemPublic/OrderPublic/TimelineStepPublic
/// (app/schemas.py).
class MkOrderItem {
  const MkOrderItem({
    required this.productId,
    required this.productName,
    this.productCategory,
    this.imageUrl,
    required this.qty,
    required this.unitPrice,
    required this.lineTotal,
  });

  final int productId;
  final String productName;
  final String? productCategory;
  final String? imageUrl;
  final int qty;
  final double unitPrice;
  final double lineTotal;

  factory MkOrderItem.fromJson(Map<String, dynamic> json) => MkOrderItem(
        productId: json['product_id'] as int,
        productName: json['product_name'] as String,
        productCategory: json['product_category'] as String?,
        imageUrl: json['image_url'] as String?,
        qty: json['qty'] as int,
        unitPrice: parseDecimalRequired(json['unit_price']),
        lineTotal: parseDecimalRequired(json['line_total']),
      );
}

/// `bg`/`fg` are real hex colors the backend already computed to match
/// the original prototype's timelineFor() exactly (see mk-backend's
/// orders.py) — ported through as-is, not re-derived client-side.
class MkTimelineStep {
  const MkTimelineStep({required this.label, required this.icon, required this.stateLabel, required this.bg, required this.fg});

  final String label;
  final String icon;
  final String stateLabel;
  final String bg;
  final String fg;

  factory MkTimelineStep.fromJson(Map<String, dynamic> json) => MkTimelineStep(
        label: json['label'] as String,
        icon: json['icon'] as String,
        stateLabel: json['state_label'] as String,
        bg: json['bg'] as String,
        fg: json['fg'] as String,
      );
}

class MkOrder {
  const MkOrder({
    required this.id,
    required this.orderNumber,
    required this.fulfilment,
    required this.status,
    required this.statusLabel,
    required this.subtotal,
    required this.tax,
    required this.total,
    required this.placedAt,
    required this.items,
    required this.timeline,
    this.fulfilmentSlot,
    this.deliveryEta,
    this.deliveryDriver,
    this.deliveryAddress,
  });

  final int id;
  final String orderNumber;
  final String fulfilment; // 'delivery' | 'pickup'
  final String status;
  final String statusLabel;
  final double subtotal;
  final double tax;
  final double total;
  final DateTime placedAt;
  final List<MkOrderItem> items;
  final List<MkTimelineStep> timeline;
  final String? fulfilmentSlot;
  final String? deliveryEta;
  final String? deliveryDriver;
  final String? deliveryAddress;

  factory MkOrder.fromJson(Map<String, dynamic> json) => MkOrder(
        id: json['id'] as int,
        orderNumber: json['order_number'] as String,
        fulfilment: json['fulfilment'] as String,
        status: json['status'] as String,
        statusLabel: json['status_label'] as String,
        subtotal: parseDecimalRequired(json['subtotal']),
        tax: parseDecimalRequired(json['tax']),
        total: parseDecimalRequired(json['total']),
        placedAt: DateTime.parse(json['placed_at'] as String),
        items: (json['items'] as List<dynamic>)
            .map((i) => MkOrderItem.fromJson(i as Map<String, dynamic>))
            .toList(),
        timeline: (json['timeline'] as List<dynamic>)
            .map((t) => MkTimelineStep.fromJson(t as Map<String, dynamic>))
            .toList(),
        fulfilmentSlot: json['fulfilment_slot'] as String?,
        deliveryEta: json['delivery_eta'] as String?,
        deliveryDriver: json['delivery_driver'] as String?,
        deliveryAddress: json['delivery_address'] as String?,
      );
}
