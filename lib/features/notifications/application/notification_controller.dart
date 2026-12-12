import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/providers.dart';
import '../data/notification_repository.dart';

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  return NotificationRepository(ref.watch(apiClientProvider));
});

final notificationControllerProvider =
    AsyncNotifierProvider<NotificationController, MkNotificationList>(NotificationController.new);

class NotificationController extends AsyncNotifier<MkNotificationList> {
  NotificationRepository get _repository => ref.read(notificationRepositoryProvider);

  @override
  Future<MkNotificationList> build() => _repository.list();

  Future<void> markRead(int id) async {
    state = await AsyncValue.guard(() => _repository.markRead(id));
  }

  Future<void> markAllRead() async {
    state = await AsyncValue.guard(() => _repository.markAllRead());
  }
}
