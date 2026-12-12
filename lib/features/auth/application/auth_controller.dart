import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart' show GoogleSignInException, GoogleSignInExceptionCode;

import '../../../core/network/api_exception.dart';
import '../../../core/network/providers.dart';
import '../../../core/storage/token_storage.dart';
import '../../account/data/account_repository.dart';
import 'biometric_lock_controller.dart';
import '../data/auth_models.dart';
import '../data/auth_repository.dart';
import '../data/google_auth_service.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref.watch(apiClientProvider));
});

final accountRepositoryProvider = Provider<AccountRepository>((ref) {
  return AccountRepository(ref.watch(apiClientProvider));
});

/// Customer session state. `null` means signed out; a non-null [MkUser]
/// means the stored token was validated against GET /auth/me.
class AuthController extends AsyncNotifier<MkUser?> {
  AuthRepository get _repository => ref.read(authRepositoryProvider);
  TokenStorage get _tokenStorage => ref.read(tokenStorageProvider);

  @override
  Future<MkUser?> build() async {
    final token = await _tokenStorage.readToken();
    if (token == null) return null;
    // A stored token may have expired (jwt_ttl_minutes) since the last
    // launch — fetchCurrentUser() returns null rather than throwing on
    // 401, which this build() step relies on to fail open into
    // "signed out" instead of surfacing an error on cold start.
    return _repository.fetchCurrentUser();
  }

  Future<void> signIn({required String email, required String password}) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final result = await _repository.signIn(email: email, password: password);
      await _tokenStorage.saveToken(result.accessToken);
      return result.user;
    });
  }

  /// [referralCode] only matters for a brand-new Google account - an
  /// existing email/password account that signs in with Google for the
  /// first time just gets linked (see auth.py's google_signin), referral
  /// code or not.
  Future<void> signInWithGoogle({String? referralCode}) async {
    state = const AsyncLoading();
    try {
      final idToken = await GoogleAuthService.instance.signInAndGetIdToken();
      final result = await _repository.signInWithGoogle(idToken: idToken, referralCode: referralCode);
      await _tokenStorage.saveToken(result.accessToken);
      state = AsyncData(result.user);
    } on GoogleSignInException catch (e) {
      // Tapping the button then backing out of the native account picker
      // isn't an error worth surfacing - just drop back to signed-out
      // quietly, same as if they'd never tapped it.
      state = e.code == GoogleSignInExceptionCode.canceled
          ? const AsyncData(null)
          : AsyncError(ApiException(message: e.description ?? 'Google sign-in failed.'), StackTrace.current);
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }

  Future<void> signUp({
    required String name,
    required String email,
    required String password,
    String? referralCode,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final result = await _repository.signUp(
        name: name,
        email: email,
        password: password,
        referralCode: referralCode,
      );
      await _tokenStorage.saveToken(result.accessToken);
      return result.user;
    });
  }

  /// Clears the local token only. mk-backend's /auth/signout is a no-op
  /// by design (stateless JWT — see app/routers/auth.py's docstring on
  /// that endpoint), so there is nothing server-side to call here; the
  /// token simply stops being sent.
  Future<void> signOut() async {
    await _tokenStorage.clearToken();
    state = const AsyncData(null);
    // Resets to "not unlocked" - without this, signing back in within the
    // same app session would skip the Face ID screen entirely, since that
    // in-memory flag (see biometricUnlockedProvider) would still be true
    // from before this sign-out.
    ref.invalidate(biometricUnlockedProvider);
  }

  Future<void> updateProfile({required String name}) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(accountRepositoryProvider).updateProfile(name: name),
    );
  }

  Future<void> changePassword({required String currentPassword, required String newPassword}) async {
    await ref.read(accountRepositoryProvider).changePassword(
          currentPassword: currentPassword,
          newPassword: newPassword,
        );
  }
}

final authControllerProvider = AsyncNotifierProvider<AuthController, MkUser?>(AuthController.new);

/// Convenience read of the current [ApiException] message, if the last
/// auth action failed — screens use this instead of unpacking AsyncError
/// themselves.
String? authErrorMessage(AsyncValue<MkUser?> state) {
  return state.hasError ? (state.error is ApiException ? (state.error as ApiException).message : 'Something went wrong.') : null;
}
