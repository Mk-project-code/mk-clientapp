import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/mk_colors.dart';
import '../../../core/theme/mk_text.dart';
import '../application/age_gate_controller.dart';

/// Matches components/AgeGate.js exactly: a compact centered modal card
/// on a navy background, not a full-page form — an earlier version of
/// this screen had an oversized logo, a province dropdown that doesn't
/// exist on web (MontKailash only operates one Ontario authorization —
/// there's nothing to pick), and a "remember me" toggle web doesn't have
/// either (web always persists on confirm).
///
/// Confirming here does not itself grant catalogue access; it only
/// updates [AgeGateController]'s state. The router's redirect guard is
/// what actually admits the customer past this screen.
class AgeGateScreen extends ConsumerWidget {
  const AgeGateScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncState = ref.watch(ageGateControllerProvider);

    return Scaffold(
      backgroundColor: MkColors.deepNavy,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: asyncState.when(
              loading: () => const CircularProgressIndicator(color: Colors.white),
              error: (error, stackTrace) => Text(
                'Something went wrong loading this screen.',
                style: MkText.body.copyWith(color: Colors.white),
              ),
              data: (state) => const _AgeGateCard(),
            ),
          ),
        ),
      ),
    );
  }
}

class _AgeGateCard extends ConsumerWidget {
  const _AgeGateCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(ageGateControllerProvider.notifier);

    return Container(
      constraints: const BoxConstraints(maxWidth: 440),
      padding: const EdgeInsets.fromLTRB(36, 40, 36, 40),
      decoration: BoxDecoration(
        color: MkColors.cream,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.25), blurRadius: 40, offset: const Offset(0, 20))],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SvgPicture.asset('assets/images/mk_logo.svg', height: 46),
          const SizedBox(height: 10),
          Text('Cannabis Retail · Ontario', style: MkText.caption.copyWith(fontSize: 12, fontWeight: FontWeight.w400, color: MkColors.darkGray)),
          const SizedBox(height: 28),
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(color: MkColors.tealTint, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: Text('19+', style: MkText.price(fontSize: 18).copyWith(color: MkColors.teal)),
          ),
          const SizedBox(height: 20),
          Text(
            'You must be 19 years of age or older to enter this site',
            style: MkText.h3.copyWith(fontSize: 20, fontWeight: FontWeight.w700),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 10),
          Text(
            'This site sells regulated cannabis products available only to adults in Ontario. '
            'Confirming does not verify identification. Proof of age is required at pickup or delivery.',
            style: MkText.bodySmall.copyWith(fontSize: 14, height: 1.55, color: MkColors.darkGray),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 26),
          Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: ElevatedButton(
                  onPressed: () async {
                    await controller.confirm();
                    if (context.mounted) context.go(MkRoutes.home);
                  },
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                  ),
                  child: const Text('I am 19 or older', maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
              ),
              const SizedBox(width: 12),
              OutlinedButton(
                onPressed: () => context.go(MkRoutes.notEligible),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                ),
                child: const Text('Exit'),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Text.rich(
            TextSpan(
              style: MkText.caption.copyWith(fontSize: 12, fontWeight: FontWeight.w400, color: MkColors.mutedGray),
              children: [
                const TextSpan(text: 'By continuing you agree to our '),
                TextSpan(
                  text: 'Terms',
                  style: const TextStyle(color: MkColors.darkGray, decoration: TextDecoration.underline, fontWeight: FontWeight.w600),
                  recognizer: TapGestureRecognizer()..onTap = () => context.push('/legal?doc=terms'),
                ),
                const TextSpan(text: ' and '),
                TextSpan(
                  text: 'Privacy Policy',
                  style: const TextStyle(color: MkColors.darkGray, decoration: TextDecoration.underline, fontWeight: FontWeight.w600),
                  recognizer: TapGestureRecognizer()..onTap = () => context.push('/legal?doc=privacy'),
                ),
                const TextSpan(text: '.'),
              ],
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
