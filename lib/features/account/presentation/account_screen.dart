import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/mk_colors.dart';
import '../../../core/theme/mk_text.dart';
import '../../../core/widgets/mk_screen_header.dart';
import '../../auth/application/auth_controller.dart';
import '../../rewards/application/rewards_controller.dart';
import '../application/account_extras_controller.dart';

/// Screen 8 of the UX/UI mockup ("Account"). Every quick-link here is
/// backed by something real already built (see each screen's own doc
/// comment for its backend source) — "Security & devices" and "Help &
/// support" from the mockup are left out, since neither is backed by a
/// real endpoint (no device-session list, no support-ticket system).
class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(authControllerProvider);
    final rewardsAsync = ref.watch(rewardsControllerProvider);
    final referralAsync = ref.watch(referralProvider);

    return Scaffold(
      backgroundColor: MkColors.cream,
      body: SafeArea(
        child: Column(
          children: [
            const MkScreenHeader(title: 'Account', showBackButton: false),
            Expanded(
              child: userAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, s) => Center(child: Text('Could not load your account.', style: MkText.body)),
                data: (user) => ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
            if (user != null) ...[
              Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: MkColors.tealTint,
                    child: Text(
                      user.name.isEmpty ? '?' : user.name[0].toUpperCase(),
                      style: MkText.h2.copyWith(color: MkColors.teal700),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(user.name, style: MkText.h2.copyWith(fontSize: 17)),
                        rewardsAsync.when(
                          loading: () => const SizedBox.shrink(),
                          error: (e, s) => const SizedBox.shrink(),
                          data: (rewards) => Text(
                            '${rewards.tier.name} · ${rewards.pointsBalance} pts',
                            style: MkText.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 20),
            Text('Shopping', style: MkText.caption),
            const SizedBox(height: 8),
            _LinkTile(icon: Icons.receipt_long_outlined, label: 'Orders & receipts', onTap: () => context.push(MkRoutes.orders)),
            _LinkTile(icon: Icons.report_gmailerrorred_outlined, label: 'Claims', onTap: () => context.push(MkRoutes.claims)),
            _LinkTile(icon: Icons.forum_outlined, label: 'Community', onTap: () => context.push(MkRoutes.community)),
            _LinkTile(icon: Icons.location_on_outlined, label: 'Delivery addresses', onTap: () => context.push('/account/addresses')),
            _LinkTile(icon: Icons.favorite_border, label: 'Saved products', onTap: () => context.push('/wishlist')),
            _LinkTile(icon: Icons.notifications_none, label: 'Price alerts', onTap: () => context.push('/watches')),
            _LinkTile(icon: Icons.balance_outlined, label: 'Compare', onTap: () => context.push(MkRoutes.compare)),
            const SizedBox(height: 20),
            Text('Your experience', style: MkText.caption),
            const SizedBox(height: 8),
            _LinkTile(icon: Icons.menu_book_outlined, label: 'Cannabis Journal', onTap: () => context.push('/account/journal')),
            referralAsync.when(
              loading: () => const SizedBox.shrink(),
              error: (e, s) => const SizedBox.shrink(),
              data: (referral) => _LinkTile(
                icon: Icons.person_add_alt_outlined,
                label: 'Refer a friend',
                trailing: referral.code,
                onTap: () => context.push('/account/referral'),
              ),
            ),
            const SizedBox(height: 20),
            Text('Settings & legal', style: MkText.caption),
            const SizedBox(height: 8),
            _LinkTile(icon: Icons.badge_outlined, label: 'Profile & preferences', onTap: () => context.push('/account/profile')),
            _LinkTile(icon: Icons.gavel_outlined, label: 'Legal', onTap: () => context.push('/legal')),
            const SizedBox(height: 24),
            OutlinedButton(
              onPressed: () => ref.read(authControllerProvider.notifier).signOut(),
              style: OutlinedButton.styleFrom(foregroundColor: MkColors.red, side: const BorderSide(color: MkColors.red)),
              child: const Text('Sign out'),
            ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LinkTile extends StatelessWidget {
  const _LinkTile({required this.icon, required this.label, required this.onTap, this.trailing});

  final IconData icon;
  final String label;
  final String? trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
        child: Row(
          children: [
            Icon(icon, size: 20, color: MkColors.darkGray),
            const SizedBox(width: 12),
            Expanded(child: Text(label, style: MkText.body.copyWith(fontSize: 13.5))),
            if (trailing != null) Text(trailing!, style: MkText.caption),
            const SizedBox(width: 4),
            Icon(Icons.chevron_right, size: 18, color: MkColors.mutedGray),
          ],
        ),
      ),
    );
  }
}
