import 'package:flutter/material.dart';

import '../../../core/network/json_utils.dart';

/// Maps a reward tier name to a real vector icon + tint, standing in for
/// mk-backend's 🥉/🥈/🥇/💎 emoji — those render as tofu boxes on iOS
/// (Flutter/Impeller doesn't reliably rasterize Apple's "sbix" color-emoji
/// glyph format no matter what fontFamilyFallback says), so this reaches
/// for the tier *name* instead of trusting the backend's emoji character.
/// Shared by Home's membership banner and the Rewards screen's banner —
/// both show the same tier, so they share the same mapping.
(IconData icon, Color color) tierIcon(String tierName) {
  switch (tierName) {
    case 'Silver':
      return (Icons.military_tech, const Color(0xFFA7A7AD));
    case 'Gold':
      return (Icons.military_tech, const Color(0xFFD4AF37));
    case 'Diamond':
      return (Icons.diamond, const Color(0xFF8ED1E8));
    case 'Bronze':
    default:
      return (Icons.military_tech, const Color(0xFFCD7F32));
  }
}

/// Mirrors mk-backend's TierPublic/RedemptionOptionPublic/
/// RewardsHistoryEntryPublic/RewardsPublic (app/schemas.py). TIERS,
/// TIER_BENEFITS, and REDEMPTION_CATALOG are fixed reference data on the
/// backend (app/routers/rewards.py), not database rows — this app never
/// hardcodes tier names/costs itself, it always reflects what the
/// backend returns.
class MkTier {
  const MkTier({
    required this.name,
    required this.icon,
    required this.pct,
    required this.toNext,
    required this.nextName,
    required this.isMaxTier,
  });

  final String name;
  final String icon;
  final int pct;
  final int toNext;
  final String nextName;
  final bool isMaxTier;

  factory MkTier.fromJson(Map<String, dynamic> json) => MkTier(
        name: json['name'] as String,
        icon: json['icon'] as String,
        pct: json['pct'] as int,
        toNext: json['to_next'] as int,
        nextName: json['next_name'] as String,
        isMaxTier: json['is_max_tier'] as bool,
      );
}

class MkRedemptionOption {
  const MkRedemptionOption({required this.id, required this.label, required this.cost, required this.affordable});

  final String id;
  final String label;
  final int cost;
  final bool affordable;

  factory MkRedemptionOption.fromJson(Map<String, dynamic> json) => MkRedemptionOption(
        id: json['id'] as String,
        label: json['label'] as String,
        cost: json['cost'] as int,
        affordable: json['affordable'] as bool,
      );
}

class MkRewardsHistoryEntry {
  const MkRewardsHistoryEntry({required this.points, required this.reason, required this.createdAt});

  final int points;
  final String reason;
  final DateTime createdAt;

  factory MkRewardsHistoryEntry.fromJson(Map<String, dynamic> json) => MkRewardsHistoryEntry(
        points: json['points'] as int,
        reason: json['reason'] as String,
        createdAt: DateTime.parse(json['created_at'] as String),
      );
}

class MkRewards {
  const MkRewards({
    required this.pointsBalance,
    required this.pointsValue,
    required this.tier,
    required this.benefits,
    required this.catalog,
    required this.history,
  });

  final int pointsBalance;
  final double pointsValue;
  final MkTier tier;
  final List<String> benefits;
  final List<MkRedemptionOption> catalog;
  final List<MkRewardsHistoryEntry> history;

  factory MkRewards.fromJson(Map<String, dynamic> json) => MkRewards(
        pointsBalance: json['points_balance'] as int,
        pointsValue: parseDecimalRequired(json['points_value']),
        tier: MkTier.fromJson(json['tier'] as Map<String, dynamic>),
        benefits: (json['benefits'] as List<dynamic>).cast<String>(),
        catalog: (json['catalog'] as List<dynamic>)
            .map((c) => MkRedemptionOption.fromJson(c as Map<String, dynamic>))
            .toList(),
        history: (json['history'] as List<dynamic>)
            .map((h) => MkRewardsHistoryEntry.fromJson(h as Map<String, dynamic>))
            .toList(),
      );
}
