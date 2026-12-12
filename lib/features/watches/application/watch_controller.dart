import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/providers.dart';
import '../data/watch_repository.dart';

final watchRepositoryProvider = Provider<WatchRepository>((ref) {
  return WatchRepository(ref.watch(apiClientProvider));
});

final watchControllerProvider = AsyncNotifierProvider<WatchController, List<MkWatch>>(WatchController.new);

class WatchController extends AsyncNotifier<List<MkWatch>> {
  WatchRepository get _repository => ref.read(watchRepositoryProvider);

  @override
  Future<List<MkWatch>> build() => _repository.list();

  Future<void> addWatch(int productId, {double? threshold}) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _repository.add(productId, threshold: threshold));
  }

  Future<void> removeWatch(int watchId) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _repository.remove(watchId));
  }
}

bool isWatched(AsyncValue<List<MkWatch>> state, int productId) {
  return state.value?.any((w) => w.product.id == productId) ?? false;
}
