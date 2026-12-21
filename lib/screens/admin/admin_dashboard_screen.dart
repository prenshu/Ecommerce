import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../services/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/motion_kit.dart';

enum _OverviewRange { today, sevenDays, thirtyDays, allTime }

extension _OverviewRangeX on _OverviewRange {
  String get label {
    switch (this) {
      case _OverviewRange.today:
        return 'Today';
      case _OverviewRange.sevenDays:
        return '7 Days';
      case _OverviewRange.thirtyDays:
        return '30 Days';
      case _OverviewRange.allTime:
        return 'All Time';
    }
  }
}

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({
    super.key,
    required this.onGoToProducts,
    required this.onGoToOrders,
  });

  final VoidCallback onGoToProducts;
  final VoidCallback onGoToOrders;

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  _OverviewRange _range = _OverviewRange.sevenDays;

  List<OrderModel> _filterByRange(List<OrderModel> all) {
    final now = DateTime.now();
    return all.where((o) {
      switch (_range) {
        case _OverviewRange.today:
          return o.createdAt.year == now.year &&
              o.createdAt.month == now.month &&
              o.createdAt.day == now.day;
        case _OverviewRange.sevenDays:
          return now.difference(o.createdAt).inDays < 7;
        case _OverviewRange.thirtyDays:
          return now.difference(o.createdAt).inDays < 30;
        case _OverviewRange.allTime:
          return true;
      }
    }).toList();
  }

  void _openCsvExport(BuildContext context, AppState state) {
    String selectedType = 'Orders';
    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final csv = selectedType == 'Orders'
              ? state.generateOrdersCsv()
              : state.generateInventoryCsv();
          return AlertDialog(
            title: const Text('Export Store Report (CSV)'),
            content: SizedBox(
              width: 420,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 8,
                    children: ['Orders', 'Inventory']
                        .map(
                          (t) => ChoiceChip(
                            label: Text('$t CSV'),
                            selected: selectedType == t,
                            onSelected: (_) =>
                                setModalState(() => selectedType = t),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    height: 180,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: context.storeTokens.surfaceSubtle,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: SingleChildScrollView(
                      child: SelectableText(
                        csv,
                        style: const TextStyle(
                          fontSize: 11,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Close'),
              ),
              ElevatedButton.icon(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: csv));
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('$selectedType CSV copied!')),
                  );
                },
                icon: const Icon(Icons.copy_rounded, size: 17),
                label: const Text('Copy CSV'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final tokens = context.storeTokens;

    final filteredOrders = _filterByRange(state.orders);
    final totalRevenue = filteredOrders.fold<double>(
      0,
      (sum, o) => o.status == OrderStatus.refunded ? sum : sum + o.total,
    );
    final activeOrders = filteredOrders
        .where(
          (o) =>
              o.status != OrderStatus.delivered &&
              o.status != OrderStatus.refunded,
        )
        .length;
    final pendingReturns = filteredOrders
        .where((o) => o.status == OrderStatus.returnRequested)
        .length;
    final lowStock = state.products
        .where((p) => p.stock <= state.lowStockThreshold)
        .toList();

    final categoryRevenue = <String, double>{};
    for (final order in filteredOrders) {
      if (order.status == OrderStatus.refunded) continue;
      for (final item in order.items) {
        categoryRevenue.update(
          item.product.category,
          (v) => v + item.lineTotal,
          ifAbsent: () => item.lineTotal,
        );
      }
    }

    final maxCatRev = categoryRevenue.values.fold<double>(
      1,
      (a, b) => a > b ? a : b,
    );

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
        children: [
          Row(
            children: [
              const SnapMartLogo(size: 42),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${state.storeName} Admin Studio',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: tokens.secondaryAccent,
                      ),
                    ),
                    Text(
                      'Store Overview',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: tokens.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Export CSV Report',
                onPressed: () => _openCsvExport(context, state),
                icon: const Icon(Icons.download_rounded),
              ),
              IconButton(
                tooltip: 'Toggle Light / Dark',
                onPressed: () => state.toggleDarkMode(),
                icon: Icon(
                  state.isDarkMode
                      ? Icons.light_mode_rounded
                      : Icons.dark_mode_rounded,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Dynamic Date-Range Filter Chips
          SizedBox(
            height: 38,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: _OverviewRange.values
                  .map(
                    (r) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(r.label),
                        selected: _range == r,
                        onSelected: (_) => setState(() => _range = r),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          const SizedBox(height: 12),

          // KPI Grid
          LayoutBuilder(
            builder: (context, c) {
              final cols = c.maxWidth > 720 ? 4 : 2;
              return GridView.count(
                crossAxisCount: cols,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.45,
                children: [
                  _KpiCard(
                    title: 'Gross Revenue',
                    valueWidget: AnimatedNumberText(
                      value: totalRevenue,
                      formatter: (v) => state.formatPrice(v),
                      style: const TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    icon: Icons.payments_outlined,
                    accent: const Color(0xFF10B981),
                  ),
                  _KpiCard(
                    title: 'Live Orders',
                    value: '${filteredOrders.length} ($activeOrders active)',
                    icon: Icons.local_shipping_outlined,
                    accent: tokens.buyActionColor,
                  ),
                  _KpiCard(
                    title: 'Catalog & Stock',
                    value:
                        '${state.products.length} items • ${state.totalStock} stock',
                    icon: Icons.inventory_2_outlined,
                    accent: tokens.secondaryAccent,
                  ),
                  _KpiCard(
                    title: 'Return Queue',
                    value: '$pendingReturns pending',
                    icon: Icons.assignment_return_outlined,
                    accent: const Color(0xFFF59E0B),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 16),

          // Quick Actions
          Row(
            children: [
              const SnapMartLogo(size: 42),
              const SizedBox(width: 12),
              Expanded(
                child: BuyPrimaryButton(
                  label: 'Add / Manage Items',
                  icon: Icons.add_box_outlined,
                  onPressed: widget.onGoToProducts,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: widget.onGoToOrders,
                  icon: const Icon(Icons.track_changes_rounded),
                  label: const Text('Track & Dispatch'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Animated Revenue Curve
          ThemeSurfaceCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      '7-Day Revenue Trend',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      state.formatPrice(totalRevenue),
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        color: tokens.buyActionColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                AnimatedRevenueChart(
                  points: _build7DayRevenueSeries(filteredOrders),
                  labels: const [
                    'D-6',
                    'D-5',
                    'D-4',
                    'D-3',
                    'D-2',
                    'Yest',
                    'Today',
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Animated Category Performance Bars
          ThemeSurfaceCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Category Sales Velocity',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 12),
                if (categoryRevenue.isEmpty)
                  Text(
                    '${state.formatPrice(0)} total • Sales velocity will appear once shoppers place orders.',
                    style: TextStyle(fontSize: 12.5, color: tokens.textMuted),
                  )
                else
                  ...categoryRevenue.entries.map((entry) {
                    final pct = (entry.value / maxCatRev).clamp(0.08, 1.0);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                entry.key,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12.5,
                                ),
                              ),
                              Text(
                                state.formatPrice(entry.value),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          TweenAnimationBuilder<double>(
                            tween: Tween(begin: 0, end: pct),
                            duration: const Duration(milliseconds: 600),
                            curve: Curves.easeOutCubic,
                            builder: (_, v, _) => ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: v,
                                minHeight: 8,
                                backgroundColor: tokens.surfaceSubtle,
                                color: tokens.buyActionColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Dynamic Low Stock Alerts with 1-Tap Restock
          ThemeSurfaceCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Low Stock Watch (≤${state.lowStockThreshold}) • ${lowStock.length}',
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (state.products.isEmpty)
                  Text(
                    'No products in inventory yet (0 items • 0 stock).',
                    style: TextStyle(fontSize: 12.5, color: tokens.textMuted),
                  )
                else if (lowStock.isEmpty)
                  const Text('All products are above your low-stock threshold.')
                else
                  ...lowStock.map(
                    (p) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: SizedBox(
                        width: 44,
                        height: 44,
                        child: ProductVisual(product: p, borderRadius: 8),
                      ),
                      title: Text(
                        p.name,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text('${p.brand} • ${p.stock} left'),
                      trailing: ActionChip(
                        avatar: const Icon(Icons.add_rounded, size: 16),
                        label: const Text('+10 Stock'),
                        onPressed: () => state.quickAdjustStock(p.id, 10),
                      ),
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

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.title,
    this.value,
    this.valueWidget,
    required this.icon,
    required this.accent,
  });

  final String title;
  final String? value;
  final Widget? valueWidget;
  final IconData icon;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final tokens = context.storeTokens;
    return ThemeSurfaceCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 18, color: accent),
              ),
              const Spacer(),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              valueWidget ??
                  Text(
                    value ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
              Text(
                title,
                style: TextStyle(fontSize: 11.5, color: tokens.textMuted),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

List<double> _build7DayRevenueSeries(List<OrderModel> orders) {
  final series = List<double>.filled(7, 0.0);
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  for (final order in orders) {
    if (order.status == OrderStatus.refunded) continue;
    final day = DateTime(
      order.createdAt.year,
      order.createdAt.month,
      order.createdAt.day,
    );
    final diff = today.difference(day).inDays;
    if (diff >= 0 && diff < 7) {
      series[6 - diff] += order.total;
    }
  }
  return series;
}
