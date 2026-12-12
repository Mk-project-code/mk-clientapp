import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/mk_colors.dart';
import '../../../core/theme/mk_text.dart';
import '../../../core/widgets/mk_screen_header.dart';
import '../application/notification_controller.dart';
import '../data/notification_repository.dart';

/// Notification center — mirrors mk-frontend's pages/account/notifications.js
/// (app/routers/notifications.py). Every entry is a real, already-triggered
/// event (see NotificationPublic's docstring in schemas.py) — never
/// synthesized client-side.
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notificationsAsync = ref.watch(notificationControllerProvider);

    return Scaffold(
      backgroundColor: MkColors.cream,
      body: SafeArea(
        child: Column(
          children: [
            MkScreenHeader(
              title: 'Notifications',
              actions: [
                TextButton(
                  onPressed: () => ref.read(notificationControllerProvider.notifier).markAllRead(),
                  child: const Text('Mark all read'),
                ),
              ],
            ),
            Expanded(
              child: notificationsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, s) => Center(child: Text('Could not load notifications.', style: MkText.body)),
                data: (list) {
                  if (list.items.isEmpty) {
                    return Center(child: Text('No notifications yet.', style: MkText.body));
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: list.items.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 8),
                    itemBuilder: (context, index) => _NotificationRow(notification: list.items[index]),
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

class _NotificationRow extends ConsumerWidget {
  const _NotificationRow({required this.notification});
  final MkNotification notification;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: notification.isUnread
          ? () => ref.read(notificationControllerProvider.notifier).markRead(notification.id)
          : null,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: notification.isUnread ? MkColors.tealTint : Colors.white,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (notification.isUnread)
              Container(
                margin: const EdgeInsets.only(top: 5, right: 10),
                width: 8,
                height: 8,
                decoration: const BoxDecoration(color: MkColors.teal, shape: BoxShape.circle),
              ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(notification.title, style: MkText.h3.copyWith(fontSize: 13)),
                  const SizedBox(height: 2),
                  Text(notification.body, style: MkText.bodySmall),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
