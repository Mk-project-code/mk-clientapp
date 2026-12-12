import 'package:google_sign_in/google_sign_in.dart';

import '../../../core/config/google_sign_in_config.dart';

/// Thin wrapper around the google_sign_in package - lazily initializes
/// GoogleSignIn.instance (must happen exactly once before any other call,
/// per the package's own contract) and converts its result down to just
/// the ID token, which is all mk-backend's POST /auth/google needs (same
/// token this app's sign-in buttons mirror from mk-frontend's GIS-based
/// flow - see components/GoogleGIcon.jsx's sibling button).
class GoogleAuthService {
  GoogleAuthService._();
  static final GoogleAuthService instance = GoogleAuthService._();

  bool _initialized = false;

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    await GoogleSignIn.instance.initialize(
      serverClientId: googleWebClientId,
      clientId: googleIosClientId.isEmpty ? null : googleIosClientId,
    );
    _initialized = true;
  }

  /// Runs the interactive sign-in flow and returns the ID token to send to
  /// the backend. Throws [GoogleSignInException] (from the package) on
  /// cancellation/failure - callers surface its `.description` the same
  /// way they already surface [ApiException] messages.
  Future<String> signInAndGetIdToken() async {
    await _ensureInitialized();
    final account = await GoogleSignIn.instance.authenticate();
    final idToken = account.authentication.idToken;
    if (idToken == null) {
      throw StateError('Google did not return an ID token for this sign-in.');
    }
    return idToken;
  }
}
