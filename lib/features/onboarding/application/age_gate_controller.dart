import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/age_gate_storage.dart';

class AgeGateState {
  const AgeGateState({required this.verified});

  final bool verified;

  AgeGateState copyWith({bool? verified}) {
    return AgeGateState(verified: verified ?? this.verified);
  }
}

/// Drives the age-gate screen. Matches components/AgeGate.js's behavior
/// exactly: confirming always persists (no opt-in "remember me" toggle —
/// web's continueToSite() writes localStorage unconditionally). Declining
/// ("Exit") is handled as plain navigation in the screen itself, not as
/// state here — a decline is never persisted, so a misclick doesn't
/// permanently lock out a legitimate adult; the gate simply asks again
/// next launch.
class AgeGateController extends AsyncNotifier<AgeGateState> {
  final _storage = AgeGateStorage();

  @override
  Future<AgeGateState> build() async {
    final verified = await _storage.readVerified();
    return AgeGateState(verified: verified);
  }

  Future<void> confirm() async {
    final current = state.value;
    if (current == null) return;
    await _storage.rememberVerified();
    state = AsyncData(current.copyWith(verified: true));
  }
}

final ageGateControllerProvider = AsyncNotifierProvider<AgeGateController, AgeGateState>(
  AgeGateController.new,
);
