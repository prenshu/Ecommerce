import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/motion_kit.dart';
import '../shared/profile_settings_screen.dart';
import 'admin_dashboard_screen.dart';
import 'admin_growth_screen.dart';
import 'admin_orders_screen.dart';
import 'admin_products_screen.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _tabIndex = 0;
  String _ordersFilter = 'All';
  int _ordersFilterRequestId = 0;

  void _goToOrders([String filter = 'All']) {
    setState(() {
      _ordersFilter = filter;
      _ordersFilterRequestId++;
      _tabIndex = 2;
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.storeTokens;

    final pages = [
      AdminDashboardScreen(
        onGoToProducts: () => setState(() => _tabIndex = 1),
        onGoToOrders: () => _goToOrders('All'),
        onGoToOrdersWithFilter: _goToOrders,
      ),
      const AdminProductsScreen(),
      AdminOrdersScreen(
        requestedFilter: _ordersFilter,
        filterRequestId: _ordersFilterRequestId,
      ),
      const AdminGrowthScreen(),
      const ProfileSettingsScreen(),
    ];

    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(
            child: FloatingAmbientBackdrop(subtle: true),
          ),
          IndexedStack(index: _tabIndex, children: pages),
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: PushNotificationOverlay(),
          ),
          Positioned(
            left: 14,
            right: 14,
            bottom: 12,
            child: SafeArea(
              child: GlassContainer(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                borderRadius: 24,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _AdminNavItem(
                      icon: Icons.dashboard_outlined,
                      activeIcon: Icons.dashboard_rounded,
                      label: 'Home',
                      selected: _tabIndex == 0,
                      onTap: () => setState(() => _tabIndex = 0),
                      tokens: tokens,
                    ),
                    _AdminNavItem(
                      icon: Icons.inventory_2_outlined,
                      activeIcon: Icons.inventory_2_rounded,
                      label: 'Items',
                      selected: _tabIndex == 1,
                      onTap: () => setState(() => _tabIndex = 1),
                      tokens: tokens,
                    ),
                    _AdminNavItem(
                      icon: Icons.local_shipping_outlined,
                      activeIcon: Icons.local_shipping_rounded,
                      label: 'Orders',
                      selected: _tabIndex == 2,
                      onTap: () => setState(() => _tabIndex = 2),
                      tokens: tokens,
                    ),
                    _AdminNavItem(
                      icon: Icons.campaign_outlined,
                      activeIcon: Icons.campaign_rounded,
                      label: 'Growth',
                      selected: _tabIndex == 3,
                      onTap: () => setState(() => _tabIndex = 3),
                      tokens: tokens,
                    ),
                    _AdminNavItem(
                      icon: Icons.settings_outlined,
                      activeIcon: Icons.settings_rounded,
                      label: 'Settings',
                      selected: _tabIndex == 4,
                      onTap: () => setState(() => _tabIndex = 4),
                      tokens: tokens,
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

class _AdminNavItem extends StatelessWidget {
  const _AdminNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.onTap,
    required this.tokens,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final StoreThemeTokens tokens;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: EdgeInsets.symmetric(
          horizontal: selected ? 12 : 9,
          vertical: 8,
        ),
        decoration: BoxDecoration(
          color: selected ? tokens.buyActionColor : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              selected ? activeIcon : icon,
              size: 20,
              color: selected ? tokens.buyActionForeground : tokens.textMuted,
            ),
            if (selected) ...[
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11.5,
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
