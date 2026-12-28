import 'package:flutter/material.dart';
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
    this.onGoToOrdersWithFilter,
  });

  final VoidCallback onGoToProducts;
  final VoidCallback onGoToOrders;
  final ValueChanged<String>? onGoToOrdersWithFilter;

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  _OverviewRange _range = _OverviewRange.sevenDays;

  void _openOrdersFiltered(String filter) {
    if (widget.onGoToOrdersWithFilter != null) {
      widget.onGoToOrdersWithFilter!(filter);
    } else {
      widget.onGoToOrders();
    }
  }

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

  Future<void> _openRevenueBreakdownSheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        minChildSize: 0.45,
        maxChildSize: 0.92,
        builder: (ctx, scrollController) => Consumer<AppState>(
          builder: (ctx, state, _) {
            final tokens = ctx.storeTokens;
            final orders = _filterByRange(state.orders)
              ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

            final paidOrders = orders
                .where((o) => o.status != OrderStatus.refunded)
                .toList();
            final refundedOrders = orders
                .where((o) => o.status == OrderStatus.refunded)
                .toList();

            final netRevenue = paidOrders.fold<double>(
              0,
              (sum, o) => sum + o.total,
            );
            final refundedTotal = refundedOrders.fold<double>(
              0,
              (sum, o) => sum + o.total,
            );
            final avgOrderValue = paidOrders.isEmpty
                ? 0.0
                : netRevenue / paidOrders.length;

            final catRev = <String, double>{};
            for (final o in paidOrders) {
              for (final item in o.items) {
                catRev.update(
                  item.product.category,
                  (v) => v + item.lineTotal,
                  ifAbsent: () => item.lineTotal,
                );
              }
            }
            final sortedCats = catRev.entries.toList()
              ..sort((a, b) => b.value.compareTo(a.value));
            final totalCatRev = sortedCats.fold<double>(
              0,
              (sum, e) => sum + e.value,
            );

            return ListView(
              controller: scrollController,
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Revenue Breakdown',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.surfaceSubtle,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: tokens.borderColor),
                      ),
                      child: Text(
                        _range.label,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 2.0,
                  children: [
                    _SheetMetricBox(
                      label: 'Net Revenue',
                      value: state.formatPrice(netRevenue),
                      accent: const Color(0xFF10B981),
                    ),
                    _SheetMetricBox(
                      label: 'Refunded (${refundedOrders.length})',
                      value: state.formatPrice(refundedTotal),
                      accent: const Color(0xFFEF4444),
                    ),
                    _SheetMetricBox(
                      label: 'Avg Order Value',
                      value: state.formatPrice(avgOrderValue),
                      accent: tokens.buyActionColor,
                    ),
                    _SheetMetricBox(
                      label: 'Paid Orders',
                      value: '${paidOrders.length} / ${orders.length}',
                      accent: tokens.secondaryAccent,
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                const Text(
                  'By Category',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 8),
                if (sortedCats.isEmpty)
                  Text(
                    'No non-refunded sales in this period yet.',
                    style: TextStyle(fontSize: 12.5, color: tokens.textMuted),
                  )
                else
                  ...sortedCats.map((entry) {
                    final share = totalCatRev <= 0
                        ? 0.0
                        : (entry.value / totalCatRev).clamp(0.0, 1.0);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  entry.key,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              Text(
                                '${state.formatPrice(entry.value)} (${(share * 100).round()}%)',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: share,
                              minHeight: 7,
                              backgroundColor: tokens.surfaceSubtle,
                              color: tokens.buyActionColor,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                const SizedBox(height: 14),
                const Text(
                  'Recent Orders in Range',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 6),
                if (orders.isEmpty)
                  Text(
                    'No orders recorded in this range.',
                    style: TextStyle(fontSize: 12.5, color: tokens.textMuted),
                  )
                else
                  ...orders.take(6).map(
                    (o) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      title: Text(
                        '${o.id} • ${o.userName}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        '${o.status.label} • ${o.items.length} item(s)',
                        style: TextStyle(fontSize: 11.5, color: tokens.textMuted),
                      ),
                      trailing: Text(
                        state.formatPrice(o.total),
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          color: o.status == OrderStatus.refunded
                              ? const Color(0xFFEF4444)
                              : tokens.textPrimary,
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 16),
                BuyPrimaryButton(
                  label: 'View All Orders',
                  icon: Icons.local_shipping_outlined,
                  onPressed: () {
                    Navigator.pop(ctx);
                    _openOrdersFiltered('All');
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _openStockHealthSheet(BuildContext context) async {
    final initialState = context.read<AppState>();
    final hasAttention = initialState.products.any(
      (p) => p.stock <= initialState.lowStockThreshold,
    );
    String stockFilter = hasAttention ? 'Attention' : 'All';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.75,
          minChildSize: 0.45,
          maxChildSize: 0.92,
          builder: (ctx, scrollController) => Consumer<AppState>(
            builder: (ctx, state, _) {
              final tokens = ctx.storeTokens;
              final threshold = state.lowStockThreshold;
              final outOfStock = state.products
                  .where((p) => p.stock <= 0)
                  .toList();
              final lowOnly = state.products
                  .where((p) => p.stock > 0 && p.stock <= threshold)
                  .toList();
              final healthy = state.products
                  .where((p) => p.stock > threshold)
                  .toList();

              final visible = switch (stockFilter) {
                'Out' => outOfStock,
                'Low' => lowOnly,
                'All' => state.products.toList()
                  ..sort((a, b) => a.stock.compareTo(b.stock)),
                _ => [...outOfStock, ...lowOnly]
                  ..sort((a, b) => a.stock.compareTo(b.stock)),
              };

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Catalog & Stock Health',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${state.products.length} items • ${state.totalStock} total units in stock',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: tokens.textMuted,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _SheetMetricBox(
                                label: 'Out of Stock',
                                value: '${outOfStock.length}',
                                accent: const Color(0xFFEF4444),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _SheetMetricBox(
                                label: 'Low (≤$threshold)',
                                value: '${lowOnly.length}',
                                accent: const Color(0xFFF59E0B),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _SheetMetricBox(
                                label: 'Healthy',
                                value: '${healthy.length}',
                                accent: const Color(0xFF10B981),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          height: 36,
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            children: [
                              ('Attention', 'Attention'),
                              ('Out', 'Out (${outOfStock.length})'),
                              ('Low', 'Low (${lowOnly.length})'),
                              ('All', 'All (${state.products.length})'),
                            ].map((entry) {
                              return Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: ChoiceChip(
                                  label: Text(entry.$2),
                                  selected: stockFilter == entry.$1,
                                  onSelected: (_) => setModalState(
                                    () => stockFilter = entry.$1,
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: visible.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(
                                state.products.isEmpty
                                    ? 'No products in your catalog yet.'
                                    : 'No items match this stock filter.',
                                style: TextStyle(color: tokens.textMuted),
                              ),
                            ),
                          )
                        : ListView.separated(
                            controller: scrollController,
                            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                            itemCount: visible.length,
                            separatorBuilder: (_, _) =>
                                const Divider(height: 1),
                            itemBuilder: (_, i) {
                              final p = visible[i];
                              final statusColor = p.stock <= 0
                                  ? const Color(0xFFEF4444)
                                  : p.stock <= threshold
                                      ? const Color(0xFFF59E0B)
                                      : const Color(0xFF10B981);
                              return ListTile(
                                contentPadding:
                                    const EdgeInsets.symmetric(vertical: 4),
                                leading: SizedBox(
                                  width: 44,
                                  height: 44,
                                  child: ProductVisual(
                                    product: p,
                                    borderRadius: 8,
                                  ),
                                ),
                                title: Text(
                                  p.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13.5,
                                  ),
                                ),
                                subtitle: Text(
                                  '${p.category} • ${p.stock} left',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: statusColor,
                                  ),
                                ),
                                trailing: ActionChip(
                                  avatar: const Icon(
                                    Icons.add_rounded,
                                    size: 16,
                                  ),
                                  label: const Text('+10'),
                                  onPressed: () =>
                                      state.quickAdjustStock(p.id, 10),
                                ),
                              );
                            },
                          ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                    child: BuyPrimaryButton(
                      label: 'Manage Full Catalog',
                      icon: Icons.inventory_2_outlined,
                      onPressed: () {
                        Navigator.pop(ctx);
                        widget.onGoToProducts();
                      },
                    ),
                  ),
                ],
              );
            },
          ),
        ),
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
              Builder(
                builder: (btnCtx) => IconButton(
                  tooltip: 'Toggle Light / Dark',
                  onPressed: () => ThemeRevealScope.toggleWithReveal(
                    originContext: btnCtx,
                    toggleTheme: () => state.toggleDarkMode(),
                  ),
                  icon: Icon(
                    state.isDarkMode
                        ? Icons.light_mode_rounded
                        : Icons.dark_mode_rounded,
                  ),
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
                    onTap: () => _openRevenueBreakdownSheet(context),
                  ),
                  _KpiCard(
                    title: 'Live Orders',
                    value: '${filteredOrders.length} ($activeOrders active)',
                    icon: Icons.local_shipping_outlined,
                    accent: tokens.buyActionColor,
                    onTap: () => _openOrdersFiltered('Active'),
                  ),
                  _KpiCard(
                    title: 'Catalog & Stock',
                    value:
                        '${state.products.length} items • ${state.totalStock} stock',
                    icon: Icons.inventory_2_outlined,
                    accent: tokens.secondaryAccent,
                    onTap: () => _openStockHealthSheet(context),
                  ),
                  _KpiCard(
                    title: 'Return Queue',
                    value: '$pendingReturns pending',
                    icon: Icons.assignment_return_outlined,
                    accent: const Color(0xFFF59E0B),
                    onTap: () => _openOrdersFiltered('Returns'),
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
                    const Expanded(
                      child: Text(
                        '7-Day Revenue Trend',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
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
                              Expanded(
                                child: Text(
                                  entry.key,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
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
    this.onTap,
  });

  final String title;
  final String? value;
  final Widget? valueWidget;
  final IconData icon;
  final Color accent;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.storeTokens;
    final radius = BorderRadius.circular(tokens.cardRadius);
    return ThemeSurfaceCard(
      padding: EdgeInsets.zero,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(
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
                    if (onTap != null)
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                        color: tokens.textMuted.withValues(alpha: 0.7),
                      ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: valueWidget ??
                          Text(
                            value ?? '',
                            maxLines: 1,
                            style: const TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                    ),
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11.5, color: tokens.textMuted),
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

class _SheetMetricBox extends StatelessWidget {
  const _SheetMetricBox({
    required this.label,
    required this.value,
    required this.accent,
  });

  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final tokens = context.storeTokens;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w900,
                color: tokens.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: tokens.textMuted,
            ),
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
