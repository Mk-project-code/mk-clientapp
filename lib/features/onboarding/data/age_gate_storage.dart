import 'package:shared_preferences/shared_preferences.dart';

/// Persists age-gate confirmation. Plain (non-encrypted) local storage is
/// appropriate here because "this device previously confirmed 19+" is not
/// a credential — unlike the bearer token, which uses TokenStorage's
/// encrypted backing (see core/storage/token_storage.dart).
class AgeGateStorage {
  static const _verifiedKey = 'mk_age_verified';

  Future<bool> readVerified() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_verifiedKey) ?? false;
  }

  Future<void> rememberVerified() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_verifiedKey, true);
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_verifiedKey);
  }
}
