import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/mk_colors.dart';
import '../../../core/theme/mk_text.dart';
import '../../../core/widgets/mk_screen_header.dart';
import '../application/community_providers.dart';
import '../data/community_models.dart';
import 'post_header.dart';
import 'post_images.dart';

/// Matches mk-frontend's pages/community/[id].js: full post + comment
/// thread + composer. A submitted comment renders immediately with no
/// visible "pending" state - same "feels instant" rule as reviews (see
/// mk-backend's CommunityPostComment docstring).
class CommunityPostDetailScreen extends ConsumerStatefulWidget {
  const CommunityPostDetailScreen({super.key, required this.postId});
  final int postId;

  @override
  ConsumerState<CommunityPostDetailScreen> createState() => _CommunityPostDetailScreenState();
}

class _CommunityPostDetailScreenState extends ConsumerState<CommunityPostDetailScreen> {
  final _commentController = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _toggleLike(MkCommunityPost post) async {
    final repository = ref.read(communityRepositoryProvider);
    try {
      post.likedByMe ? await repository.unlike(post.id) : await repository.like(post.id);
      ref.invalidate(communityPostDetailProvider(widget.postId));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Couldn't update that.")));
      }
    }
  }

  Future<void> _submitComment() async {
    final body = _commentController.text.trim();
    if (body.isEmpty) return;
    setState(() => _submitting = true);
    try {
      await ref.read(communityRepositoryProvider).createComment(widget.postId, body);
      _commentController.clear();
      ref.invalidate(communityPostCommentsProvider(widget.postId));
      ref.invalidate(communityPostDetailProvider(widget.postId));
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final postAsync = ref.watch(communityPostDetailProvider(widget.postId));
    final commentsAsync = ref.watch(communityPostCommentsProvider(widget.postId));

    return Scaffold(
      backgroundColor: MkColors.cream,
      body: SafeArea(
        child: Column(
          children: [
            const MkScreenHeader(title: 'Community'),
            Expanded(
              child: postAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, s) => Center(child: Text('Post not found.', style: MkText.body)),
                data: (post) => ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          PostHeader(createdAt: post.createdAt),
                          const SizedBox(height: 10),
                          Text(post.body, style: MkText.bodySmall.copyWith(fontSize: 13.5)),
                          const SizedBox(height: 10),
                          PostImages(urls: post.imageUrls, maxHeight: 420),
                          const SizedBox(height: 10),
                          InkWell(
                            onTap: () => _toggleLike(post),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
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
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text('Comments', style: MkText.h3),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _commentController,
                      decoration: const InputDecoration(hintText: 'Add a comment…'),
                      minLines: 1,
                      maxLines: 3,
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: ElevatedButton(
                        onPressed: _submitting ? null : _submitComment,
                        child: Text(_submitting ? 'Posting…' : 'Post comment'),
                      ),
                    ),
                    const SizedBox(height: 16),
                    commentsAsync.when(
                      loading: () => const Center(child: Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator())),
                      error: (e, s) => const SizedBox.shrink(),
                      data: (comments) {
                        if (comments.isEmpty) {
                          return Text('No comments yet.', style: MkText.bodySmall.copyWith(color: MkColors.darkGray));
                        }
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (final c in comments)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(c.commenterName, style: MkText.caption.copyWith(fontWeight: FontWeight.w700)),
                                        const SizedBox(width: 6),
                                        Text(formatPostDate(c.createdAt), style: MkText.caption.copyWith(color: MkColors.mutedGray)),
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(c.body, style: MkText.bodySmall.copyWith(color: MkColors.darkGray)),
                                  ],
                                ),
                              ),
                          ],
                        );
                      },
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
