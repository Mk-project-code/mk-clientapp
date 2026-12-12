import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/providers.dart';
import '../data/address_models.dart';
import '../data/address_repository.dart';
import '../data/journal_models.dart';
import '../data/journal_repository.dart';
import '../data/referral_repository.dart';

final addressRepositoryProvider = Provider<AddressRepository>((ref) {
  return AddressRepository(ref.watch(apiClientProvider));
});

final addressesControllerProvider = AsyncNotifierProvider<AddressesController, List<MkAddress>>(
  AddressesController.new,
);

class AddressesController extends AsyncNotifier<List<MkAddress>> {
  AddressRepository get _repository => ref.read(addressRepositoryProvider);

  @override
  Future<List<MkAddress>> build() => _repository.list();

  // Not AsyncValue.guard - a rejected save (e.g. outside the 30km delivery
  // radius) needs to reach the caller as a catchable error so the add
  // sheet can show it inline and stay open, not silently swallow it into
  // state and close as if it had worked.
  Future<void> add({
    required String label,
    required String address,
    required String postalCode,
    String? unitNumber,
    String? buzzerCode,
    bool isDefault = false,
  }) async {
    final updated = await _repository.add(
      label: label,
      address: address,
      postalCode: postalCode,
      unitNumber: unitNumber,
      buzzerCode: buzzerCode,
      isDefault: isDefault,
    );
    state = AsyncData(updated);
  }

  Future<void> remove(int id) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _repository.remove(id));
  }

  Future<void> setDefault(int id) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _repository.update(id, isDefault: true));
  }
}

final journalRepositoryProvider = Provider<JournalRepository>((ref) {
  return JournalRepository(ref.watch(apiClientProvider));
});

final journalControllerProvider = AsyncNotifierProvider<JournalController, List<MkJournalEntry>>(
  JournalController.new,
);

class JournalController extends AsyncNotifier<List<MkJournalEntry>> {
  JournalRepository get _repository => ref.read(journalRepositoryProvider);

  @override
  Future<List<MkJournalEntry>> build() => _repository.list();

  Future<void> add({String? strainName, String? effects, int? rating, String? notes}) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _repository.add(strainName: strainName, effects: effects, rating: rating, notes: notes),
    );
  }

  Future<void> remove(int id) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _repository.remove(id));
  }
}

final referralRepositoryProvider = Provider<ReferralRepository>((ref) {
  return ReferralRepository(ref.watch(apiClientProvider));
});

final referralProvider = FutureProvider.autoDispose((ref) {
  return ref.watch(referralRepositoryProvider).getMyReferral();
});
