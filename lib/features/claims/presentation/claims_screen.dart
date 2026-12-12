import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/router/app_router.dart';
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

/// Mirrors mk-frontend's pages/account/claims/index.js: an eligible-item
/// picker that expands into an inline claim form, matching OCS
/// Wholesale's own "Start a Claim" portal (the reference this feature was
/// modeled on), plus "My claims" below it. Launch scope, enforced
/// server-side too (see mk-backend's routers/claims.py): Vapes only,
/// within 48 hours of purchase.
class ClaimsScreen extends ConsumerStatefulWidget {
  const ClaimsScreen({super.key});

  @override
  ConsumerState<ClaimsScreen> createState() => _ClaimsScreenState();
}

class _ClaimsScreenState extends ConsumerState<ClaimsScreen> {
  int? _expandedOrderItemId;

  @override
  Widget build(BuildContext context) {
    final eligibleAsync = ref.watch(claimEligibleItemsProvider);
    final claimsAsync = ref.watch(myClaimsProvider);
    final reasonCodesAsync = ref.watch(claimReasonCodesProvider);

    return Scaffold(
      backgroundColor: MkColors.cream,
      body: SafeArea(
        child: Column(
          children: [
            const MkScreenHeader(title: 'Claims'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text('Start a claim', style: MkText.h3),
                  const SizedBox(height: 4),
                  Text(
                    'Claims are available for Vapes purchased within the last 48 hours.',
                    style: MkText.caption,
                  ),
                  const SizedBox(height: 14),
                  eligibleAsync.when(
                    loading: () => const Padding(padding: EdgeInsets.all(20), child: Center(child: CircularProgressIndicator())),
                    error: (e, s) => Text('Could not load eligible items.', style: MkText.bodySmall),
                    data: (items) {
                      if (items.isEmpty) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Text('No eligible items right now.', style: MkText.bodySmall.copyWith(color: MkColors.darkGray)),
                        );
                      }
                      return Column(
                        children: [
                          for (final item in items)
                            _EligibleItemCard(
                              item: item,
                              expanded: _expandedOrderItemId == item.orderItemId,
                              reasonCodes: reasonCodesAsync.value ?? const [],
                              onToggle: () => setState(
                                () => _expandedOrderItemId = _expandedOrderItemId == item.orderItemId ? null : item.orderItemId,
                              ),
                              onSubmitted: () => setState(() => _expandedOrderItemId = null),
                            ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 28),
                  Text('My claims', style: MkText.h3),
                  const SizedBox(height: 10),
                  claimsAsync.when(
                    loading: () => const Padding(padding: EdgeInsets.all(20), child: Center(child: CircularProgressIndicator())),
                    error: (e, s) => Text('Could not load your claims.', style: MkText.bodySmall),
                    data: (claims) {
                      if (claims.isEmpty) {
                        return Text('No claims filed yet.', style: MkText.bodySmall.copyWith(color: MkColors.darkGray));
                      }
                      return Column(
                        children: [for (final c in claims) _ClaimListRow(claim: c)],
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ClaimListRow extends StatelessWidget {
  const _ClaimListRow({required this.claim});
  final MkClaimListItem claim;

  @override
  Widget build(BuildContext context) {
    final color = _statusColors[claim.status] ?? MkColors.mutedGray;
    return InkWell(
      onTap: () => context.push(MkRoutes.claim(claim.id)),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(claim.claimNumber, style: MkText.bodySmall.copyWith(fontWeight: FontWeight.w700)),
                  Text('${claim.productName} · ${claim.reasonCode}', style: MkText.caption),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
              child: Text(
                claim.status[0].toUpperCase() + claim.status.substring(1),
                style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EligibleItemCard extends StatelessWidget {
  const _EligibleItemCard({
    required this.item,
    required this.expanded,
    required this.reasonCodes,
    required this.onToggle,
    required this.onSubmitted,
  });

  final MkClaimEligibleItem item;
  final bool expanded;
  final List<String> reasonCodes;
  final VoidCallback onToggle;
  final VoidCallback onSubmitted;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
      child: Column(
        children: [
          InkWell(
            onTap: onToggle,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: SizedBox(
                      width: 44,
                      height: 44,
                      child: item.imageUrl == null
                          ? Container(color: MkColors.cream)
                          : CachedNetworkImage(imageUrl: item.imageUrl!, fit: BoxFit.contain),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.productName, style: MkText.bodySmall.copyWith(fontWeight: FontWeight.w700)),
                        Text(
                          '${item.orderNumber} · ${DateFormat.yMMMd().format(item.placedAt.toLocal())}',
                          style: MkText.caption,
                        ),
                      ],
                    ),
                  ),
                  Icon(expanded ? Icons.expand_less : Icons.expand_more, color: MkColors.darkGray),
                ],
              ),
            ),
          ),
          if (expanded)
            _ClaimForm(item: item, reasonCodes: reasonCodes, onSubmitted: onSubmitted),
        ],
      ),
    );
  }
}

class _ClaimForm extends ConsumerStatefulWidget {
  const _ClaimForm({required this.item, required this.reasonCodes, required this.onSubmitted});
  final MkClaimEligibleItem item;
  final List<String> reasonCodes;
  final VoidCallback onSubmitted;

  @override
  ConsumerState<_ClaimForm> createState() => _ClaimFormState();
}

class _ClaimFormState extends ConsumerState<_ClaimForm> {
  String? _reasonCode;
  final _lotController = TextEditingController();
  final _commentsController = TextEditingController();
  int _units = 1;
  String? _productPhotoPath;
  String? _productPhotoUrl;
  String? _packagingPhotoPath;
  String? _packagingPhotoUrl;
  bool _uploadingProduct = false;
  bool _uploadingPackaging = false;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _lotController.dispose();
    _commentsController.dispose();
    super.dispose();
  }

  Future<void> _pickAndUpload({required bool isProduct}) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(leading: const Icon(Icons.camera_alt_outlined), title: const Text('Take photo'), onTap: () => Navigator.pop(context, ImageSource.camera)),
            ListTile(leading: const Icon(Icons.photo_library_outlined), title: const Text('Choose from gallery'), onTap: () => Navigator.pop(context, ImageSource.gallery)),
          ],
        ),
      ),
    );
    if (source == null) return;

    final picked = await ImagePicker().pickImage(source: source, imageQuality: 85);
    if (picked == null) return;

    setState(() {
      if (isProduct) {
        _productPhotoPath = picked.path;
        _uploadingProduct = true;
      } else {
        _packagingPhotoPath = picked.path;
        _uploadingPackaging = true;
      }
    });

    try {
      final url = await ref.read(claimsRepositoryProvider).uploadPhoto(picked.path);
      setState(() {
        if (isProduct) {
          _productPhotoUrl = url;
        } else {
          _packagingPhotoUrl = url;
        }
      });
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      setState(() {
        _uploadingProduct = false;
        _uploadingPackaging = false;
      });
    }
  }

  Future<void> _submit() async {
    if (_reasonCode == null || _lotController.text.trim().isEmpty) {
      setState(() => _error = 'Fill in the claim reason and lot number.');
      return;
    }
    if (_productPhotoUrl == null || _packagingPhotoUrl == null) {
      setState(() => _error = 'A photo of the product and a photo of the packaging (showing the lot code) are both required.');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await ref.read(submitClaimControllerProvider.notifier).submit(
            orderItemId: widget.item.orderItemId,
            reasonCode: _reasonCode!,
            units: _units,
            lotNumber: _lotController.text.trim(),
            additionalComments: _commentsController.text.trim().isEmpty ? null : _commentsController.text.trim(),
            productPhotoUrl: _productPhotoUrl!,
            packagingPhotoUrl: _packagingPhotoUrl!,
          );
      final result = ref.read(submitClaimControllerProvider);
      if (result.hasError) {
        setState(() => _error = result.error is ApiException ? (result.error as ApiException).message : 'Could not submit that claim.');
        return;
      }
      widget.onSubmitted();
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 16),
      decoration: const BoxDecoration(border: Border(top: BorderSide(color: MkColors.hairline))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Claim reason', style: MkText.caption.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            initialValue: _reasonCode,
            isExpanded: true,
            decoration: const InputDecoration(border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
            items: [for (final code in widget.reasonCodes) DropdownMenuItem(value: code, child: Text(code, style: MkText.body))],
            onChanged: (v) => setState(() => _reasonCode = v),
          ),
          const SizedBox(height: 12),
          Text('Lot number (printed on the packaging)', style: MkText.caption.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          TextField(controller: _lotController),
          const SizedBox(height: 12),
          Text('Number of units', style: MkText.caption.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Row(
            children: [
              IconButton(onPressed: _units > 1 ? () => setState(() => _units--) : null, icon: const Icon(Icons.remove_circle_outline)),
              Text('$_units', style: MkText.body),
              IconButton(onPressed: _units < widget.item.qty ? () => setState(() => _units++) : null, icon: const Icon(Icons.add_circle_outline)),
            ],
          ),
          const SizedBox(height: 12),
          Text('Additional comments', style: MkText.caption.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          TextField(controller: _commentsController, maxLines: 3),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _PhotoPicker(
                  label: 'Photo of the product',
                  path: _productPhotoPath,
                  uploading: _uploadingProduct,
                  onTap: () => _pickAndUpload(isProduct: true),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _PhotoPicker(
                  label: 'Photo of packaging (lot code)',
                  path: _packagingPhotoPath,
                  uploading: _uploadingPackaging,
                  onTap: () => _pickAndUpload(isProduct: false),
                ),
              ),
            ],
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(_error!, style: MkText.bodySmall.copyWith(color: MkColors.red)),
          ],
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _submitting ? null : _submit,
            child: Text(_submitting ? 'Submitting…' : 'Submit claim'),
          ),
        ],
      ),
    );
  }
}

class _PhotoPicker extends StatelessWidget {
  const _PhotoPicker({required this.label, required this.path, required this.uploading, required this.onTap});
  final String label;
  final String? path;
  final bool uploading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: MkText.caption, maxLines: 2),
        const SizedBox(height: 6),
        InkWell(
          onTap: uploading ? null : onTap,
          child: Container(
            height: 88,
            decoration: BoxDecoration(
              color: MkColors.cream,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: MkColors.hairline),
            ),
            child: uploading
                ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
                : path != null
                    ? ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.file(File(path!), fit: BoxFit.cover, width: double.infinity))
                    : const Center(child: Icon(Icons.add_a_photo_outlined, color: MkColors.mutedGray)),
          ),
        ),
      ],
    );
  }
}
