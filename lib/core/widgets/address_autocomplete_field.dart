import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/account/application/account_extras_controller.dart';
import '../../features/account/data/address_models.dart';
import '../theme/mk_colors.dart';
import '../theme/mk_text.dart';

/// Debounced street-address autofill, backed by GET /geocode/search (see
/// mk-backend/app/geocoding.py's nominatim_search_addresses) - mirrors
/// mk-frontend's components/AddressAutocomplete.js. Used by both the
/// saved-address sheet (addresses_screen.dart) and checkout
/// (checkout_screen.dart), so it lives in core/widgets rather than under
/// either feature.
///
/// Controlled like a plain TextEditingController-backed field so the
/// caller still owns the typed text even before any suggestion is
/// picked; `onSelect` hands back the suggestion's postal code/lat/lng too,
/// not just the address string, so the caller can fill those fields
/// without a second lookup.
class AddressAutocompleteField extends ConsumerStatefulWidget {
  const AddressAutocompleteField({
    super.key,
    required this.controller,
    required this.onSelect,
    this.labelText,
    this.validator,
  });

  final TextEditingController controller;
  final ValueChanged<MkAddressSuggestion> onSelect;
  final String? labelText;
  final FormFieldValidator<String>? validator;

  @override
  ConsumerState<AddressAutocompleteField> createState() => _AddressAutocompleteFieldState();
}

const _minQueryLength = 3;
const _debounce = Duration(milliseconds: 400);

class _AddressAutocompleteFieldState extends ConsumerState<AddressAutocompleteField> {
  List<MkAddressSuggestion> _suggestions = [];
  Timer? _debounceTimer;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChanged);
    _debounceTimer?.cancel();
    super.dispose();
  }

  void _onChanged() {
    final query = widget.controller.text.trim();
    _debounceTimer?.cancel();
    if (query.length < _minQueryLength) {
      if (_suggestions.isNotEmpty) setState(() => _suggestions = []);
      return;
    }
    _debounceTimer = Timer(_debounce, () async {
      try {
        final results = await ref.read(addressRepositoryProvider).search(query);
        if (mounted) setState(() => _suggestions = results);
      } catch (_) {
        // A failed/slow autocomplete shouldn't block typing a plain
        // address by hand - just leave the suggestion list empty.
      }
    });
  }

  void _pick(MkAddressSuggestion s) {
    widget.controller.text = s.address;
    widget.onSelect(s);
    setState(() => _suggestions = []);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormField(
          controller: widget.controller,
          decoration: InputDecoration(labelText: widget.labelText),
          validator: widget.validator,
        ),
        if (_suggestions.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 4),
            constraints: const BoxConstraints(maxHeight: 180),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: MkColors.hairline),
              borderRadius: BorderRadius.circular(8),
            ),
            child: ListView.builder(
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              itemCount: _suggestions.length,
              itemBuilder: (context, i) {
                final s = _suggestions[i];
                return ListTile(
                  dense: true,
                  title: Text(s.address, style: MkText.bodySmall),
                  onTap: () => _pick(s),
                );
              },
            ),
          ),
      ],
    );
  }
}
