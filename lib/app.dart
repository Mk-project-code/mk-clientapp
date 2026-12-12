import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'core/theme/mk_theme.dart';

/// Application root. Routing is delegated to [appRouterProvider]
/// (core/router/app_router.dart) — the age-gate and authentication
/// guards are added there in Steps 2 and 5, not here.
class MkApp extends ConsumerWidget {
  const MkApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'MontKailash',
      debugShowCheckedModeBanner: false,
      theme: buildMkTheme(),
      routerConfig: router,
      // Tap anywhere to dismiss the keyboard - the app had no such
      // behavior at all (confirmed live: an inline qty-edit field
      // (cart_screen.dart/product_detail_screen.dart's "tap quantity to
      // edit inline") left the keyboard stuck open with no way to close
      // it if you switched tabs while it still had focus, since neither
      // screen has anywhere else to tap that would unfocus it). This is
      // the standard app-wide safety net other apps have by default;
      // see those two files for the more targeted fix at the actual
      // trigger.
      builder: (context, child) => GestureDetector(
        onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
        behavior: HitTestBehavior.translucent,
        child: child,
      ),
    );
  }
}
