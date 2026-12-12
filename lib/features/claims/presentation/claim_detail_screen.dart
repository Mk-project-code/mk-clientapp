import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/mk_colors.dart';
import '../../../core/theme/mk_text.dart';
import '../../../core/widgets/mk_screen_header.dart';
import '../application/claims_controller.dart';
import '../data/claim_models.dart';

const _statusColors = {
  'submitted': MkColors.amber,
  'approved': MkColors.teal,
  'denied': MkColors.red,
};

/// Matches mk-frontend's pages/account/claims/[id].js, itself modeled on
/// the OCS Wholesale "Claim Details" screen this feature was built from.
class ClaimDetailScreen extends ConsumerWidget {
  const ClaimDetailScreen({super.key, required this.claimId});
  final int claimId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final claimAsync = ref.watch(claimDetailProvider(claimId));

    return Scaffold(
      backgroundColor: MkColors.cream,
      body: SafeArea(
        child: Column(
          children: [
            const MkScreenHeader(title: 'Claim'),
            Expanded(
              child: claimAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, s) => Center(child: Text('Claim not found.', style: MkText.body)),
                data: (claim) => _ClaimDetailBody(claim: claim),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ClaimDetailBody extends StatelessWidget {
  const _ClaimDetailBody({required this.claim});
  final MkClaim claim;

  @override
  Widget build(BuildContext context) {
    final color = _statusColors[claim.status] ?? MkColors.mutedGray;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(child: Text('Claim ${claim.claimNumber}', style: MkText.h3)),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
              child: Text(
                claim.status[0].toUpperCase() + claim.status.substring(1),
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              _Field(label: 'Product Name', value: claim.productName),
              _Field(label: 'Store Name', value: claim.storeName),
              _Field(label: 'Store Address', value: claim.storeAddress),
              _Field(label: 'Order ID', value: claim.orderNumber),
              _Field(label: 'Purchase Date', value: DateFormat.yMMMd().add_jm().format(claim.createdAt.toLocal())),
              _Field(label: 'Product Category', value: claim.category),
              _Field(label: 'Claim Reason', value: claim.reasonCode),
              _Field(label: 'Item/SKU Number', value: claim.sku),
              _Field(label: 'Lot Number', value: claim.lotNumber),
              _Field(label: 'Packaging Size', value: claim.size),
              _Field(label: 'Number of Units', value: '${claim.units}'),
              _Field(label: 'Additional Comments', value: claim.additionalComments),
              if (claim.resolutionNotes != null) _Field(label: 'Resolution Notes', value: claim.resolutionNotes),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text('Supporting photos', style: MkText.bodySmall.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Row(
          children: [
            for (final photo in claim.photos)
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Column(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: CachedNetworkImage(imageUrl: photo.url, width: 120, height: 120, fit: BoxFit.cover),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      photo.photoType[0].toUpperCase() + photo.photoType.substring(1),
                      style: MkText.caption,
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({required this.label, required this.value});
  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: MkColors.hairline))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label.toUpperCase(), style: MkText.caption.copyWith(fontSize: 10.5, letterSpacing: 0.3)),
          const SizedBox(height: 2),
          Text(value?.isNotEmpty == true ? value! : '—', style: MkText.body.copyWith(fontSize: 14)),
        ],
      ),
    );
  }
}
