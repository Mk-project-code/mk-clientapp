import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/mk_colors.dart';
import '../../../core/theme/mk_text.dart';
import '../../../core/widgets/mk_screen_header.dart';
import '../application/orders_controller.dart';
import '../data/order_models.dart';

/// Matches pages/account/orders/[id]/track.js exactly: title + status
/// chip, a real vertical timeline using the backend's own bg/fg/icon per
/// step (order_timeline() in mk-backend, same source Home's compact
/// timeline already uses — this screen previously ignored those real
/// colors for a generic hardcoded teal/gray scheme), a delivery-ETA or
/// pickup-slot section depending on fulfilment type, and the same
/// "Estimated" footnote.
///
/// No route map — mk-backend's OrderPublic has no GPS coordinates, only
/// delivery_eta/delivery_driver as plain display strings.
class OrderDetailScreen extends ConsumerWidget {
  const OrderDetailScreen({required this.orderId, super.key});

  final int orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orderAsync = ref.watch(orderDetailProvider(orderId));

    return Scaffold(
      backgroundColor: MkColors.cream,
      body: SafeArea(
        child: Column(
          children: [
            const MkScreenHeader(),
            Expanded(
              child: orderAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, stackTrace) => Center(child: Text('Could not load this order.', style: MkText.body)),
                data: (order) => _OrderBody(order: order),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrderBody extends StatelessWidget {
  const _OrderBody({required this.order});
  final MkOrder order;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: MkColors.lightGray),
            boxShadow: [BoxShadow(color: MkColors.deepNavy.withValues(alpha: 0.05), blurRadius: 8, offset: const Offset(0, 2))],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: Text(order.orderNumber, style: MkText.h2.copyWith(fontSize: 20, color: MkColors.deepNavy))),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(color: MkColors.tealTint, borderRadius: BorderRadius.circular(999)),
                    child: Text(order.statusLabel, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: MkColors.teal700)),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '${_formatDateTime(order.placedAt)} · ${order.items.length} item${order.items.length == 1 ? '' : 's'} · \$${order.total.toStringAsFixed(2)}',
                style: MkText.caption.copyWith(fontSize: 12.5, fontWeight: FontWeight.w400, color: MkColors.darkGray),
              ),
              const SizedBox(height: 20),
              Column(
                children: [for (final step in order.timeline) _TimelineRow(step: step)],
              ),
              if (order.fulfilment == 'delivery' && order.deliveryEta != null) ...[
                const Divider(height: 1, color: MkColors.hairline),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.access_time, size: 14, color: MkColors.darkGray),
                        const SizedBox(width: 6),
                        Text('Estimated arrival', style: MkText.caption.copyWith(fontSize: 12.5, fontWeight: FontWeight.w400, color: MkColors.darkGray)),
                      ],
                    ),
                    Text(order.deliveryEta!, style: MkText.h3.copyWith(fontSize: 14, color: MkColors.deepNavy)),
                  ],
                ),
                if (order.deliveryDriver != null) ...[
                  const SizedBox(height: 6),
                  Text('Driver: ${order.deliveryDriver}', style: MkText.bodySmall.copyWith(fontSize: 12.5)),
                ],
                const SizedBox(height: 8),
              ] else if (order.fulfilment == 'pickup' && order.fulfilmentSlot != null) ...[
                Text(order.fulfilmentSlot!, style: MkText.bodySmall.copyWith(fontSize: 13, color: MkColors.darkGray)),
                const SizedBox(height: 8),
              ],
              Text(
                'Estimated · status refreshed a few minutes ago.',
                style: MkText.caption.copyWith(fontSize: 11.5, fontWeight: FontWeight.w400, color: MkColors.mutedGray),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: MkColors.lightGray),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Items', style: MkText.h3),
              const SizedBox(height: 10),
              for (final item in order.items)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Expanded(child: Text('${item.qty}× ${item.productName}', style: MkText.body.copyWith(fontSize: 13))),
                      Text('\$${item.lineTotal.toStringAsFixed(2)}', style: MkText.price(fontSize: 13)),
                    ],
                  ),
                ),
              const Divider(height: 20, color: MkColors.hairline),
              Row(
                children: [
                  Text('Total', style: MkText.h3.copyWith(fontSize: 14)),
                  const Spacer(),
                  Text('\$${order.total.toStringAsFixed(2)}', style: MkText.price(fontSize: 16)),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _formatDateTime(DateTime d) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final hour12 = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final minute = d.minute.toString().padLeft(2, '0');
    final period = d.hour < 12 ? 'AM' : 'PM';
    return '${months[d.month - 1]} ${d.day}, ${d.year}, $hour12:$minute $period';
  }
}

/// Real backend-computed icon/bg/fg per step — same data Home's compact
/// timeline uses, rendered here as web's vertical list instead.
class _TimelineRow extends StatelessWidget {
  const _TimelineRow({required this.step});
  final MkTimelineStep step;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(color: _parseHex(step.bg), shape: BoxShape.circle),
            alignment: Alignment.center,
            child: Icon(timelineIconData(step.icon), size: 14, color: _parseHex(step.fg)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(step.label, style: MkText.body.copyWith(fontSize: 13.5, fontWeight: FontWeight.w700)),
                Text(step.stateLabel, style: MkText.caption.copyWith(fontSize: 11.5, fontWeight: FontWeight.w400, color: MkColors.darkGray)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Color _parseHex(String hex) => Color(int.parse(hex.replaceFirst('#', 'FF'), radix: 16));
