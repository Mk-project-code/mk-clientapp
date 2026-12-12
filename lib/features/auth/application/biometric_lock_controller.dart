import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';

import '../data/biometric_lock_storage.dart';

final _localAuthProvider = Provider<LocalAuthentication>((ref) => LocalAuthentication());

/// What to actually call this in the UI - local_auth works with whatever
/// biometric the device has (Face ID, Touch ID, or Android equivalents),
/// not just Face ID, so hardcoding "Face ID" in copy/icons would be wrong
/// on a Touch ID device. Falls back to a generic label when the specific
/// type can't be determined (e.g. only a device passcode is available).
final biometricLabelProvider = FutureProvider<String>((ref) async {
  final auth = ref.watch(_localAuthProvider);
  final types = await auth.getAvailableBiometrics();
  if (types.contains(BiometricType.face)) return 'Face ID';
  if (types.contains(BiometricType.fingerprint) || types.contains(BiometricType.strong) || types.contains(BiometricType.weak)) {
    return 'Touch ID';
  }
  return 'device unlock';
});

/// Whether the user has opted into Face ID/Touch ID app-lock - persisted,
/// survives restarts. Separate from [biometricUnlockedProvider] (this
/// session's unlock state), same split as AgeGateController's persisted
/// `verified` vs. this app's per-launch auth state.
class BiometricLockController extends AsyncNotifier<bool> {
  final _storage = BiometricLockStorage();

  LocalAuthentication get _auth => ref.read(_localAuthProvider);

  @override
  Future<bool> build() => _storage.readEnabled();

  /// Confirms the device can actually do biometric auth - and that the
  /// user really owns it, via one real prompt - before persisting the
  /// toggle on. Turning the setting on without ever having proven it
  /// works would risk locking a user out of their own app on next launch.
  Future<bool> enable() async {
    final supported = await _auth.isDeviceSupported();
    final canCheck = await _auth.canCheckBiometrics;
    if (!supported || !canCheck) return false;

    final label = await ref.read(biometricLabelProvider.future);
    final confirmed = await _auth.authenticate(
      localizedReason: 'Confirm $label to protect your MontKailash account',
      options: const AuthenticationOptions(stickyAuth: true),
    );
    if (!confirmed) return false;

    await _storage.setEnabled(true);
    state = const AsyncData(true);
    return true;
  }

  Future<void> disable() async {
    await _storage.setEnabled(false);
    state = const AsyncData(false);
  }
}

final biometricLockControllerProvider = AsyncNotifierProvider<BiometricLockController, bool>(
  BiometricLockController.new,
);

/// This session's unlock state - starts false every cold launch (in-memory
/// only, not persisted) and flips true once the app-lock screen's Face ID
/// prompt succeeds. Deliberately per-launch, not per-navigation:
/// backgrounding and foregrounding the app without it being fully killed
/// doesn't re-lock it - same "unlock once per session" behavior most
/// banking/wallet apps use, simpler than tracking lifecycle resume timing
/// for a first version of this feature.
class BiometricUnlockedController extends Notifier<bool> {
  @override
  bool build() => false;

  void markUnlocked() => state = true;
}

final biometricUnlockedProvider = NotifierProvider<BiometricUnlockedController, bool>(
  BiometricUnlockedController.new,
);

/// Runs the actual Face ID/Touch ID prompt for the app-lock screen -
/// separate from [BiometricLockController.enable] (which is a one-time
/// "turn the setting on" confirmation) since this is "unlock this app
/// launch," called every time the lock screen is shown.
Future<bool> runBiometricUnlock(WidgetRef ref) async {
  final auth = ref.read(_localAuthProvider);
  final confirmed = await auth.authenticate(
    localizedReason: 'Unlock MontKailash',
    options: const AuthenticationOptions(stickyAuth: true),
  );
  if (confirmed) ref.read(biometricUnlockedProvider.notifier).markUnlocked();
  return confirmed;
}
