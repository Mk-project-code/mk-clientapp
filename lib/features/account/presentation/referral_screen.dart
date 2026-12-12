import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/mk_colors.dart';
import '../../../core/theme/mk_text.dart';
import '../../../core/widgets/mk_screen_header.dart';
import '../application/account_extras_controller.dart';

/// Real referral code + real referred-customer count (GET /referrals/me,
/// app/routers/referrals.py) — the "+500 pts when they place a first
/// order" copy from the UX mockup is left out here since that reward
/// amount isn't returned by the backend; stating it would be a guess.
class ReferralScreen extends ConsumerWidget {
  const ReferralScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final referralAsync = ref.watch(referralProvider);

    return Scaffold(
      backgroundColor: MkColors.cream,
      body: SafeArea(
        child: Column(
          children: [
            const MkScreenHeader(title: 'Refer a friend'),
            Expanded(
              child: referralAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, s) => Center(child: Text('Could not load your referral code.', style: MkText.body)),
                data: (referral) => Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
                        child: Column(
                          children: [
                            Text('Your code', style: MkText.caption),
                            const SizedBox(height: 6),
                            Text(referral.code, style: MkText.h1.copyWith(letterSpacing: 2)),
                            const SizedBox(height: 14),
                            OutlinedButton.icon(
                              onPressed: () {
                                Clipboard.setData(ClipboardData(text: referral.code));
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Code copied')),
                                );
                              },
                              icon: const Icon(Icons.copy, size: 16),
                              label: const Text('Copy code'),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text('${referral.referredCount} friend${referral.referredCount == 1 ? '' : 's'} referred so far',
                          style: MkText.bodySmall),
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
