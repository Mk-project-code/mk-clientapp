import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/mk_colors.dart';
import '../theme/mk_text.dart';

/// The large-title, no-AppBar header pattern already used on the Shop
/// tab: a big bold title left-aligned with optional trailing action
/// icons, directly in the scrollable body rather than a boxy Material
/// AppBar — applied consistently across every screen except Home (which
/// has its own distinct greeting-based header).
///
/// Pass [showBackButton] (or leave it at its default of "true unless
/// this screen sits in the bottom tab bar") to prepend a back arrow for
/// pushed routes that aren't reachable via the tab bar.
class MkScreenHeader extends StatelessWidget {
  const MkScreenHeader({
    this.title,
    this.actions = const [],
    this.showBackButton = true,
    super.key,
  });

  /// Null on screens whose body already shows its own prominent title
  /// (e.g. the product detail screen's product name) — avoids showing
  /// the same heading twice. Just the back button renders in that case.
  final String? title;
  final List<Widget> actions;
  final bool showBackButton;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Row(
        children: [
          if (showBackButton) ...[
            InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => context.pop(),
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(Icons.arrow_back, color: MkColors.charcoal),
              ),
            ),
            const SizedBox(width: 10),
          ],
          if (title != null)
            Expanded(
              child: Text(title!, style: MkText.h1.copyWith(fontSize: 26), maxLines: 1, overflow: TextOverflow.ellipsis),
            )
          else
            const Spacer(),
          ...actions,
        ],
      ),
    );
  }
}
