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
  bool _searchVoice = false;
  bool _searchImage = false;
  int _searchKeyCounter = 0;

  void _openSearch({bool startVoice = false, bool startImage = false}) {
    setState(() {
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
            if (mounted) setState(() => _tabIndex = 2);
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
                            setState(() => _tabIndex = 2);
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
    final state = context.watch<AppState>();
    final tokens = context.storeTokens;

    if (state.requestedUserTab != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final target = state.consumeRequestedUserTab();
        if (target != null && mounted && _tabIndex != target) {
          setState(() => _tabIndex = target);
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
      ),
      const OrdersScreen(),
      const WishlistScreen(),
      ProfileSettingsScreen(onOpenSupport: _openSupport),
    ];

    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(
            child: FloatingAmbientBackdrop(subtle: true),
          ),
          _SmoothTabStack(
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
                  setState(() => _tabIndex = 2);
                }
              },
            ),
          ),

          // Floating Compare Pill when >= 1 item selected
          if ((_tabIndex == 0 || _tabIndex == 1) &&
              state.comparedProducts.isNotEmpty)
            const Positioned(
              left: 16,
              bottom: 94,
              child: FloatingCompareBar(),
            ),

          // Floating 24/7 AI Support & Bag Quick Pill (above bottom nav on Home/Search)
          if (_tabIndex == 0 || _tabIndex == 1)
            Positioned(
              right: 16,
              bottom: 92,
              child: Semantics(
                button: true,
                label: '24/7 AI & Live Support',
                child: Tooltip(
                  message: '24/7 AI & Live Support',
                  child: GestureDetector(
                    onTap: _openSupport,
                    child: GlassContainer(
                      padding: const EdgeInsets.all(11),
                      borderRadius: 18,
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

          // Floating Glassmorphic Bottom Navigation Bar
          Positioned(
            left: 14,
            right: 14,
            bottom: 12,
            child: SafeArea(
              child: GlassContainer(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                borderRadius: 24,
                enableBlur: true,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _NavItem(
                      icon: Icons.home_outlined,
                      activeIcon: Icons.home_rounded,
                      label: 'Home',
                      selected: _tabIndex == 0,
                      onTap: () => setState(() => _tabIndex = 0),
                    ),
                    _NavItem(
                      icon: Icons.search_rounded,
                      activeIcon: Icons.search_rounded,
                      label: 'Search',
                      selected: _tabIndex == 1,
                      onTap: () => setState(() {
                        _searchVoice = false;
                        _searchImage = false;
                        _tabIndex = 1;
                      }),
                    ),
                    _NavItem(
                      icon: Icons.local_shipping_outlined,
                      activeIcon: Icons.local_shipping_rounded,
                      label: 'Orders',
                      selected: _tabIndex == 2,
                      onTap: () => setState(() => _tabIndex = 2),
                    ),
                    _NavItem(
                      icon: Icons.favorite_border_rounded,
                      activeIcon: Icons.favorite_rounded,
                      label: 'Wishlist',
                      badgeCount: state.wishlistCount,
                      selected: _tabIndex == 3,
                      onTap: () => setState(() => _tabIndex = 3),
                    ),
                    _NavItem(
                      icon: Icons.person_outline_rounded,
                      activeIcon: Icons.person_rounded,
                      label: 'Profile',
                      selected: _tabIndex == 4,
                      onTap: () => setState(() => _tabIndex = 4),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SmoothTabStack extends StatefulWidget {
  const _SmoothTabStack({required this.index, required this.children});

  final int index;
  final List<Widget> children;

  @override
  State<_SmoothTabStack> createState() => _SmoothTabStackState();
}

class _SmoothTabStackState extends State<_SmoothTabStack>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 190),
      value: 1.0,
    );
    final curved = CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic);
    _fade = Tween<double>(begin: 0.65, end: 1.0).animate(curved);
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.015),
      end: Offset.zero,
    ).animate(curved);
  }

  @override
  void didUpdateWidget(covariant _SmoothTabStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index) {
      _ctrl.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(
        position: _slide,
        child: IndexedStack(
          index: widget.index,
          children: widget.children,
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badgeCount = 0,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    final tokens = context.storeTokens;
    final iconWidget = Icon(
      selected ? activeIcon : icon,
      size: 22,
      color: selected ? tokens.buyActionForeground : tokens.textMuted,
    );

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: EdgeInsets.symmetric(
          horizontal: selected ? 14 : 10,
          vertical: 8,
        ),
        decoration: BoxDecoration(
          color: selected ? tokens.buyActionColor : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedNumericBadge(
              count: badgeCount,
              badgeColor: const Color(0xFFEF4444),
              child: iconWidget,
            ),
            if (selected) ...[
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: tokens.buyActionForeground,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
