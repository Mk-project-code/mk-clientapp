/// Google Sign-In client IDs. Neither value is a secret (see mk-backend's
/// GOOGLE_CLIENT_ID setting comment) - a Google OAuth client ID is a
/// public identifier, safe to embed in a built app the same way it's
/// safe in a web page's HTML.
library;

/// The same Web application OAuth client mk-backend verifies every ID
/// token's `aud` claim against (app/config.py's GOOGLE_CLIENT_ID) and
/// mk-frontend's NEXT_PUBLIC_GOOGLE_CLIENT_ID uses - passed here as
/// GoogleSignIn's `serverClientId` so the token this app gets back is
/// audienced for that same backend, not a mobile-only client. One value,
/// shared across web/iOS/Android by design - never needs to change per
/// platform.
const String googleWebClientId = '585628646046-pio8dmqchkruvnj4gjvfpb57jfh17bjs.apps.googleusercontent.com';

/// iOS's own OAuth client (type "iOS", bundle ID
/// ca.montkailash.mkClientApp.devtest) - Google requires a
/// platform-specific client for the native sign-in UI/redirect to launch
/// at all, separate from googleWebClientId above (which only controls the
/// issued token's audience, not which app is allowed to trigger the
/// flow). Also wired into ios/Runner/Info.plist's CFBundleURLTypes as
/// this same client ID's "reversed" form - both are needed for the
/// native sign-in redirect to complete.
const String googleIosClientId = '585628646046-s8lv09v617hj9li64mtm30pclbdcn5ge.apps.googleusercontent.com';

/// Android's own OAuth client (type "Android", package
/// ca.montkailash.mk_client_app) - exists in Google Cloud Console purely
/// so Google will allow sign-in from this package+SHA-1 fingerprint.
/// Unlike iOS, nothing in this app's code ever references the value
/// itself (see google_sign_in_android's README) - kept here only as a
/// record of which client is registered.
const String googleAndroidClientId = '585628646046-g3al365ehehcob2dkdfe0cft81vj33a9.apps.googleusercontent.com';
