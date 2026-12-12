import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/mk_colors.dart';
import '../../../core/theme/mk_text.dart';
import '../../../core/widgets/mk_screen_header.dart';
import '../application/watch_controller.dart';
import '../data/watch_repository.dart';

/// Price alerts — mirrors mk-frontend's pages/account/watches.js
/// (app/routers/watches.py). A null threshold means "notify on any
/// restock" rather than a specific price target, matching the backend's
/// own NewWatch-dialog semantics.
class WatchesScreen extends ConsumerWidget {
  const WatchesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final watchesAsync = ref.watch(watchControllerProvider);

    return Scaffold(
      backgroundColor: MkColors.cream,
      body: SafeArea(
        child: Column(
          children: [
            const MkScreenHeader(title: 'Price alerts'),
            Expanded(
              child: watchesAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, s) => Center(child: Text('Could not load your price alerts.', style: MkText.body)),
                data: (watches) {
                  if (watches.isEmpty) {
                    return Center(child: Text('No price alerts set.', style: MkText.body));
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: watches.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 10),
                    itemBuilder: (context, index) => _WatchRow(watch: watches[index]),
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

class _WatchRow extends ConsumerWidget {
  const _WatchRow({required this.watch});
  final MkWatch watch;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final product = watch.product;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => context.push('/products/${product.id}'),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                width: 52,
                height: 52,
                child: product.imageUrl == null
                    ? Container(color: MkColors.cream)
                    : CachedNetworkImage(imageUrl: product.imageUrl!, fit: BoxFit.contain),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(product.productName, style: MkText.h3.copyWith(fontSize: 13), maxLines: 2, overflow: TextOverflow.ellipsis),
                  Text(
                    watch.threshold == null
                        ? 'Notify on any restock'
                        : 'Notify below \$${watch.threshold!.toStringAsFixed(2)}',
                    style: MkText.caption,
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: () => ref.read(watchControllerProvider.notifier).removeWatch(watch.id),
              icon: const Icon(Icons.delete_outline, size: 20, color: MkColors.mutedGray),
            ),
          ],
        ),
      ),
    );
  }
}
