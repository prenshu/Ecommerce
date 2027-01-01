import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../services/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/motion_kit.dart';
import '../shared/profile_settings_screen.dart';
import 'cart_checkout_screen.dart';
import 'home_screen.dart';
import 'orders_screen.dart';
import 'product_detail_screen.dart';
import 'search_screen.dart';
import 'support_screen.dart';
import 'wishlist_screen.dart';

class UserShell extends StatefulWidget {
  const UserShell({super.key});

  @override
  State<UserShell> createState() => _UserShellState();
}

class _UserShellState extends State<UserShell> {
  int _tabIndex = 0;
  final List<int> _tabHistory = [];
  bool _exitDialogOpen = false;
  bool _searchVoice = false;
  bool _searchImage = false;
  int _searchKeyCounter = 0;
  bool _searchHasQuery = false;
  int _searchClearNonce = 0;

  void _selectTab(int target, {bool resetSearchModes = false}) {
    if (_tabIndex == target) return;
    setState(() {
      if (resetSearchModes && target == 1) {
        _searchVoice = false;
        _searchImage = false;
      }
      if (target == 0) {
        _tabHistory.clear();
      } else {
        _tabHistory.remove(target);
        _tabHistory.add(_tabIndex);
      }
      _tabIndex = target;
    });
  }

  Future<void> _handleBackPress() async {
    // 1. If searching on the Search tab, clear search first
    if (_tabIndex == 1 && _searchHasQuery) {
      setState(() {
        _searchClearNonce++;
        _searchHasQuery = false;
      });
      return;
    }
    // 2. Pop back through previously visited tabs
    if (_tabHistory.isNotEmpty) {
      setState(() => _tabIndex = _tabHistory.removeLast());
      return;
    }
    // 3. Always return to Home tab before offering to exit
    if (_tabIndex != 0) {
      setState(() => _tabIndex = 0);
      return;
    }
    // 4. Already on Home -> confirm before exiting app
    if (_exitDialogOpen) return;
    _exitDialogOpen = true;
    await showExitAppDialog(context);
    _exitDialogOpen = false;
  }

  void _openSearch({bool startVoice = false, bool startImage = false}) {
    setState(() {
      if (_tabIndex != 1) {
        _tabHistory.remove(1);
        _tabHistory.add(_tabIndex);
      }
      _searchVoice = startVoice;
      _searchImage = startImage;
      _searchKeyCounter++;
      _tabIndex = 1;
    });
  }

  void _openCart() {
    Navigator.of(context).push(
      MotionRoute.slideFade(
        CartCheckoutScreen(
          onOrderPlaced: () {
            if (mounted) _selectTab(2);
          },
        ),
      ),
    );
  }

  void _openSupport() {
    Navigator.of(context).push(
      MotionRoute.slideFade(const SupportScreen()),
    );
  }

  void _openNotifications() {
    final state = context.read<AppState>();
    state.markAllNotificationsRead();
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => Consumer<AppState>(
        builder: (_, s, _) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Order & Store Notifications',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 12),
              if (s.notifications.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Center(child: Text('No notifications yet.')),
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: s.notifications.length,
                    separatorBuilder: (_, _) => const Divider(),
                    itemBuilder: (_, i) {
                      final n = s.notifications[i];
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const CircleAvatar(
                          child: Icon(Icons.local_shipping_outlined, size: 18),
                        ),
                        title: Text(
                          n.title,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        subtitle: Text(
                          '${n.body}\n${DateFormat.jm().format(n.timestamp)}',
                        ),
                        onTap: () {
                          Navigator.pop(ctx);
                          if (n.orderId != null) {
                            _selectTab(2);
                          }
                        },
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    final shellData = context.select<AppState, ({
      int wishlistCount,
      int cartCount,
      int? requestedUserTab,
      bool hasCompared,
      String? deepLinkProductId,
    })>(
      (s) => (
        wishlistCount: s.wishlistCount,
        cartCount: s.cartCount,
        requestedUserTab: s.requestedUserTab,
        hasCompared: s.comparedProducts.isNotEmpty,
        deepLinkProductId: s.pendingDeepLinkProductId,
      ),
    );
    final tokens = context.storeTokens;

    if (shellData.requestedUserTab != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final target = state.consumeRequestedUserTab();
        if (target != null && mounted && _tabIndex != target) {
          _selectTab(target);
        }
      });
    }

    if (shellData.deepLinkProductId != null && state.products.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final id = state.consumePendingDeepLinkProduct();
        if (id == null || !mounted) return;
        final match = state.products.where((p) => p.id == id).firstOrNull;
        if (match != null) {
          Navigator.of(context).push(
            MotionRoute.slideFade(
              ProductDetailScreen(product: match, heroPrefix: 'deeplink'),
            ),
          );
        }
      });
    }

    final pages = [
      HomeScreen(
        onOpenSearch: _openSearch,
        onOpenCart: _openCart,
        onOpenNotifications: _openNotifications,
        onOpenSupport: _openSupport,
      ),
      SearchScreen(
        key: ValueKey('search-$_searchKeyCounter'),
        initialVoice: _searchVoice,
        initialImage: _searchImage,
        clearNonce: _searchClearNonce,
        onQueryChanged: (hasQuery) {
          if (_searchHasQuery != hasQuery && mounted) {
            setState(() => _searchHasQuery = hasQuery);
          }
        },
      ),
      const OrdersScreen(),
      const WishlistScreen(),
      ProfileSettingsScreen(onOpenSupport: _openSupport),
    ];

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _handleBackPress();
      },
      child: Scaffold(
      body: BackdropGroup(
      child: Stack(
        children: [
          const Positioned.fill(
            child: FloatingAmbientBackdrop(subtle: true),
          ),
          DirectionalTabStack(
            index: _tabIndex,
            children: pages,
          ),

          // Live Push Notification Overlay
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: PushNotificationOverlay(
              onTapBanner: (n) {
                if (n.orderId != null) {
                  _selectTab(2);
                }
              },
            ),
          ),

          // Floating Compare Pill when >= 1 item selected
          if ((_tabIndex == 0 || _tabIndex == 1) && shellData.hasCompared)
            const Positioned(
              key: ValueKey('user-compare-pill'),
              left: 16,
              bottom: 94,
              child: FloatingCompareBar(),
            ),

          // Floating 24/7 AI Support Pill (above Cart pill on Home/Search)
          if (_tabIndex == 0 || _tabIndex == 1)
            Positioned(
              key: const ValueKey('user-support-pill'),
              right: 16,
              bottom: 150,
              child: Semantics(
                button: true,
                label: '24/7 AI & Live Support',
                child: Tooltip(
                  message: '24/7 AI & Live Support',
                  child: LiquidTouchSurface(
                    mode: LiquidTouchMode.icon,
                    borderRadius: 18,
                    onTap: _openSupport,
                    child: GlassContainer(
                      padding: const EdgeInsets.all(11),
                      borderRadius: 18,
                      useBackdropGroup: true,
                      child: Icon(
                        Icons.support_agent_rounded,
                        size: 21,
                        color: tokens.textPrimary,
                      ),
                    ),
                  ),
                ),
              ),
            ),

          // Easy-Access Floating Liquid Glass Cart Button with Live Badge
          if (_tabIndex != 4)
            Positioned(
              key: const ValueKey('user-cart-pill'),
              right: 16,
              bottom: 92,
              child: Semantics(
                button: true,
                label: 'Open Shopping Cart',
                child: Tooltip(
                  message: 'Shopping Cart',
                  child: FlyToBagTarget(
                    child: LiquidTouchSurface(
                      mode: LiquidTouchMode.icon,
                      borderRadius: 18,
                      onTap: _openCart,
                      child: GlassContainer(
                        padding: const EdgeInsets.all(12),
                        borderRadius: 18,
                        useBackdropGroup: true,
                        child: AnimatedNumericBadge(
                          count: shellData.cartCount,
                          child: Icon(
                            Icons.shopping_bag_outlined,
                            size: 22,
                            color: tokens.buyActionColor,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),

          // Animated Add-to-Cart Liquid Glass Popup
          Positioned.fill(
            child: AddedToCartPopupOverlay(
              onViewCart: _openCart,
              bottomOffset: 94,
            ),
          ),

          // Floating Glassmorphic Bottom Navigation Bar with Gliding Pill
          Positioned(
            key: const ValueKey('user-bottom-nav'),
            left: 18,
            right: 18,
            bottom: 14,
            child: SafeArea(
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: GlassContainer(
                      padding: EdgeInsets.zero,
                      borderRadius: 999,
                      enableBlur: true,
                      useBackdropGroup: true,
                      color: Theme.of(context).brightness == Brightness.dark
                          ? Colors.black.withValues(alpha: 0.16)
                          : Colors.white.withValues(alpha: 0.10),
                      child: const SizedBox.expand(),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(4),
                    child: SlidingPillNavBar(
                      key: const ValueKey('user-sliding-nav'),
                      selectedIndex: _tabIndex,
                      onTap: (i) => _selectTab(i, resetSearchModes: true),
                      items: [
                        const NavPillItem(
                          icon: Icons.home_outlined,
                          activeIcon: Icons.home_rounded,
                          label: 'Home',
                        ),
                        const NavPillItem(
                          icon: Icons.search_rounded,
                          activeIcon: Icons.search_rounded,
                          label: 'Search',
                        ),
                        const NavPillItem(
                          icon: Icons.local_shipping_outlined,
                          activeIcon: Icons.local_shipping_rounded,
                          label: 'Orders',
                        ),
                        NavPillItem(
                          icon: Icons.favorite_border_rounded,
                          activeIcon: Icons.favorite_rounded,
                          label: 'Wishlist',
                          badgeCount: shellData.wishlistCount,
                        ),
                        const NavPillItem(
                          icon: Icons.person_outline_rounded,
                          activeIcon: Icons.person_rounded,
                          label: 'Profile',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      ),
      ),
    );
  }
}
