import 'package:flutter/material.dart';

import '../../../core/theme/mk_colors.dart';
import '../../../core/theme/mk_text.dart';

/// Shown when the customer declines the age confirmation ("No, I'm not").
///
/// This is a dead end by design — no route back into the catalogue exists
/// from here. It is not persisted (see AgeGateController's class comment):
/// relaunching the app returns to the age gate rather than permanently
/// locking the device out, since a decline may simply be a misclick.
class NotEligibleScreen extends StatelessWidget {
  const NotEligibleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MkColors.cream,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.block_rounded, size: 56, color: MkColors.mutedGray),
                const SizedBox(height: 24),
                Text('Access restricted', style: MkText.h1, textAlign: TextAlign.center),
                const SizedBox(height: 12),
                Text(
                  'MontKailash Cannabis is only available to adults of legal '
                  'age in Ontario. If this was a mistake, you can restart '
                  'and confirm your age again.',
                  style: MkText.body,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
