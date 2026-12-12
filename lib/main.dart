import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

import 'app.dart';

/// Crash/error reporting DSN, supplied at build time via
///   flutter run --dart-define=SENTRY_DSN=https://...
/// matching the same --dart-define-from-file pattern as API_BASE_URL
/// (see env/dev.json.example). Left empty by default — Sentry's SDK is a
/// documented safe no-op with an empty DSN, so local development doesn't
/// require a real Sentry project, the same "missing config stays
/// visible, never silently fakes success" rule mk-backend's own config.py
/// uses for its own optional integrations (email, push, blob storage).
const String _sentryDsn = String.fromEnvironment('SENTRY_DSN', defaultValue: '');

/// Entry point. [ProviderScope] must wrap the application root so every
/// widget in the tree can access Riverpod providers (see
/// core/network/providers.dart).
Future<void> main() async {
  await SentryFlutter.init(
    (options) {
      options.dsn = _sentryDsn;
      // Only actually reports when a real DSN is supplied; see _sentryDsn's
      // doc comment above.
      options.tracesSampleRate = 1.0;
    },
    appRunner: () => runApp(const ProviderScope(child: MkApp())),
  );
}
