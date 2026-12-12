import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/providers.dart';
import '../data/claim_models.dart';
import '../data/claims_repository.dart';

final claimsRepositoryProvider = Provider<ClaimsRepository>((ref) {
  return ClaimsRepository(ref.watch(apiClientProvider));
});

final claimReasonCodesProvider = FutureProvider.autoDispose<List<String>>((ref) {
  return ref.watch(claimsRepositoryProvider).reasonCodes();
});

final claimEligibleItemsProvider = FutureProvider.autoDispose<List<MkClaimEligibleItem>>((ref) {
  return ref.watch(claimsRepositoryProvider).eligibleItems();
});

final myClaimsProvider = FutureProvider.autoDispose<List<MkClaimListItem>>((ref) {
  return ref.watch(claimsRepositoryProvider).listClaims();
});

final claimDetailProvider = FutureProvider.autoDispose.family<MkClaim, int>((ref, id) {
  return ref.watch(claimsRepositoryProvider).getClaim(id);
});

/// Submission state for the "Start a claim" form - separate from the list
/// providers above since a successful submit produces a single new
/// [MkClaim], not a list. Photo upload itself is called directly against
/// [claimsRepositoryProvider] from the form (its own local
/// uploading/url state, same shape as mk-frontend's ClaimForm component),
/// not through this controller - only the final create is a state
/// transition worth tracking here.
class SubmitClaimController extends AsyncNotifier<MkClaim?> {
  @override
  Future<MkClaim?> build() async => null;

  Future<void> submit({
    required int orderItemId,
    required String reasonCode,
    required int units,
    required String lotNumber,
    String? additionalComments,
    required String productPhotoUrl,
    required String packagingPhotoUrl,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(claimsRepositoryProvider).createClaim(
            orderItemId: orderItemId,
            reasonCode: reasonCode,
            units: units,
            lotNumber: lotNumber,
            additionalComments: additionalComments,
            productPhotoUrl: productPhotoUrl,
            packagingPhotoUrl: packagingPhotoUrl,
          ),
    );
    if (state.hasValue && state.value != null) {
      ref.invalidate(claimEligibleItemsProvider);
      ref.invalidate(myClaimsProvider);
    }
  }
}

final submitClaimControllerProvider = AsyncNotifierProvider<SubmitClaimController, MkClaim?>(SubmitClaimController.new);
