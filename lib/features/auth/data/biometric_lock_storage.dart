import 'package:shared_preferences/shared_preferences.dart';

/// Persists whether the user opted into Face ID/Touch ID app-lock. Plain
/// (non-encrypted) local storage, same reasoning as AgeGateStorage - this
/// is a preference, not a credential (the actual session token stays in
/// TokenStorage's encrypted backing regardless of this setting).
class BiometricLockStorage {
  static const _enabledKey = 'mk_biometric_lock_enabled';

  Future<bool> readEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_enabledKey) ?? false;
  }

  Future<void> setEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_enabledKey, enabled);
  }
}
