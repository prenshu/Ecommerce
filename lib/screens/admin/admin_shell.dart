import 'package:flutter/material.dart';

import '../../widgets/common_widgets.dart';
import '../../widgets/motion_kit.dart';
import '../shared/profile_settings_screen.dart';
import 'admin_dashboard_screen.dart';
import 'admin_growth_screen.dart';
import 'admin_marketplace_screen.dart';
import 'admin_orders_screen.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _tabIndex = 0;
  final List<int> _tabHistory = [];
  bool _exitDialogOpen = false;
  String _ordersFilter = 'All';
  int _ordersFilterRequestId = 0;

  void _selectTab(int target) {
    if (_tabIndex == target) return;
    setState(() {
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
    if (_tabHistory.isNotEmpty) {
      setState(() => _tabIndex = _tabHistory.removeLast());
      return;
    }
    if (_tabIndex != 0) {
      setState(() => _tabIndex = 0);
      return;
    }
    if (_exitDialogOpen) return;
    _exitDialogOpen = true;
    await showExitAppDialog(context);
    _exitDialogOpen = false;
  }

  void _goToOrders([String filter = 'All']) {
    setState(() {
      if (_tabIndex != 2) {
        _tabHistory.remove(2);
        _tabHistory.add(_tabIndex);
      }
      _ordersFilter = filter;
      _ordersFilterRequestId++;
      _tabIndex = 2;
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      AdminDashboardScreen(
        onGoToProducts: () => _selectTab(1),
        onGoToOrders: () => _goToOrders('All'),
        onGoToOrdersWithFilter: _goToOrders,
      ),
      const AdminMarketplaceScreen(),
      AdminOrdersScreen(
        requestedFilter: _ordersFilter,
        filterRequestId: _ordersFilterRequestId,
      ),
      const AdminGrowthScreen(),
      const ProfileSettingsScreen(),
    ];

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _handleBackPress();
      },
      child: Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(
            child: FloatingAmbientBackdrop(subtle: true),
          ),
          DirectionalTabStack(
            index: _tabIndex,
            children: pages,
          ),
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
                child: SlidingPillNavBar(
                  selectedIndex: _tabIndex,
                  onTap: _selectTab,
                  iconSize: 20,
                  labelFontSize: 10.5,
                  items: const [
                    NavPillItem(
                      icon: Icons.dashboard_outlined,
                      activeIcon: Icons.dashboard_rounded,
                      label: 'Home',
                    ),
                    NavPillItem(
                      icon: Icons.inventory_2_outlined,
                      activeIcon: Icons.inventory_2_rounded,
                      label: 'Items',
                    ),
                    NavPillItem(
                      icon: Icons.local_shipping_outlined,
                      activeIcon: Icons.local_shipping_rounded,
                      label: 'Orders',
                    ),
                    NavPillItem(
                      icon: Icons.campaign_outlined,
                      activeIcon: Icons.campaign_rounded,
                      label: 'Growth',
                    ),
                    NavPillItem(
                      icon: Icons.settings_outlined,
                      activeIcon: Icons.settings_rounded,
                      label: 'Settings',
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      ),
    );
  }
}
