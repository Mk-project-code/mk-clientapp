// Smoke test confirming the application boots and the router's redirect
// guard sends a fresh (unverified, signed-out) launch to the age gate —
// not to Home — per lib/core/router/app_router.dart's redirect logic.
//
// Both AgeGateController and AuthController read from storage during
// their build() step. shared_preferences ships an official in-memory
// test helper (setMockInitialValues); flutter_secure_storage does not,
// which is exactly why TokenStorage depends on the SecureKeyValueStore
// interface (see core/storage/token_storage.dart) — this test supplies
// an in-memory fake instead of exercising the real platform channel.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mk_client_app/app.dart';
import 'package:mk_client_app/core/network/providers.dart';
import 'package:mk_client_app/core/storage/token_storage.dart';

class _FakeSecureKeyValueStore implements SecureKeyValueStore {
  final _values = <String, String>{};

  @override
  Future<void> write({required String key, required String? value}) async {
    if (value == null) {
      _values.remove(key);
    } else {
      _values[key] = value;
    }
  }

  @override
  Future<String?> read({required String key}) async => _values[key];

  @override
  Future<void> delete({required String key}) async => _values.remove(key);
}

void main() {
  testWidgets('A fresh launch redirects to the age gate before Home', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStorageProvider.overrideWithValue(TokenStorage(_FakeSecureKeyValueStore())),
        ],
        child: const MkApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('You must be 19 years of age or older to enter this site'), findsOneWidget);
    expect(find.text('Home — placeholder'), findsNothing);
  });
}
