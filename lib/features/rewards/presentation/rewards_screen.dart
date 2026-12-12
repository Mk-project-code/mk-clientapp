import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/theme/mk_colors.dart';
import '../../../core/theme/mk_text.dart';
import '../../../core/widgets/mk_screen_header.dart';
import '../application/rewards_controller.dart';
import '../data/rewards_models.dart';

/// Screen 7 of the UX/UI mockup ("Rewards & points"). TIERS/
/// TIER_BENEFITS/REDEMPTION_CATALOG are real backend reference data
/// (see rewards_models.dart's doc comment) — nothing here is hardcoded.
class RewardsScreen extends ConsumerWidget {
  const RewardsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rewardsAsync = ref.watch(rewardsControllerProvider);

    return Scaffold(
      backgroundColor: MkColors.cream,
      body: SafeArea(
        child: Column(
          children: [
            const MkScreenHeader(title: 'Rewards', showBackButton: false),
            Expanded(
              child: rewardsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, stackTrace) => Center(child: Text('Could not load rewards.', style: MkText.body)),
                data: (rewards) => _RewardsBody(rewards: rewards),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RewardsBody extends ConsumerWidget {
  const _RewardsBody({required this.rewards});
  final MkRewards rewards;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tier = rewards.tier;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        // Matches pages/account/rewards.js's .surface-navy banner exactly:
        // tier/progress copy on navy, with a separate white "points" card
        // nested inside it — not everything rendered white-on-navy the
        // way an earlier version of this screen did.
        // Same compact row layout as Home's _MembershipBanner (tier/
        // progress left, points card right) — kept in sync rather than
        // left on the older full-height stacked version.
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: MkColors.deepNavy,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: MkColors.deepNavy.withValues(alpha: 0.1), blurRadius: 24, offset: const Offset(0, 10))],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('YOUR MEMBERSHIP', style: MkText.eyebrow.copyWith(fontSize: 10.5, color: const Color(0xFF9FE0D8))),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(tierIcon(tier.name).$1, size: 18, color: tierIcon(tier.name).$2),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            '${tier.name} Member',
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.white),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    if (!tier.isMaxTier) ...[
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: SizedBox(
                          height: 8,
                          child: LinearProgressIndicator(
                            value: tier.pct / 100,
                            backgroundColor: Colors.white.withValues(alpha: 0.25),
                            valueColor: const AlwaysStoppedAnimation(Colors.white),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${tier.toNext} more points to ${tier.nextName}',
                        style: MkText.caption.copyWith(fontSize: 10.5, fontWeight: FontWeight.w400, color: const Color(0xFFB8E6E0)),
                      ),
                    ] else ...[
                      const SizedBox(height: 10),
                      Text(
                        "You've reached the top tier",
                        style: MkText.caption.copyWith(fontSize: 10.5, fontWeight: FontWeight.w400, color: const Color(0xFFB8E6E0)),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                width: 108,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [BoxShadow(color: MkColors.deepNavy.withValues(alpha: 0.07), blurRadius: 8, offset: const Offset(0, 2))],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('YOUR POINTS', style: MkText.caption.copyWith(fontSize: 10.5, fontWeight: FontWeight.w700, letterSpacing: 0.4, color: MkColors.darkGray)),
                    const SizedBox(height: 3),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text('${rewards.pointsBalance}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: MkColors.deepNavy)),
                        const SizedBox(width: 3),
                        Text('pts', style: MkText.caption.copyWith(fontSize: 10.5, fontWeight: FontWeight.w600, color: MkColors.darkGray)),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text('\$${rewards.pointsValue.toStringAsFixed(2)} value', style: MkText.caption.copyWith(fontSize: 10.5, fontWeight: FontWeight.w400, color: MkColors.darkGray)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text('In-store code', style: MkText.h3),
        const SizedBox(height: 8),
        Consumer(
          builder: (context, ref, _) {
            final tokenAsync = ref.watch(instoreTokenProvider);
            return Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
              child: Center(
                child: tokenAsync.when(
                  loading: () => const SizedBox(height: 160, child: Center(child: CircularProgressIndicator())),
                  error: (e, s) => Text('Could not load your code.', style: MkText.bodySmall),
                  data: (token) => QrImageView(data: token.token, size: 160),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 20),
        Text('Redeem points', style: MkText.h3),
        const SizedBox(height: 8),
        for (final option in rewards.catalog) _RedemptionRow(option: option),
        if (rewards.benefits.isNotEmpty) ...[
          const SizedBox(height: 20),
          Text('${tier.name} benefits', style: MkText.h3),
          const SizedBox(height: 8),
          for (final benefit in rewards.benefits)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  const Icon(Icons.check_circle, size: 14, color: MkColors.teal),
                  const SizedBox(width: 8),
                  Expanded(child: Text(benefit, style: MkText.bodySmall)),
                ],
              ),
            ),
        ],
        if (rewards.history.isNotEmpty) ...[
          const SizedBox(height: 20),
          Text('History', style: MkText.h3),
          const SizedBox(height: 8),
          for (final entry in rewards.history)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Expanded(child: Text(entry.reason, style: MkText.bodySmall)),
                  Text(
                    '${entry.points > 0 ? '+' : ''}${entry.points}',
                    style: MkText.price(fontSize: 13).copyWith(
                      color: entry.points >= 0 ? MkColors.teal : MkColors.red,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ],
    );
  }
}

class _RedemptionRow extends ConsumerWidget {
  const _RedemptionRow({required this.option});
  final MkRedemptionOption option;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(option.label, style: MkText.body.copyWith(fontWeight: FontWeight.w700, fontSize: 13)),
                Text('${option.cost} pts', style: MkText.caption),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: option.affordable
                ? () async {
                    await ref.read(rewardsControllerProvider.notifier).redeem(option.id);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Redeemed: ${option.label}')),
                      );
                    }
                  }
                : null,
            style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8)),
            child: Text(option.affordable ? 'Redeem' : 'Locked', style: const TextStyle(fontSize: 12)),
          ),
        ],
      ),
    );
  }
}
