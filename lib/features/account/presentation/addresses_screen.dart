import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/mk_colors.dart';
import '../../../core/theme/mk_text.dart';
import '../../../core/widgets/address_autocomplete_field.dart';
import '../../../core/widgets/mk_screen_header.dart';
import '../application/account_extras_controller.dart';
import '../data/address_models.dart';

/// Mirrors mk-frontend's pages/account/delivery.js — the saved-address
/// book (app/routers/addresses.py), used to prefill checkout's delivery
/// fields (see mk-backend README's `addresses` note).
class AddressesScreen extends ConsumerWidget {
  const AddressesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final addressesAsync = ref.watch(addressesControllerProvider);

    return Scaffold(
      backgroundColor: MkColors.cream,
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddSheet(context, ref),
        child: const Icon(Icons.add),
      ),
      body: SafeArea(
        child: Column(
          children: [
            const MkScreenHeader(title: 'Delivery addresses'),
            Expanded(
              child: addressesAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, s) => Center(child: Text('Could not load your addresses.', style: MkText.body)),
                data: (addresses) {
                  if (addresses.isEmpty) {
                    return Center(child: Text('No saved addresses yet.', style: MkText.body));
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: addresses.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 10),
                    itemBuilder: (context, index) => _AddressRow(address: addresses[index]),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddSheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => const _AddAddressSheet(),
    );
  }
}

class _AddAddressSheet extends ConsumerStatefulWidget {
  const _AddAddressSheet();

  @override
  ConsumerState<_AddAddressSheet> createState() => _AddAddressSheetState();
}

class _AddAddressSheetState extends ConsumerState<_AddAddressSheet> {
  final _labelController = TextEditingController();
  final _addressController = TextEditingController();
  final _postalController = TextEditingController();
  final _unitController = TextEditingController();
  final _buzzerController = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _labelController.dispose();
    _addressController.dispose();
    _postalController.dispose();
    _unitController.dispose();
    _buzzerController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_addressController.text.trim().isEmpty || _postalController.text.trim().isEmpty) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(addressesControllerProvider.notifier).add(
            label: _labelController.text.trim().isEmpty ? 'Address' : _labelController.text.trim(),
            address: _addressController.text.trim(),
            postalCode: _postalController.text.trim(),
            unitNumber: _unitController.text.trim().isEmpty ? null : _unitController.text.trim(),
            buzzerCode: _buzzerController.text.trim().isEmpty ? null : _buzzerController.text.trim(),
          );
      if (mounted) Navigator.of(context).pop();
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Add address', style: MkText.h3),
            const SizedBox(height: 14),
            TextField(controller: _labelController, decoration: const InputDecoration(labelText: 'Label (e.g. Home)')),
            const SizedBox(height: 10),
            AddressAutocompleteField(
              controller: _addressController,
              labelText: 'Street address',
              onSelect: (s) {
                if (s.postalCode != null) _postalController.text = s.postalCode!;
              },
            ),
            const SizedBox(height: 10),
            TextField(controller: _postalController, decoration: const InputDecoration(labelText: 'Postal code')),
            const SizedBox(height: 10),
            TextField(
              controller: _unitController,
              decoration: const InputDecoration(labelText: 'Unit number (if applicable)'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _buzzerController,
              decoration: const InputDecoration(labelText: 'Buzzer code / name to page (if an apartment)'),
            ),
            const SizedBox(height: 8),
            Text(
              "Our drivers never go up to individual units for safety. We'll use this to page you down to the vehicle.",
              style: MkText.caption,
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: MkText.bodySmall.copyWith(color: MkColors.red)),
            ],
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving ? 'Saving…' : 'Save'),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddressRow extends ConsumerWidget {
  const _AddressRow({required this.address});
  final MkAddress address;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(address.label, style: MkText.h3.copyWith(fontSize: 14)),
                    if (address.isDefault) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(color: MkColors.tealTint, borderRadius: BorderRadius.circular(20)),
                        child: Text('Default', style: TextStyle(fontSize: 10, color: MkColors.teal700, fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ],
                ),
                Text(
                  '${address.address}${address.unitNumber != null ? ", Unit ${address.unitNumber}" : ""}, ${address.postalCode}',
                  style: MkText.bodySmall,
                ),
                if (address.buzzerCode != null)
                  Text('Buzzer/name to page: ${address.buzzerCode}', style: MkText.caption),
              ],
            ),
          ),
          if (!address.isDefault)
            TextButton(
              onPressed: () => ref.read(addressesControllerProvider.notifier).setDefault(address.id),
              child: const Text('Set default', style: TextStyle(fontSize: 12)),
            ),
          IconButton(
            onPressed: () => ref.read(addressesControllerProvider.notifier).remove(address.id),
            icon: const Icon(Icons.delete_outline, size: 20, color: MkColors.mutedGray),
          ),
        ],
      ),
    );
  }
}
