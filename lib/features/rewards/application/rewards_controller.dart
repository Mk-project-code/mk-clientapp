import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/providers.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/data/auth_models.dart';
import '../data/rewards_models.dart';
import '../data/rewards_repository.dart';

final rewardsRepositoryProvider = Provider<RewardsRepository>((ref) {
  return RewardsRepository(ref.watch(apiClientProvider));
});

final rewardsControllerProvider = AsyncNotifierProvider<RewardsController, MkRewards>(RewardsController.new);

class RewardsController extends AsyncNotifier<MkRewards> {
  RewardsRepository get _repository => ref.read(rewardsRepositoryProvider);

  @override
  Future<MkRewards> build() => _repository.getRewards();

  Future<void> redeem(String catalogId) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _repository.redeem(catalogId));
  }
}

/// The Rewards screen's in-store QR code — a fresh, short-lived token
/// minted on demand (see AuthRepository.getInstoreToken), not cached
/// across screen visits.
final instoreTokenProvider = FutureProvider.autoDispose<MkInstoreToken>((ref) {
  return ref.watch(authRepositoryProvider).getInstoreToken();
});
