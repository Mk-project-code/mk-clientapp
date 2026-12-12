import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

/// Facebook-style post photo layout, matching mk-frontend's
/// components/community/PostImages.js: a single image shows at its own
/// natural aspect ratio (width fills the card, height follows from
/// that - only clamped by [maxHeight], never force-cropped into an
/// unrelated fixed box like the old AspectRatio(16/10) here used to).
/// Two or more photos tile into an even 2-column grid instead, each
/// cell square so mixed portrait/landscape photos sit consistently.
class PostImages extends StatelessWidget {
  const PostImages({super.key, required this.urls, this.maxHeight = 360});
  final List<String> urls;
  final double maxHeight;

  @override
  Widget build(BuildContext context) {
    if (urls.isEmpty) return const SizedBox.shrink();

    if (urls.length == 1) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxHeight),
            child: CachedNetworkImage(imageUrl: urls[0], fit: BoxFit.cover, width: double.infinity),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: GridView.count(
          crossAxisCount: 2,
          mainAxisSpacing: 4,
          crossAxisSpacing: 4,
          childAspectRatio: 1,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [for (final url in urls) CachedNetworkImage(imageUrl: url, fit: BoxFit.cover)],
        ),
      ),
    );
  }
}
