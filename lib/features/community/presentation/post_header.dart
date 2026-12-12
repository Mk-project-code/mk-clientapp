import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/theme/mk_colors.dart';
import '../../../core/theme/mk_text.dart';

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

String formatPostDate(DateTime d) => '${_months[d.month - 1]} ${d.day}, ${d.year}';

/// Every Community post displays as the brand, never the individual
/// staff member who wrote it (mk-backend's community.py hardcodes
/// author_name to "MontKailash" for the same reason) - a Facebook Page
/// post header, not a personal account's. Shared between
/// community_feed_screen.dart and community_post_detail_screen.dart so
/// the two never drift.
class PostHeader extends StatelessWidget {
  const PostHeader({super.key, required this.createdAt});
  final DateTime createdAt;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: MkColors.lightGray)),
          child: SvgPicture.asset('assets/images/mk_logo.svg'),
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('MontKailash', style: MkText.bodySmall.copyWith(fontWeight: FontWeight.w800)),
            Text(formatPostDate(createdAt), style: MkText.caption.copyWith(color: MkColors.mutedGray)),
          ],
        ),
      ],
    );
  }
}
