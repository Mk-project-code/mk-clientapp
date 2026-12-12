import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/mk_colors.dart';
import '../../../core/theme/mk_text.dart';
import '../../../core/widgets/address_autocomplete_field.dart';
import '../../../core/widgets/mk_screen_header.dart';
import '../../auth/application/auth_controller.dart';
import '../../shop/application/shop_providers.dart';
import '../application/cart_controller.dart';

/// Checkout, feeding mk-backend's POST /orders exactly (CreateOrderRequest).
/// delivery_address/delivery_postal are required client-side only when
/// fulfilment == 'delivery' — mirrors mk-frontend's checkout.js
/// step1Disabled rule; the backend schema itself doesn't hard-require them.
class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  String _fulfilment = 'pickup';
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _postalController = TextEditingController();
  final _unitController = TextEditingController();
  final _buzzerController = TextEditingController();

  @override
  void dispose() {
    _phoneController.dispose();
    _addressController.dispose();
    _postalController.dispose();
    _unitController.dispose();
    _buzzerController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final store = await ref.read(selectedStoreProvider.future);
    final user = ref.read(authControllerProvider).value;
    if (store == null || user == null) return;

    await ref.read(checkoutControllerProvider.notifier).placeOrder(
          storeSlug: store.slug,
          fulfilment: _fulfilment,
          contactName: user.name,
          contactEmail: user.email,
          contactPhone: _phoneController.text.trim().isEmpty ? null : _phoneController.text.trim(),
          deliveryAddress: _fulfilment == 'delivery' ? _addressController.text.trim() : null,
          deliveryPostal: _fulfilment == 'delivery' ? _postalController.text.trim() : null,
          deliveryUnitNumber: _fulfilment == 'delivery' && _unitController.text.trim().isNotEmpty ? _unitController.text.trim() : null,
          deliveryBuzzerCode: _fulfilment == 'delivery' && _buzzerController.text.trim().isNotEmpty ? _buzzerController.text.trim() : null,
        );

    final result = ref.read(checkoutControllerProvider);
    if (result.hasValue && result.value != null && mounted) {
      context.go('/');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Order ${result.value!.orderNumber} placed.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final checkoutState = ref.watch(checkoutControllerProvider);
    final errorMessage = checkoutState.hasError ? checkoutState.error.toString() : null;

    return Scaffold(
      backgroundColor: MkColors.cream,
      body: SafeArea(
        child: Column(
          children: [
            const MkScreenHeader(title: 'Checkout'),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Fulfilment', style: MkText.caption),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _FulfilmentOption(
                        label: 'Pickup',
                        selected: _fulfilment == 'pickup',
                        onTap: () => setState(() => _fulfilment = 'pickup'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _FulfilmentOption(
                        label: 'Delivery',
                        selected: _fulfilment == 'delivery',
                        onTap: () => setState(() => _fulfilment = 'delivery'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: MkColors.amberBg,
                    border: Border.all(color: MkColors.amber),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.badge_outlined, size: 18, color: MkColors.amber),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Please have a valid, non-expired government-issued photo ID (2 pieces if issued outside Ontario) and your '
                          'payment card ready to ${_fulfilment == 'delivery' ? 'receive your delivery' : 'pick up your order'}.',
                          style: MkText.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Text('Phone (optional)', style: MkText.caption),
                const SizedBox(height: 6),
                TextFormField(controller: _phoneController, keyboardType: TextInputType.phone),
                if (_fulfilment == 'delivery') ...[
                  const SizedBox(height: 18),
                  Text('Delivery address', style: MkText.caption),
                  const SizedBox(height: 6),
                  AddressAutocompleteField(
                    controller: _addressController,
                    labelText: null,
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter a delivery address' : null,
                    onSelect: (s) {
                      if (s.postalCode != null) _postalController.text = s.postalCode!;
                    },
                  ),
                  const SizedBox(height: 18),
                  Text('Postal code', style: MkText.caption),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _postalController,
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter a postal code' : null,
                  ),
                  const SizedBox(height: 18),
                  Text('Unit number (if applicable)', style: MkText.caption),
                  const SizedBox(height: 6),
                  TextFormField(controller: _unitController),
                  const SizedBox(height: 18),
                  Text('Buzzer code / name to page (if an apartment)', style: MkText.caption),
                  const SizedBox(height: 6),
                  TextFormField(controller: _buzzerController),
                  const SizedBox(height: 6),
                  Text(
                    "Our drivers never go up to individual units for safety. We'll use this to page you down to the vehicle.",
                    style: MkText.caption,
                  ),
                ],
                if (errorMessage != null) ...[
                  const SizedBox(height: 14),
                  Text(errorMessage, style: MkText.bodySmall.copyWith(color: MkColors.red)),
                ],
                const SizedBox(height: 28),
                ElevatedButton(
                  onPressed: checkoutState.isLoading ? null : _submit,
                  child: checkoutState.isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Text('Place order'),
                ),
              ],
            ),
          ),
        ),
      ),
            ],
          ),
        ),
      );
  }
}

class _FulfilmentOption extends StatelessWidget {
  const _FulfilmentOption({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? MkColors.tealTint : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: selected ? MkColors.teal : MkColors.lightGray, width: selected ? 1.5 : 1),
        ),
        child: Text(label, style: MkText.body.copyWith(fontWeight: FontWeight.w700)),
      ),
    );
  }
}
