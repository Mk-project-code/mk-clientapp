import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/account/presentation/account_screen.dart';
import '../../features/account/presentation/addresses_screen.dart';
import '../../features/account/presentation/journal_screen.dart';
import '../../features/account/presentation/profile_screen.dart';
import '../../features/account/presentation/referral_screen.dart';
import '../../features/auth/application/auth_controller.dart';
import '../../features/auth/application/biometric_lock_controller.dart';
import '../../features/auth/presentation/app_lock_screen.dart';
import '../../features/auth/presentation/forgot_password_screen.dart';
import '../../features/auth/presentation/reset_password_screen.dart';
import '../../features/auth/presentation/sign_in_screen.dart';
import '../../features/auth/presentation/sign_up_screen.dart';
import '../../features/cart/presentation/cart_screen.dart';
import '../../features/cart/presentation/checkout_screen.dart';
import '../../features/claims/presentation/claim_detail_screen.dart';
import '../../features/claims/presentation/claims_screen.dart';
import '../../features/community/presentation/community_feed_screen.dart';
import '../../features/community/presentation/community_post_detail_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/legal/data/legal_docs.dart';
import '../../features/legal/presentation/legal_screen.dart';
import '../../features/notifications/presentation/notifications_screen.dart';
import '../../features/onboarding/application/age_gate_controller.dart';
import '../../features/onboarding/presentation/age_gate_screen.dart';
import '../../features/onboarding/presentation/not_eligible_screen.dart';
import '../../features/orders/presentation/order_detail_screen.dart';
import '../../features/orders/presentation/orders_screen.dart';
import '../../features/rewards/presentation/rewards_screen.dart';
import '../../features/shop/presentation/compare_screen.dart';
import '../../features/shop/presentation/product_detail_screen.dart';
import '../../features/shop/presentation/shop_screen.dart';
import '../../features/watches/presentation/watches_screen.dart';
import '../../features/wishlist/presentation/wishlist_screen.dart';
import '../theme/mk_colors.dart';

/// Route paths, centralized so no screen hardcodes a path string directly.
class MkRoutes {
  MkRoutes._();

  static const ageGate = '/age-gate';
  static const notEligible = '/not-eligible';
  static const appLock = '/app-lock';
  static const signIn = '/sign-in';
  static const signUp = '/sign-up';
  static const forgotPassword = '/forgot-password';
  static const resetPassword = '/reset-password';
  static const home = '/';
  static const shop = '/shop';
  static const compare = '/compare';
  static const cart = '/cart';
  static const checkout = '/checkout';
  static const orders = '/orders';
  static const rewards = '/rewards';
  static const account = '/account';
  static const claims = '/claims';
  static const community = '/community';
  static String product(int id) => '/products/$id';
  static String order(int id) => '/orders/$id';
  static String claim(int id) => '/claims/$id';
  static String communityPost(int id) => '/community/$id';
}

/// Notifies GoRouter's `redirect` to re-run without recreating the whole
/// GoRouter object - the `Provider<GoRouter>` below only builds once
/// (nothing in its own body is `ref.watch`ed), so navigating away from
/// whatever screen the user is currently on no longer happens as a side
/// effect of unrelated state changing elsewhere (confirmed live: toggling
/// Face ID lock from deep in Profile settings was bouncing back to Home,
/// because each toggle rebuilt a fresh GoRouter whose `initialLocation`
/// is Home - that's what this class exists to prevent).
class _RouterRefreshNotifier extends ChangeNotifier {
  _RouterRefreshNotifier(Ref ref) {
    ref.listen(ageGateControllerProvider, (_, _) => notifyListeners());
    ref.listen(authControllerProvider, (_, _) => notifyListeners());
    ref.listen(biometricLockControllerProvider, (_, _) => notifyListeners());
    ref.listen(biometricUnlockedProvider, (_, _) => notifyListeners());
  }
}

/// Application router.
///
/// `redirect` is the single gate every navigation passes through,
/// enforcing: age-verified before anything else, then signed-in, then
/// Face ID-unlocked (if enabled), in that order — mirroring the age
/// gate's own page (Screen 1) preceding every other screen in the UX
/// mockup.
final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier(ref);
  ref.onDispose(refreshNotifier.dispose);

  return GoRouter(
    initialLocation: MkRoutes.home,
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final path = state.matchedLocation;
      final ageGateState = ref.read(ageGateControllerProvider);
      final authState = ref.read(authControllerProvider);
      final biometricLockState = ref.read(biometricLockControllerProvider);
      final biometricUnlocked = ref.read(biometricUnlockedProvider);

      // Don't redirect mid-load — avoids bouncing a returning,
      // already-verified/signed-in user to the gate for one frame
      // while persisted state is still being read.
      if (ageGateState.isLoading || authState.isLoading || biometricLockState.isLoading) return null;

      // Never redirect away from the decline dead end.
      if (path == MkRoutes.notEligible) return null;

      final isVerified = ageGateState.value?.verified ?? false;
      if (!isVerified) {
        return path == MkRoutes.ageGate ? null : MkRoutes.ageGate;
      }

      final isSignedIn = authState.value != null;
      if (!isSignedIn) {
        final onAuthScreen = path == MkRoutes.signIn || path == MkRoutes.signUp;
        return onAuthScreen ? null : MkRoutes.signIn;
      }

      // Signed in but Face ID lock is on and not yet unlocked this
      // launch - block everything else, same "before anything else"
      // treatment as the age gate above.
      final lockEnabled = biometricLockState.value ?? false;
      if (lockEnabled && !biometricUnlocked) {
        return path == MkRoutes.appLock ? null : MkRoutes.appLock;
      }

      // Verified, signed in, unlocked: don't allow sitting on an entry
      // screen.
      final onEntryScreen =
          path == MkRoutes.ageGate || path == MkRoutes.signIn || path == MkRoutes.signUp || path == MkRoutes.appLock;
      return onEntryScreen ? MkRoutes.home : null;
    },
    routes: [
      GoRoute(
        path: MkRoutes.ageGate,
        builder: (context, state) => const AgeGateScreen(),
      ),
      GoRoute(
        path: MkRoutes.notEligible,
        builder: (context, state) => const NotEligibleScreen(),
      ),
      GoRoute(
        path: MkRoutes.appLock,
        builder: (context, state) => const AppLockScreen(),
      ),
      GoRoute(
        path: MkRoutes.signIn,
        builder: (context, state) => const SignInScreen(),
      ),
      GoRoute(
        path: MkRoutes.signUp,
        builder: (context, state) => const SignUpScreen(),
      ),
      GoRoute(
        path: MkRoutes.forgotPassword,
        builder: (context, state) => ForgotPasswordScreen(initialEmail: state.uri.queryParameters['email']),
      ),
      GoRoute(
        path: MkRoutes.resetPassword,
        builder: (context, state) => ResetPasswordScreen(initialEmail: state.uri.queryParameters['email']),
      ),
      GoRoute(
        path: MkRoutes.compare,
        builder: (context, state) => const CompareScreen(),
      ),
      GoRoute(
        path: '/products/:id',
        builder: (context, state) {
          final id = int.parse(state.pathParameters['id']!);
          return ProductDetailScreen(productId: id);
        },
      ),
      GoRoute(
        path: MkRoutes.cart,
        builder: (context, state) => const CartScreen(),
      ),
      GoRoute(
        path: MkRoutes.checkout,
        builder: (context, state) => const CheckoutScreen(),
      ),
      GoRoute(
        path: '/orders/:id',
        builder: (context, state) {
          final id = int.parse(state.pathParameters['id']!);
          return OrderDetailScreen(orderId: id);
        },
      ),
      GoRoute(
        path: MkRoutes.claims,
        builder: (context, state) => const ClaimsScreen(),
      ),
      GoRoute(
        path: '/claims/:id',
        builder: (context, state) {
          final id = int.parse(state.pathParameters['id']!);
          return ClaimDetailScreen(claimId: id);
        },
      ),
      GoRoute(
        path: MkRoutes.community,
        builder: (context, state) => const CommunityFeedScreen(),
      ),
      GoRoute(
        path: '/community/:id',
        builder: (context, state) {
          final id = int.parse(state.pathParameters['id']!);
          return CommunityPostDetailScreen(postId: id);
        },
      ),
      GoRoute(
        path: '/account/addresses',
        builder: (context, state) => const AddressesScreen(),
      ),
      GoRoute(
        path: '/account/journal',
        builder: (context, state) => const JournalScreen(),
      ),
      GoRoute(
        path: '/account/referral',
        builder: (context, state) => const ReferralScreen(),
      ),
      GoRoute(
        path: '/account/profile',
        builder: (context, state) => const ProfileScreen(),
      ),
      GoRoute(
        path: '/legal',
        builder: (context, state) {
          final doc = state.uri.queryParameters['doc'];
          return LegalScreen(initialDoc: doc ?? kDefaultLegalDoc);
        },
      ),
      GoRoute(
        path: '/wishlist',
        builder: (context, state) => const WishlistScreen(),
      ),
      GoRoute(
        path: '/watches',
        builder: (context, state) => const WatchesScreen(),
      ),
      GoRoute(
        path: '/notifications',
        builder: (context, state) => const NotificationsScreen(),
      ),
      // The 5 mockup tabs (Home/Shop/Orders/Rewards/Account) each keep
      // their own navigation stack via StatefulShellBranch, with the
      // bottom nav bar persisting across all of them — unlike the routes
      // above (cart, checkout, PDP, order detail), which are deliberately
      // full-screen pushes with no bottom bar, matching the mockup.
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) => _TabShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(path: MkRoutes.home, builder: (context, state) => const HomeScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: MkRoutes.shop, builder: (context, state) => const ShopScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: MkRoutes.orders, builder: (context, state) => const OrdersScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: MkRoutes.rewards, builder: (context, state) => const RewardsScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: MkRoutes.account, builder: (context, state) => const AccountScreen()),
          ]),
        ],
      ),
    ],
  );
});

/// The persistent bottom navigation bar wrapping all 5 tabs.
class _TabShell extends StatelessWidget {
  const _TabShell({required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: navigationShell.currentIndex,
        onTap: (index) => navigationShell.goBranch(index, initialLocation: index == navigationShell.currentIndex),
        type: BottomNavigationBarType.fixed,
        selectedItemColor: MkColors.teal700,
        unselectedItemColor: MkColors.mutedGray,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_outlined), activeIcon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.storefront_outlined), activeIcon: Icon(Icons.storefront), label: 'Shop'),
          BottomNavigationBarItem(icon: Icon(Icons.receipt_long_outlined), activeIcon: Icon(Icons.receipt_long), label: 'Orders'),
          BottomNavigationBarItem(icon: Icon(Icons.card_giftcard_outlined), activeIcon: Icon(Icons.card_giftcard), label: 'Rewards'),
          BottomNavigationBarItem(icon: Icon(Icons.person_outline), activeIcon: Icon(Icons.person), label: 'Account'),
        ],
      ),
    );
  }
}
