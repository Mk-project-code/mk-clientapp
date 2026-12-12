import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/mk_colors.dart';
import '../../../core/theme/mk_text.dart';
import '../../../core/widgets/google_g_icon.dart';
import '../application/auth_controller.dart';

/// Matches pages/account/login.js's Google button placement and styling
/// (above the "OR" divider, a plain outlined button with the official G
/// mark + "Continue with Google") - shared by both sign_in_screen.dart and
/// sign_up_screen.dart since either entry point hits the same backend
/// behavior (auth.py's google_signin links-or-creates either way, see
/// that endpoint's own docstring).
class GoogleSignInButton extends ConsumerWidget {
  const GoogleSignInButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isLoading = ref.watch(authControllerProvider).isLoading;
    ref.listen(authControllerProvider, (previous, next) {
      if (next.hasValue && next.value != null) context.go(MkRoutes.home);
    });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton(
          onPressed: isLoading ? null : () => ref.read(authControllerProvider.notifier).signInWithGoogle(),
          style: OutlinedButton.styleFrom(
            side: BorderSide(color: MkColors.lightGray),
            padding: const EdgeInsets.symmetric(vertical: 13),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const GoogleGIcon(size: 18),
              const SizedBox(width: 10),
              Text('Continue with Google', style: MkText.body.copyWith(fontSize: 14, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(child: Divider(color: MkColors.lightGray)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Text('OR', style: MkText.caption.copyWith(fontSize: 11, color: MkColors.mutedGray)),
            ),
            Expanded(child: Divider(color: MkColors.lightGray)),
          ],
        ),
      ],
    );
  }
}
