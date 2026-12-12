import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/mk_colors.dart';
import '../../../core/theme/mk_text.dart';
import '../../../core/widgets/mk_screen_header.dart';
import '../application/community_providers.dart';
import '../data/community_models.dart';
import 'post_header.dart';
import 'post_images.dart';

/// Matches mk-frontend's pages/community/index.js: a staff-authored feed
/// (YouTube Community tab style) - customers can only like/comment, no
/// "new post" entry point anywhere on this screen.
class CommunityFeedScreen extends ConsumerStatefulWidget {
  const CommunityFeedScreen({super.key});

  @override
  ConsumerState<CommunityFeedScreen> createState() => _CommunityFeedScreenState();
}

class _CommunityFeedScreenState extends ConsumerState<CommunityFeedScreen> {
  @override
  void initState() {
    super.initState();
    // Not autoDispose (see CommunityFeedController's doc comment) - this
    // is what actually picks up posts staff added on the web admin
    // dashboard since this screen was last open, instead of showing
    // whatever was cached from the first visit.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(communityFeedControllerProvider.notifier).refresh();
    });
  }

  @override
  Widget build(BuildContext context) {
    final feedAsync = ref.watch(communityFeedControllerProvider);

    return Scaffold(
      backgroundColor: MkColors.cream,
      body: SafeArea(
        child: Column(
          children: [
            const MkScreenHeader(title: 'Community'),
            Expanded(
              child: feedAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, s) => Center(child: Text('Could not load the Community feed.', style: MkText.body)),
                data: (feedState) {
                  if (feedState.items.isEmpty) {
                    return Center(
                      child: Text('Nothing posted yet. Check back soon.', style: MkText.bodySmall.copyWith(color: MkColors.darkGray)),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: feedState.items.length + (feedState.hasMore ? 1 : 0),
                    separatorBuilder: (context, index) => const SizedBox(height: 14),
                    itemBuilder: (context, index) {
                      if (index >= feedState.items.length) {
                        return Center(
                          child: TextButton(
                            onPressed: () => ref.read(communityFeedControllerProvider.notifier).loadMore(),
                            child: const Text('Load more'),
                          ),
                        );
                      }
                      final post = feedState.items[index];
                      return _PostCard(
                        post: post,
                        onLikeToggle: () => ref.read(communityFeedControllerProvider.notifier).toggleLike(post.id),
                        onTap: () => context.push(MkRoutes.communityPost(post.id)),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PostCard extends StatelessWidget {
  const _PostCard({required this.post, required this.onLikeToggle, required this.onTap});
  final MkCommunityPost post;
  final VoidCallback onLikeToggle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PostHeader(createdAt: post.createdAt),
            const SizedBox(height: 10),
            Text(post.body, style: MkText.bodySmall.copyWith(fontSize: 13.5)),
            const SizedBox(height: 10),
            PostImages(urls: post.imageUrls, maxHeight: 320),
            const SizedBox(height: 10),
            Row(
              children: [
                InkWell(
                  onTap: onLikeToggle,
                  child: Row(
                    children: [
                      Icon(
                        post.likedByMe ? Icons.favorite : Icons.favorite_border,
                        size: 16,
                        color: post.likedByMe ? MkColors.red : MkColors.darkGray,
                      ),
                      const SizedBox(width: 5),
                      Text('${post.likeCount}', style: MkText.caption.copyWith(fontWeight: FontWeight.w600, color: MkColors.darkGray)),
                    ],
                  ),
                ),
                const SizedBox(width: 18),
                Icon(Icons.mode_comment_outlined, size: 16, color: MkColors.darkGray),
                const SizedBox(width: 5),
                Text('${post.commentCount}', style: MkText.caption.copyWith(fontWeight: FontWeight.w600, color: MkColors.darkGray)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
