import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/mk_colors.dart';
import '../../../core/theme/mk_text.dart';
import '../../auth/application/auth_controller.dart';
import '../../cart/application/cart_controller.dart';
import '../../notifications/application/notification_controller.dart';
import '../../orders/application/orders_controller.dart';
import '../../orders/data/order_models.dart';
import '../../rewards/application/rewards_controller.dart';
import '../../rewards/data/rewards_models.dart';
import '../../shop/application/shop_providers.dart';
import '../../shop/data/product_models.dart';
import '../../shop/presentation/shop_screen.dart' show ProductCard;
import '../../watches/application/watch_controller.dart';
import '../../watches/data/watch_repository.dart';
import '../../wishlist/application/wishlist_controller.dart';
import '../../wishlist/data/wishlist_repository.dart';

/// Matches globals.css's .dashboard-font class: the web dashboard shell
/// (DashboardHeader + DashboardContent — exactly this screen) renders in
/// Poppins, not the site-wide Work Sans every other screen uses (see
/// pages/_app.js's separate `poppins` next/font instance, scoped only to
/// pages/account/index.js's <main className="dashboard-font">). Applied
/// by appending `.dash` to an MkText style so size/weight/color/spacing
/// still come from the shared design tokens — only the family changes.
extension _DashboardFont on TextStyle {
  // fontFamilyFallback matters here, not just style: Poppins/Work Sans
  // (both Google web fonts) have no emoji glyphs, and setting a custom
  // fontFamily with no fallback chain stops Flutter from reaching for the
  // platform emoji font at all — every 👋/🥉/🥈/🥇/💎 on this screen
  // rendered as a tofu box until this was added.
  TextStyle get dash => copyWith(
        fontFamily: 'Poppins',
        fontFamilyFallback: const ['Apple Color Emoji', 'Noto Color Emoji'],
      );
}

/// Screen 2 of the UX/UI mockup ("Home"), brought into parity with
/// mk-frontend's real signed-in dashboard
/// (components/account/DashboardContent.js + PurchaseInsights.js) — not
/// just the mockup. Every section here mirrors something that component
/// actually renders from real data; the same two things it deliberately
/// omits are omitted here too: a live map/driver-location widget
/// (Order.delivery_eta/delivery_driver are plain display strings, no
/// dispatch/geolocation system exists) and a "saved $" stat (no
/// discount/savings concept exists anywhere in the data model).
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(authControllerProvider);
    final rewardsAsync = ref.watch(rewardsControllerProvider);
    final ordersAsync = ref.watch(ordersListProvider);
    final notificationsAsync = ref.watch(notificationControllerProvider);
    final wishlistAsync = ref.watch(wishlistControllerProvider);
    final watchesAsync = ref.watch(watchControllerProvider);
    final trendingAsync = ref.watch(trendingProductsProvider);
    final priceDropAsync = ref.watch(priceDropProductsProvider);
    final marketSavingsAsync = ref.watch(marketSavingsProvider);

    // Mirrors mk-frontend's lib/dashboard.js exactly (same 1.15x multiplier,
    // same closeness sort) — derived client-side from the already-fetched
    // watch list, no dedicated backend endpoint for this slice.
    final closeWatches = (watchesAsync.value ?? const <MkWatch>[]).where((w) {
      final price = w.product.retailPriceCad;
      return w.threshold != null && price != null && price <= w.threshold! * 1.15;
    }).toList()
      ..sort((a, b) => (a.product.retailPriceCad! / a.threshold!).compareTo(b.product.retailPriceCad! / b.threshold!));
    final closeWatchProducts = closeWatches.map((w) => w.product).toList();

    return Scaffold(
      backgroundColor: MkColors.cream,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Matches DashboardHeader.js's top identity bar exactly: logo
            // left, icon cluster right (bell/wishlist/cart). Live chat is
            // left out — web's own version is a "coming soon" stub with no
            // real vendor wired up, not something worth porting as real.
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                SvgPicture.asset('assets/images/mk_logo.svg', height: 40),
                const Spacer(),
                // Fixed 40x40 tap targets, centered icons, 8px gaps between
                // them — matches web's .dashboard-header-icons flex row
                // (gap: 8, align-items: center). A badge's extra width
                // shouldn't be allowed to nudge neighboring icons out of
                // alignment, so each icon gets an equal-size box instead of
                // sizing to its own (badge-dependent) content.
                _HeaderIconButton(
                  onTap: () => context.push('/notifications'),
                  icon: Icons.notifications_none,
                  badgeCount: notificationsAsync.value?.unreadCount ?? 0,
                ),
                const SizedBox(width: 8),
                _HeaderIconButton(
                  onTap: () => context.push('/wishlist'),
                  icon: Icons.favorite_border,
                ),
                const SizedBox(width: 8),
                _HeaderIconButton(
                  onTap: () => context.push(MkRoutes.cart),
                  icon: Icons.shopping_cart_outlined,
                  badgeCount: ref.watch(cartControllerProvider).value?.itemCount ?? 0,
                ),
              ],
            ),
            const SizedBox(height: 14),
            userAsync.when(
              loading: () => const SizedBox.shrink(),
              error: (e, s) => const SizedBox.shrink(),
              // A literal 👋 glyph renders as a tofu box on-device here —
              // Flutter/Impeller on iOS doesn't reliably rasterize Apple's
              // "sbix" color-emoji glyph format no matter what
              // fontFamilyFallback says, so this uses a real vector icon
              // instead of a Unicode character that may or may not exist
              // in any given font.
              data: (user) => Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      'Good ${_dayPart()}${user == null ? '' : ', ${user.name.split(' ').first}'}',
                      style: MkText.h2.copyWith(fontSize: 22, fontWeight: FontWeight.w600, color: MkColors.routeBlue).dash,
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Icon(Icons.waving_hand, size: 20, color: MkColors.amber),
                ],
              ),
            ),
            Text("Here's what's happening with your account today.", style: MkText.caption.copyWith(fontSize: 12.5).dash),
            const SizedBox(height: 14),
            const _HomeSearchBar(),
            const SizedBox(height: 18),
            rewardsAsync.when(
              loading: () => const SizedBox.shrink(),
              error: (e, s) => const _ErrorTile(message: 'Could not load your rewards.'),
              data: (rewards) => _MembershipBanner(rewards: rewards),
            ),
            const SizedBox(height: 18),
            ordersAsync.when(
              loading: () => const SizedBox.shrink(),
              error: (e, s) => const _ErrorTile(message: 'Could not load your account stats.'),
              data: (orders) {
                final placed = orders.length;
                final avgBasket = placed == 0 ? 0.0 : orders.map((o) => o.total).reduce((a, b) => a + b) / placed;
                final memberSince = ref.watch(authControllerProvider).value?.createdAt;
                final watchCount = watchesAsync.value?.length;
                // One shared white card holding all 4 tiles (space-around
                // row), not four separately-boxed tiles — matches
                // DashboardContent.js's single stat-tile .card exactly.
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                  decoration: _cardDecoration(),
                  child: Row(
                    children: [
                      Expanded(child: _StatTile(icon: Icons.shopping_cart, iconBg: MkColors.blue, label: 'Orders', value: '$placed')),
                      Expanded(
                        child: _StatTile(
                          icon: Icons.sell,
                          iconBg: MkColors.red,
                          label: 'Average Basket',
                          value: placed == 0 ? '—' : '\$${avgBasket.toStringAsFixed(2)}',
                        ),
                      ),
                      Expanded(
                        child: _StatTile(
                          icon: Icons.notifications,
                          iconBg: MkColors.purple,
                          label: 'Active Watches',
                          value: watchCount == null ? '—' : '$watchCount',
                        ),
                      ),
                      Expanded(
                        child: _StatTile(
                          icon: Icons.eco,
                          iconBg: MkColors.teal,
                          label: 'Member Since',
                          value: memberSince == null ? '—' : _monthYear(memberSince),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 18),
            marketSavingsAsync.when(
              loading: () => const SizedBox.shrink(),
              error: (e, s) => const SizedBox.shrink(),
              data: (summary) => _MarketSavingsTeaser(summary: summary),
            ),
            // Recent Order placed above Buy Again at the user's explicit
            // request — a deliberate override of web's own DOM order
            // (DashboardContent.js shows Buy Again/Purchase Insights/
            // Favorites before Recent Order/Price Alerts), not an
            // oversight.
            ordersAsync.when(
              loading: () => const SizedBox.shrink(),
              error: (e, s) => const SizedBox.shrink(),
              data: (orders) {
                if (orders.isEmpty) return const _NewAccountWelcomeCard();
                final recentOrder = orders.first;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 20),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => context.push(MkRoutes.order(recentOrder.id)),
                    child: Container(
                      padding: _cardPad,
                      decoration: _cardDecoration(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('RECENT ORDER', style: MkText.eyebrow.dash),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              const Icon(Icons.inventory_2_outlined, size: 16, color: MkColors.teal),
                              const SizedBox(width: 8),
                              Text(recentOrder.orderNumber, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: MkColors.charcoal).dash),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(recentOrder.statusLabel, style: MkText.bodySmall.copyWith(fontSize: 13, color: MkColors.darkGray).dash),
                          if (recentOrder.timeline.isNotEmpty) _TimelineStepper(timeline: recentOrder.timeline),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Text('Track order', style: MkText.bodySmall.copyWith(fontSize: 12.5, color: MkColors.routeBlue, fontWeight: FontWeight.w700).dash),
                              const SizedBox(width: 4),
                              const Icon(Icons.arrow_forward, size: 13, color: MkColors.routeBlue),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
            ordersAsync.when(
              loading: () => const SizedBox.shrink(),
              error: (e, s) => const SizedBox.shrink(),
              data: (orders) {
                // Zero-order fallback: "New arrivals" instead of just
                // hiding Buy Again with nothing filling the gap - mirrors
                // mk-frontend's DashboardContent.js NewAccountRail (a
                // brand-new account has no purchase history yet, so real
                // new-arrival products fill that space instead of leaving
                // the screen looking broken/empty).
                if (orders.isEmpty) {
                  final newArrivalsAsync = ref.watch(newArrivalsProvider);
                  return newArrivalsAsync.when(
                    loading: () => const SizedBox.shrink(),
                    error: (e, s) => const SizedBox.shrink(),
                    data: (list) => _HomeProductRail(title: 'New arrivals', products: list.items),
                  );
                }
                // Dedupe across the last 4 orders (not just the most recent),
                // most-recently-ordered first — matches mk-frontend's
                // lib/dashboard.js exactly, including the 4-order window.
                final seen = <int>{};
                final ids = <int>[];
                for (final order in orders.take(4)) {
                  for (final item in order.items) {
                    if (seen.add(item.productId)) ids.add(item.productId);
                  }
                }
                if (ids.isEmpty) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(bottom: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Buy again', style: MkText.h3.dash),
                      const SizedBox(height: 8),
                      SizedBox(
                        // Was 172 - too short once the size/format line was
                        // added below the name (card overflowed by ~14px).
                        // 190 fits image + 2-line name + size/format line +
                        // price row + the Container's own 8px padding.
                        height: 190,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: ids.take(8).length,
                          separatorBuilder: (context, index) => const SizedBox(width: 10),
                          itemBuilder: (context, index) => _BuyAgainCard(productId: ids[index]),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            trendingAsync.when(
              loading: () => const SizedBox.shrink(),
              error: (e, s) => const SizedBox.shrink(),
              data: (list) => _HomeProductRail(title: 'Trending this week', products: list.items),
            ),
            priceDropAsync.when(
              loading: () => const SizedBox.shrink(),
              error: (e, s) => const SizedBox.shrink(),
              data: (list) => _HomeProductRail(title: 'Price drops', products: list.items),
            ),
            _HomeProductRail(title: 'Close to your price alert', products: closeWatchProducts),
            ordersAsync.when(
              loading: () => const SizedBox.shrink(),
              error: (e, s) => const SizedBox.shrink(),
              data: (orders) => orders.isEmpty
                  ? const SizedBox.shrink()
                  : Padding(padding: const EdgeInsets.only(bottom: 20), child: _PurchaseInsights(orders: orders)),
            ),
            wishlistAsync.when(
              loading: () => const SizedBox.shrink(),
              error: (e, s) => const SizedBox.shrink(),
              data: (items) => items.isEmpty ? const SizedBox.shrink() : Padding(padding: const EdgeInsets.only(bottom: 20), child: _FavoritesCard(items: items)),
            ),
            watchesAsync.when(
              loading: () => const SizedBox.shrink(),
              error: (e, s) => const SizedBox.shrink(),
              data: (watches) => watches.isEmpty ? const SizedBox.shrink() : _WatchesCard(watches: watches),
            ),
          ],
        ),
      ),
    );
  }

  String _monthYear(DateTime d) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${months[d.month - 1]} ${d.year}';
  }

  /// Exact port of mk-frontend's lib/utils.js dayPart().
  String _dayPart() {
    final h = DateTime.now().hour;
    if (h < 12) return 'morning';
    if (h < 18) return 'afternoon';
    return 'evening';
  }
}

/// A single header icon in a fixed 40x40 tap target so three icons with
/// different content (plain vs. badged) stay evenly spaced and vertically
/// centered — matches web's .dashboard-header-icons row (flex, gap: 8,
/// align-items: center).
class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({required this.onTap, required this.icon, this.badgeCount = 0});

  final VoidCallback onTap;
  final IconData icon;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: SizedBox(
        width: 40,
        height: 40,
        child: Center(
          child: Badge(
            label: badgeCount > 0 ? Text('$badgeCount') : null,
            isLabelVisible: badgeCount > 0,
            child: Icon(icon, color: MkColors.charcoal),
          ),
        ),
      ),
    );
  }
}

/// Matches DashboardContent.js's membership banner exactly: a teal
/// gradient card holding the tier/progress copy, with a separate white
/// "points" card nested inside it (not everything rendered white-on-teal
/// the way an earlier version of this screen did).
class _MembershipBanner extends StatelessWidget {
  const _MembershipBanner({required this.rewards});
  final MkRewards rewards;

  @override
  Widget build(BuildContext context) {
    final tier = rewards.tier;
    const eyebrowOnDark = Color(0xFF9FE0D8);
    const softWhite = Color(0xFFEAF9F6);

    return Container(
      clipBehavior: Clip.hardEdge,
      decoration: BoxDecoration(
        gradient: MkColors.gradientTeal,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [BoxShadow(color: MkColors.deepNavy.withValues(alpha: 0.1), blurRadius: 24, offset: const Offset(0, 10))],
      ),
      child: Stack(
        children: [
          // Decorative accents only — no data behind these, purely visual
          // (matches DashboardContent.js's membership-banner overlay).
          Positioned(
            right: -10,
            top: -30,
            child: Container(width: 220, height: 220, decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.16), shape: BoxShape.circle)),
          ),
          Positioned(right: 70, top: 8, child: _Dot(size: 14, opacity: 0.8)),
          Positioned(right: 30, top: 66, child: _Dot(size: 8, opacity: 0.7)),
          Positioned(right: 4, top: 96, child: _Dot(size: 10, opacity: 0.6)),
          Padding(
            padding: const EdgeInsets.all(20),
            // Row layout (tier/progress left, points card right) instead
            // of the taller stacked version — a deliberate, more compact
            // app-specific arrangement requested on top of the same
            // underlying design (nested white points card, decorative
            // accents, colors all unchanged).
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('YOUR MEMBERSHIP', style: MkText.eyebrow.copyWith(fontSize: 10.5, color: eyebrowOnDark).dash),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(tierIcon(tier.name).$1, size: 18, color: tierIcon(tier.name).$2),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              '${tier.name} Member',
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.white).dash,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      if (!tier.isMaxTier) ...[
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Text('${tier.pct}% to ${tier.nextName}', style: MkText.bodySmall.copyWith(fontSize: 11.5, fontWeight: FontWeight.w700, color: softWhite).dash),
                            const SizedBox(width: 4),
                            Icon(Icons.info_outline, size: 11, color: softWhite.withValues(alpha: 0.85)),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: SizedBox(
                            height: 8,
                            child: LinearProgressIndicator(
                              value: tier.pct / 100,
                              backgroundColor: Colors.white.withValues(alpha: 0.28),
                              valueColor: const AlwaysStoppedAnimation(MkColors.routeBlue),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${tier.toNext} more points to unlock exclusive benefits.',
                          style: MkText.caption.copyWith(fontSize: 10.5, fontWeight: FontWeight.w400, color: softWhite.withValues(alpha: 0.85)).dash,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  width: 108,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [BoxShadow(color: MkColors.deepNavy.withValues(alpha: 0.07), blurRadius: 8, offset: const Offset(0, 2))],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Your Points', style: MkText.caption.copyWith(fontSize: 10.5, fontWeight: FontWeight.w600, color: MkColors.darkGray).dash),
                      const SizedBox(height: 3),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text('${rewards.pointsBalance}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: MkColors.deepNavy, height: 1.1).dash),
                          const SizedBox(width: 3),
                          Text('pts', style: MkText.caption.copyWith(fontSize: 10.5, fontWeight: FontWeight.w600, color: MkColors.darkGray).dash),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text('\$${rewards.pointsValue.toStringAsFixed(2)} value', style: MkText.bodySmall.copyWith(fontSize: 10.5, color: MkColors.darkGray).dash),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () => context.push(MkRoutes.rewards),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: MkColors.routeBlue,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            minimumSize: Size.zero,
                          ),
                          child: Text('View Rewards', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 10.5).dash),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.size, required this.opacity});
  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Container(width: size, height: size, decoration: BoxDecoration(color: MkColors.amber.withValues(alpha: opacity), shape: BoxShape.circle));
  }
}

/// Real debounced product search, matching mk-frontend's
/// SearchAutocomplete.js (components/SearchAutocomplete.js) as used in
/// DashboardHeader: typing fetches live suggestions from GET /products,
/// tapping a suggestion goes straight to its PDP, and submitting with no
/// suggestion selected hands the query to the Shop tab's own search
/// state (shopQueryProvider) so results show there — same split as web's
/// goToSuggestion() vs. router.push(`/search?q=`).
class _HomeSearchBar extends ConsumerStatefulWidget {
  const _HomeSearchBar();

  @override
  ConsumerState<_HomeSearchBar> createState() => _HomeSearchBarState();
}

class _HomeSearchBarState extends ConsumerState<_HomeSearchBar> {
  final _controller = TextEditingController();
  Timer? _debounce;
  List<MkProduct> _suggestions = const [];
  bool _loading = false;
  int _requestId = 0;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    final query = value.trim();
    if (query.isEmpty) {
      setState(() {
        _suggestions = const [];
        _loading = false;
      });
      return;
    }
    setState(() {}); // refresh immediately so the clear ("x") button appears without waiting on the debounce
    _debounce = Timer(const Duration(milliseconds: 200), () => _fetchSuggestions(query));
  }

  Future<void> _fetchSuggestions(String query) async {
    final requestId = ++_requestId;
    setState(() => _loading = true);
    try {
      final store = await ref.read(selectedStoreProvider.future);
      if (store == null) return;
      final results = await ref.read(productsRepositoryProvider).listProducts(
            query: query,
            storeSlug: store.slug,
            limit: 8,
          );
      if (!mounted || requestId != _requestId) return; // a newer request fired since - stale response
      setState(() {
        _suggestions = results.items;
        _loading = false;
      });
    } catch (_) {
      // Autosuggest failure shouldn't block typing/submitting - mirrors
      // web's try/catch-and-log-only behavior in SearchAutocomplete.js.
      if (mounted && requestId == _requestId) setState(() => _loading = false);
    }
  }

  void _goToProduct(MkProduct product) {
    _debounce?.cancel();
    setState(() => _suggestions = const []);
    _controller.clear();
    FocusScope.of(context).unfocus();
    context.push('/products/${product.id}');
  }

  void _submitSearch() {
    final query = _controller.text.trim();
    if (query.isEmpty) return;
    _debounce?.cancel();
    setState(() => _suggestions = const []);
    FocusScope.of(context).unfocus();
    ref.read(shopQueryProvider.notifier).setSearch(query);
    context.push(MkRoutes.shop);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Matches DashboardHeader.js's SearchAutocomplete exactly — it's
        // rendered with showLeadingIcon={false} and formClassName=
        // "mk-search-inline" there (globals.css): light-gray pill fill,
        // no border, no leading icon, a circular icon-only submit button
        // on the right — not the white bordered box with an always-on
        // leading icon an earlier version of this screen had.
        Container(
          padding: const EdgeInsets.fromLTRB(16, 0, 6, 0),
          decoration: BoxDecoration(color: MkColors.lightGray, borderRadius: BorderRadius.circular(999)),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  onChanged: _onChanged,
                  onSubmitted: (_) => _submitSearch(),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    isCollapsed: true,
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                    hintText: 'Search products, brands, formats…',
                    hintStyle: MkText.bodySmall.copyWith(fontSize: 13.5).dash,
                  ),
                  style: MkText.bodySmall.copyWith(fontSize: 13.5, color: MkColors.charcoal).dash,
                ),
              ),
              const SizedBox(width: 6),
              InkWell(
                onTap: _submitSearch,
                borderRadius: BorderRadius.circular(16),
                child: SizedBox(
                  width: 32,
                  height: 32,
                  child: Center(
                    child: _loading
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2, color: MkColors.darkGray),
                          )
                        : const Icon(Icons.search, size: 15, color: MkColors.darkGray),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (_suggestions.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: MkColors.lightGray),
            ),
            child: Column(
              children: [
                for (final product in _suggestions)
                  InkWell(
                    onTap: () => _goToProduct(product),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        product.productName,
                                        overflow: TextOverflow.ellipsis,
                                        style: MkText.bodySmall.copyWith(fontWeight: FontWeight.w700, color: MkColors.charcoal).dash,
                                      ),
                                    ),
                                    if ((product.subCategory ?? product.category) != null) ...[
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                        decoration: BoxDecoration(color: MkColors.tealTint, borderRadius: BorderRadius.circular(999)),
                                        child: Text(
                                          product.subCategory ?? product.category!,
                                          style: MkText.caption.copyWith(color: MkColors.teal700, fontWeight: FontWeight.w700, fontSize: 9.5).dash,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                Text(
                                  [product.brand, product.size].whereType<String>().where((s) => s.isNotEmpty).join(' · '),
                                  overflow: TextOverflow.ellipsis,
                                  style: MkText.caption.copyWith(color: MkColors.darkGray).dash,
                                ),
                              ],
                            ),
                          ),
                          Text(
                            product.retailPriceCad == null ? '—' : '\$${product.retailPriceCad!.toStringAsFixed(2)}',
                            style: MkText.bodySmall.copyWith(fontWeight: FontWeight.w700).dash,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

Color _parseHex(String hex) => Color(int.parse(hex.replaceFirst('#', 'FF'), radix: 16));

/// Matches globals.css's .card exactly (white, 1px light-gray border,
/// 16px radius, --shadow-xs) — every white card on this screen (stat
/// tiles, Recent order, Your Favorites, Price Alerts) shares this same
/// class on web, so they share this same decoration here.
BoxDecoration _cardDecoration() => BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: MkColors.lightGray),
      boxShadow: [BoxShadow(color: MkColors.deepNavy.withValues(alpha: 0.06), blurRadius: 2, offset: const Offset(0, 1))],
    );

/// .card-pad's padding (--space-6).
const _cardPad = EdgeInsets.all(24);

/// Fills the Recent Order slot for a brand-new (zero-order) account -
/// mirrors mk-frontend's DashboardContent.js NewAccountSideCard exactly
/// (same copy, same plain white card rather than a second teal gradient
/// banner, which read as a duplicate of the membership card above it).
class _NewAccountWelcomeCard extends StatelessWidget {
  const _NewAccountWelcomeCard();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Container(
        padding: _cardPad,
        decoration: _cardDecoration(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('WELCOME TO MONTKAILASH', style: MkText.eyebrow.dash),
            const SizedBox(height: 6),
            Text('Your first order starts here', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: MkColors.charcoal).dash),
            const SizedBox(height: 6),
            Text(
              "Once you place an order, you'll see your buy again picks, purchase insights, and order history right on this page.",
              style: MkText.bodySmall.copyWith(fontSize: 12.5, color: MkColors.darkGray).dash,
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => context.push(MkRoutes.shop),
                style: ElevatedButton.styleFrom(backgroundColor: MkColors.teal, foregroundColor: Colors.white),
                child: const Text('Browse the shop'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shown instead of silently hiding a section on error — an empty gap
/// with no message is indistinguishable from "nothing to show here" and
/// made a real parsing bug (see core/network/json_utils.dart) invisible
/// until it was hunted down via raw network logs.
class _ErrorTile extends StatelessWidget {
  const _ErrorTile({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: MkColors.redBg, borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          Icon(Icons.error_outline, size: 16, color: MkColors.red),
          const SizedBox(width: 8),
          Expanded(child: Text(message, style: MkText.bodySmall.copyWith(color: MkColors.red).dash)),
        ],
      ),
    );
  }
}

/// Matches DashboardContent.js's StatTile — a colored icon circle over a
/// label/value pair, not just bare text.
class _StatTile extends StatelessWidget {
  const _StatTile({required this.icon, required this.iconBg, required this.label, required this.value});
  final IconData icon;
  final Color iconBg;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    // Bare — no card/border of its own, matching web's StatTile function
    // exactly (it's one cell inside the single shared stat card, not a
    // separately-boxed tile).
    return Column(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
          child: Icon(icon, size: 13, color: Colors.white),
        ),
        const SizedBox(height: 5),
        SizedBox(
          height: 22,
          child: Center(
            child: Text(label, style: MkText.caption.copyWith(fontSize: 9, fontWeight: FontWeight.w600).dash, textAlign: TextAlign.center, maxLines: 2),
          ),
        ),
        const SizedBox(height: 2),
        Text(value, style: MkText.price(fontSize: 12.5).dash),
      ],
    );
  }
}

/// Matches DashboardContent.js's TimelineStepper — real backend-computed
/// icon/bg/fg per step (order_timeline() in mk-backend), not a client-side
/// guess at which step is "current."
class _TimelineStepper extends StatelessWidget {
  const _TimelineStepper({required this.timeline});
  final List<MkTimelineStep> timeline;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Row(
        children: [
          for (var i = 0; i < timeline.length; i++) ...[
            Column(
              children: [
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(color: _parseHex(timeline[i].bg), shape: BoxShape.circle),
                  alignment: Alignment.center,
                  child: Icon(timelineIconData(timeline[i].icon), size: 13, color: _parseHex(timeline[i].fg)),
                ),
                const SizedBox(height: 4),
                SizedBox(
                  width: 64,
                  child: Text(timeline[i].label, style: MkText.caption.copyWith(fontSize: 9.5, fontWeight: FontWeight.w400, color: MkColors.darkGray).dash, textAlign: TextAlign.center),
                ),
              ],
            ),
            if (i < timeline.length - 1)
              Expanded(
                child: Container(
                  height: 2,
                  margin: const EdgeInsets.only(bottom: 16),
                  color: timeline[i].bg == '#E5EAE6' ? MkColors.lightGray : MkColors.teal,
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// Real product card (photo, price, quick-add) fetched via
/// productDetailProvider — matches mk-frontend's ProductRail, not a
/// text-only chip.
class _BuyAgainCard extends ConsumerWidget {
  const _BuyAgainCard({required this.productId});
  final int productId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productAsync = ref.watch(productDetailProvider(productId));

    return productAsync.when(
      loading: () => const SizedBox(width: 110),
      error: (e, s) => const SizedBox.shrink(),
      data: (product) => SizedBox(
        width: 110,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => context.push('/products/${product.id}'),
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AspectRatio(
                  aspectRatio: 1,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: product.imageUrl == null
                        ? Container(color: MkColors.cream)
                        : CachedNetworkImage(imageUrl: product.imageUrl!, fit: BoxFit.contain),
                  ),
                ),
                const SizedBox(height: 6),
                // Fixed height regardless of whether the name wraps to one
                // line or two, so cards in the horizontal row line up
                // instead of varying in height next to each other. Was 28 -
                // confirmed live that's too tight for a real two-line name
                // at this font size (fontSize 11 with Flutter's default
                // line height clips a second line's descenders, e.g. the
                // "g" in "10 mg"), so bumped to fit two full lines cleanly.
                //
                // When a short name only fills one of those two lines, the
                // empty second line shows THC range instead of sitting
                // blank - but a long name that genuinely needs both lines
                // keeps full priority, no THC. Measured with a TextPainter
                // (not a character-count guess) since the wrap point
                // depends on the actual glyph widths at this card's
                // content width.
                _BuyAgainNameLine(name: product.productName, thcMin: product.thcMin, thcMax: product.thcMax),
                const SizedBox(height: 2),
                // Size/format, e.g. "3.5g Dried Flower" - without this a
                // name-only card reads as incomplete. Matches
                // mk-frontend's DashboardContent.js sizeFormat exactly:
                // size, then sub_category falling back to category,
                // joined - not just size alone.
                Text(
                  [product.size, product.subCategory ?? product.category].nonNulls.join(' '),
                  style: MkText.caption.copyWith(fontSize: 10).dash,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        product.retailPriceCad == null ? '—' : '\$${product.retailPriceCad!.toStringAsFixed(2)}',
                        style: MkText.price(fontSize: 12).dash,
                      ),
                    ),
                    InkWell(
                      onTap: () => ref.read(cartControllerProvider.notifier).addItem(product.id),
                      child: const Icon(Icons.add_circle, size: 18, color: MkColors.teal),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Fills the Buy Again card's fixed 2-line name slot (see the call site's
/// comment): a short name that only fills one line shows THC range on the
/// freed second line instead of sitting blank; a name that genuinely needs
/// both lines keeps them, full priority, no THC. Whether it wraps is
/// measured with a TextPainter against the card's real content width -
/// not a character-count guess, since the wrap point depends on actual
/// glyph widths at this font size.
class _BuyAgainNameLine extends StatelessWidget {
  const _BuyAgainNameLine({required this.name, required this.thcMin, required this.thcMax});
  final String name;
  final double? thcMin;
  final double? thcMax;

  static final _nameStyle = MkText.bodySmall.copyWith(fontSize: 11, fontWeight: FontWeight.w700).dash;

  // A recorded 0 is treated the same as missing, not a real reading -
  // products like creams do carry real THC, so "0% THC" on one just means
  // the catalogue is missing that figure, and showing it as if it were a
  // confirmed zero is actively misleading.
  String? get _thcLabel {
    final lo = (thcMin ?? 0) > 0 ? thcMin : null;
    final hi = (thcMax ?? 0) > 0 ? thcMax : null;
    if (lo == null && hi == null) return null;
    if (lo != null && hi != null && lo != hi) {
      return '${lo.toStringAsFixed(0)}–${hi.toStringAsFixed(0)}% THC';
    }
    return '${(hi ?? lo)!.toStringAsFixed(0)}% THC';
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final thcLabel = _thcLabel;
        bool fitsOneLine = false;
        if (thcLabel != null) {
          final painter = TextPainter(
            text: TextSpan(text: name, style: _nameStyle),
            maxLines: 1,
            textDirection: Directionality.of(context),
          )..layout(maxWidth: constraints.maxWidth);
          fitsOneLine = !painter.didExceedMaxLines;
        }

        if (fitsOneLine) {
          return SizedBox(
            height: 32,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(name, style: _nameStyle, maxLines: 1, overflow: TextOverflow.ellipsis),
                Text(
                  thcLabel!,
                  style: MkText.caption.copyWith(fontSize: 9, color: MkColors.teal700).dash,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          );
        }

        return SizedBox(
          height: 32,
          child: Text(name, style: _nameStyle, maxLines: 2, overflow: TextOverflow.ellipsis),
        );
      },
    );
  }
}

/// Matches DashboardContent.js's MarketSavingsTeaser exactly: only renders
/// when real competitor-price comparisons exist AND show MK actually
/// cheaper on average — see mk-backend's get_market_savings_summary
/// (never estimated/fabricated). A negative avgSavingsPct means MK is
/// currently pricier on average, which is correctly suppressed rather
/// than flipped positive.
class _MarketSavingsTeaser extends StatelessWidget {
  const _MarketSavingsTeaser({required this.summary});
  final MkMarketSavingsSummary summary;

  @override
  Widget build(BuildContext context) {
    final pct = summary.avgSavingsPct;
    if (summary.comparedCount == 0 || pct == null || pct <= 0) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: MkColors.tealTint, borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: const BoxDecoration(color: MkColors.teal, shape: BoxShape.circle),
            child: const Icon(Icons.trending_down, size: 16, color: Colors.white),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text.rich(
              TextSpan(
                style: MkText.bodySmall.copyWith(fontSize: 12.5, color: MkColors.charcoal).dash,
                children: [
                  const TextSpan(text: "You're paying "),
                  TextSpan(text: '${pct.toStringAsFixed(0)}% less', style: const TextStyle(fontWeight: FontWeight.w800)),
                  TextSpan(text: ' on average than nearby stores, across ${summary.comparedCount} compared products.'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Shared horizontal rail for the three new home sections (Trending this
/// week / Price drops / Close to your price alert) — unlike Buy Again,
/// these already come back as full MkProduct objects from the
/// trending/price-drop providers (or derived client-side for the watch
/// case), so there's no need for _BuyAgainCard's per-id productDetailProvider
/// fetch. No-ops (renders nothing, not even the title) on an empty list,
/// matching mk-frontend's ProductRail.js same no-op-on-empty rule.
class _HomeProductRail extends StatelessWidget {
  const _HomeProductRail({required this.title, required this.products});
  final String title;
  final List<MkProduct> products;

  @override
  Widget build(BuildContext context) {
    if (products.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: MkText.h3.dash),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < products.length; i++) ...[
                  if (i > 0) const SizedBox(width: 12),
                  SizedBox(width: 180, child: ProductCard(product: products[i], compact: true)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Matches PurchaseInsights.js exactly: a bar chart of order frequency by
/// month, and a donut of spend by category — both computed client-side
/// from the already-fetched order history, no extra network calls, no
/// fabricated figures.
class _PurchaseInsights extends StatelessWidget {
  const _PurchaseInsights({required this.orders});
  final List<MkOrder> orders;

  static const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

  static const _categoryColors = <String, Color>{
    'Flower': MkColors.teal,
    'Vapes': MkColors.blue,
    'Edibles': MkColors.amber,
    'Extracts': MkColors.purple,
    'Topicals': MkColors.red,
  };
  static const _otherColor = MkColors.mutedGray;

  @override
  Widget build(BuildContext context) {
    final byMonth = <String, int>{};
    for (final order in orders) {
      final key = '${_months[order.placedAt.month - 1]} ${order.placedAt.year.toString().substring(2)}';
      byMonth[key] = (byMonth[key] ?? 0) + 1;
    }
    final frequency = byMonth.entries.toList();

    final byCategory = <String, double>{};
    var total = 0.0;
    for (final order in orders) {
      for (final item in order.items) {
        final cat = item.productCategory ?? 'Other';
        byCategory[cat] = (byCategory[cat] ?? 0) + item.lineTotal;
        total += item.lineTotal;
      }
    }
    final categories = byCategory.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

    return Container(
      padding: _cardPad,
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Purchase Insights', style: MkText.h3.dash),
          const SizedBox(height: 14),
          Text('Purchase Frequency', style: MkText.caption.copyWith(fontWeight: FontWeight.w700, color: MkColors.darkGray).dash),
          const SizedBox(height: 8),
          SizedBox(
            height: 110,
            child: frequency.isEmpty
                ? const SizedBox.shrink()
                : BarChart(
                    BarChartData(
                      alignment: BarChartAlignment.spaceAround,
                      gridData: const FlGridData(show: false),
                      borderData: FlBorderData(show: false),
                      titlesData: FlTitlesData(
                        leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (value, meta) {
                              final i = value.toInt();
                              if (i < 0 || i >= frequency.length) return const SizedBox.shrink();
                              return Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(frequency[i].key, style: MkText.caption.copyWith(fontSize: 9).dash),
                              );
                            },
                          ),
                        ),
                      ),
                      barGroups: [
                        for (var i = 0; i < frequency.length; i++)
                          BarChartGroupData(x: i, barRods: [
                            BarChartRodData(
                              toY: frequency[i].value.toDouble(),
                              color: MkColors.teal,
                              width: 16,
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
                            ),
                          ]),
                      ],
                    ),
                  ),
          ),
          const SizedBox(height: 18),
          Text('Categories', style: MkText.caption.copyWith(fontWeight: FontWeight.w700, color: MkColors.darkGray).dash),
          const SizedBox(height: 8),
          Row(
            children: [
              SizedBox(
                width: 96,
                height: 96,
                child: categories.isEmpty
                    ? const SizedBox.shrink()
                    : PieChart(
                        PieChartData(
                          sectionsSpace: 2,
                          centerSpaceRadius: 26,
                          sections: [
                            for (final c in categories)
                              PieChartSectionData(
                                value: c.value,
                                color: _categoryColors[c.key] ?? _otherColor,
                                radius: 20,
                                showTitle: false,
                              ),
                          ],
                        ),
                      ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final c in categories)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Row(
                          children: [
                            Container(width: 8, height: 8, decoration: BoxDecoration(color: _categoryColors[c.key] ?? _otherColor, shape: BoxShape.circle)),
                            const SizedBox(width: 6),
                            Expanded(child: Text(c.key, style: MkText.bodySmall.copyWith(fontSize: 11).dash)),
                            Text(
                              total > 0 ? '${(c.value / total * 100).round()}%' : '0%',
                              style: MkText.caption.dash,
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Matches DashboardContent.js's FavoritesCard — top 3 wishlist items
/// with real photos/prices and a quick-add action.
class _FavoritesCard extends ConsumerWidget {
  const _FavoritesCard({required this.items});
  final List<MkWishlistItem> items;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: _cardPad,
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('Your Favorites', style: MkText.h3.dash)),
              InkWell(
                onTap: () => context.push('/wishlist'),
                child: Text('View all', style: MkText.bodySmall.copyWith(fontSize: 12, color: MkColors.routeBlue, fontWeight: FontWeight.w700).dash),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (final item in items.take(3)) _FavoriteRow(item: item),
        ],
      ),
    );
  }
}

class _FavoriteRow extends ConsumerWidget {
  const _FavoriteRow({required this.item});
  final MkWishlistItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final product = item.product;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              width: 40,
              height: 40,
              child: product.imageUrl == null
                  ? Container(color: MkColors.cream)
                  : CachedNetworkImage(imageUrl: product.imageUrl!, fit: BoxFit.contain),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: InkWell(
              onTap: () => context.push('/products/${product.id}'),
              child: Text(product.productName, style: MkText.bodySmall.copyWith(fontWeight: FontWeight.w700, fontSize: 11.5, color: MkColors.charcoal).dash, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ),
          Text(product.retailPriceCad == null ? '—' : '\$${product.retailPriceCad!.toStringAsFixed(2)}', style: MkText.price(fontSize: 11.5).copyWith(color: MkColors.deepNavy).dash),
          IconButton(
            onPressed: () => ref.read(cartControllerProvider.notifier).addItem(product.id),
            icon: const Icon(Icons.shopping_cart_outlined, size: 16, color: MkColors.darkGray),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
          ),
        ],
      ),
    );
  }
}

/// Matches DashboardContent.js's WatchesCard — top 3 price alerts with
/// real "at target"/"alert ≤ $X"/"notify on restock" status.
class _WatchesCard extends StatelessWidget {
  const _WatchesCard({required this.watches});
  final List<MkWatch> watches;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: _cardPad,
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('Price Alerts', style: MkText.h3.dash)),
              InkWell(
                onTap: () => context.push('/watches'),
                child: Text('View all', style: MkText.bodySmall.copyWith(fontSize: 12, color: MkColors.routeBlue, fontWeight: FontWeight.w700).dash),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (final watch in watches.take(3)) _WatchRow(watch: watch),
        ],
      ),
    );
  }
}

class _WatchRow extends StatelessWidget {
  const _WatchRow({required this.watch});
  final MkWatch watch;

  @override
  Widget build(BuildContext context) {
    final product = watch.product;
    final price = product.retailPriceCad;
    final atTarget = watch.threshold != null && price != null && price <= watch.threshold!;
    final statusText = atTarget
        ? 'At target price'
        : watch.threshold != null
            ? 'Alert ≤ \$${watch.threshold!.toStringAsFixed(2)}'
            : 'Notify on restock';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              width: 40,
              height: 40,
              child: product.imageUrl == null
                  ? Container(color: MkColors.cream)
                  : CachedNetworkImage(imageUrl: product.imageUrl!, fit: BoxFit.contain),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: InkWell(
              onTap: () => context.push('/products/${product.id}'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(product.productName, style: MkText.bodySmall.copyWith(fontWeight: FontWeight.w700, fontSize: 12.5, color: MkColors.charcoal).dash, maxLines: 1, overflow: TextOverflow.ellipsis),
                  Text(statusText, style: MkText.caption.copyWith(fontSize: 11, fontWeight: FontWeight.w600, color: atTarget ? MkColors.teal700 : MkColors.darkGray).dash),
                ],
              ),
            ),
          ),
          Text(price == null ? '—' : '\$${price.toStringAsFixed(2)}', style: MkText.price(fontSize: 12.5).copyWith(color: MkColors.deepNavy).dash),
        ],
      ),
    );
  }
}
