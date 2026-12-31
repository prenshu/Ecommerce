import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../services/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/motion_kit.dart';
import 'admin_directory_screens.dart';

enum _AnalyticsRange { days7, days30, allTime }

extension _AnalyticsRangeX on _AnalyticsRange {
  String get label => switch (this) {
        _AnalyticsRange.days7 => '7 Days',
        _AnalyticsRange.days30 => '30 Days',
        _AnalyticsRange.allTime => 'All Time',
      };

  String get chartTitle => switch (this) {
        _AnalyticsRange.days7 => '7-Day Revenue Trend',
        _AnalyticsRange.days30 => '30-Day Revenue Trend (5-day buckets)',
        _AnalyticsRange.allTime => '6-Month Revenue Trend',
      };
}

enum _LeaderboardSort { gmv, commission, net, orders, aov }

extension _LeaderboardSortX on _LeaderboardSort {
  String get label => switch (this) {
        _LeaderboardSort.gmv => 'GMV',
        _LeaderboardSort.commission => 'Commission',
        _LeaderboardSort.net => 'Net Earnings',
        _LeaderboardSort.orders => 'Orders',
        _LeaderboardSort.aov => 'AOV',
      };
}

class _SellerPortfolioStats {
  const _SellerPortfolioStats({
    required this.sellerId,
    required this.shopName,
    required this.ownerName,
    required this.email,
    required this.status,
    required this.isDisabled,
    required this.grossSales,
    required this.adminCommission,
    required this.netEarnings,
    required this.validOrders,
    required this.deliveredOrders,
    required this.activeOrders,
    required this.refundedOrders,
    required this.aov,
    required this.effectiveFeeRate,
    required this.sharePercent,
    required this.trendPoints,
    required this.trendLabels,
    required this.hasAccountRecord,
  });

  final String sellerId;
  final String shopName;
  final String ownerName;
  final String email;
  final SellerApprovalStatus status;
  final bool isDisabled;
  final double grossSales;
  final double adminCommission;
  final double netEarnings;
  final int validOrders;
  final int deliveredOrders;
  final int activeOrders;
  final int refundedOrders;
  final double aov;
  final double effectiveFeeRate;
  final double sharePercent;
  final List<double> trendPoints;
  final List<String> trendLabels;
  final bool hasAccountRecord;

  double valueFor(_LeaderboardSort sort) => switch (sort) {
        _LeaderboardSort.gmv => grossSales,
        _LeaderboardSort.commission => adminCommission,
        _LeaderboardSort.net => netEarnings,
        _LeaderboardSort.orders => validOrders.toDouble(),
        _LeaderboardSort.aov => aov,
      };
}

class AdminSellerAnalyticsScreen extends StatefulWidget {
  const AdminSellerAnalyticsScreen({
    super.key,
    this.initialSellerId,
    this.initialTab = 0,
  });

  final String? initialSellerId;
  final int initialTab;

  @override
  State<AdminSellerAnalyticsScreen> createState() =>
      _AdminSellerAnalyticsScreenState();
}

class _AdminSellerAnalyticsScreenState extends State<AdminSellerAnalyticsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  _AnalyticsRange _range = _AnalyticsRange.days7;
  _LeaderboardSort _sort = _LeaderboardSort.gmv;
  String? _selectedSellerId;
  String? _compareLeftId;
  String? _compareRightId;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(
      length: 3,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 2),
    );
    _selectedSellerId = widget.initialSellerId;
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  bool _inRange(DateTime createdAt, DateTime today) {
    final d = DateTime(createdAt.year, createdAt.month, createdAt.day);
    final diff = today.difference(d).inDays;
    return switch (_range) {
      _AnalyticsRange.days7 => diff >= 0 && diff < 7,
      _AnalyticsRange.days30 => diff >= 0 && diff < 30,
      _AnalyticsRange.allTime => true,
    };
  }

  (List<double>, List<String>) _buildTrendSeries(
    List<SellerOrderModel> validOrders,
    DateTime today,
  ) {
    switch (_range) {
      case _AnalyticsRange.days7:
        final points = List<double>.filled(7, 0.0);
        for (final o in validOrders) {
          final d = DateTime(o.createdAt.year, o.createdAt.month, o.createdAt.day);
          final diff = today.difference(d).inDays;
          if (diff >= 0 && diff < 7) {
            points[6 - diff] += o.grossAmount;
          }
        }
        return (
          points,
          const ['D-6', 'D-5', 'D-4', 'D-3', 'D-2', 'Yest', 'Today'],
        );
      case _AnalyticsRange.days30:
        final points = List<double>.filled(6, 0.0);
        for (final o in validOrders) {
          final d = DateTime(o.createdAt.year, o.createdAt.month, o.createdAt.day);
          final diff = today.difference(d).inDays;
          if (diff >= 0 && diff < 30) {
            final bucket = (diff ~/ 5).clamp(0, 5);
            points[5 - bucket] += o.grossAmount;
          }
        }
        return (
          points,
          const ['25-29d', '20-24d', '15-19d', '10-14d', '5-9d', 'Last 5d'],
        );
      case _AnalyticsRange.allTime:
        final points = List<double>.filled(6, 0.0);
        final labels = <String>[];
        const months = [
          'Jan',
          'Feb',
          'Mar',
          'Apr',
          'May',
          'Jun',
          'Jul',
          'Aug',
          'Sep',
          'Oct',
          'Nov',
          'Dec',
        ];
        final curMonthIdx = today.year * 12 + (today.month - 1);
        for (var i = 5; i >= 0; i--) {
          final m = DateTime(today.year, today.month - i, 1);
          labels.add(months[m.month - 1]);
        }
        for (final o in validOrders) {
          final mIdx = o.createdAt.year * 12 + (o.createdAt.month - 1);
          final diff = curMonthIdx - mIdx;
          if (diff >= 0 && diff < 6) {
            points[5 - diff] += o.grossAmount;
          }
        }
        return (points, labels);
    }
  }

  List<_SellerPortfolioStats> _computeStats(AppState state) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final ordersBySeller = <String, List<SellerOrderModel>>{};
    for (final o in state.sellerOrders) {
      if (!_inRange(o.createdAt, today)) continue;
      ordersBySeller.putIfAbsent(o.sellerId, () => []).add(o);
    }

    final sellerById = <String, AppUser>{
      for (final s in state.allSellers) s.uid: s,
    };
    final allIds = <String>{
      ...sellerById.keys,
      ...ordersBySeller.keys,
    };

    double platformGmv = 0.0;
    for (final list in ordersBySeller.values) {
      for (final o in list) {
        if (o.status != OrderStatus.refunded) {
          platformGmv += o.grossAmount;
        }
      }
    }

    final results = <_SellerPortfolioStats>[];
    for (final id in allIds) {
      final account = sellerById[id];
      final list = ordersBySeller[id] ?? const <SellerOrderModel>[];
      final valid = list.where((o) => o.status != OrderStatus.refunded).toList();
      final gross = valid.fold<double>(0.0, (s, o) => s + o.grossAmount);
      final commission =
          valid.fold<double>(0.0, (s, o) => s + o.commissionAmount);
      final net = valid.fold<double>(0.0, (s, o) => s + o.sellerNetAmount);
      final delivered =
          valid.where((o) => o.status == OrderStatus.delivered).length;
      final active =
          valid.where((o) => o.status != OrderStatus.delivered).length;
      final refunded =
          list.where((o) => o.status == OrderStatus.refunded).length;
      final aov = valid.isNotEmpty ? gross / valid.length : 0.0;
      final effRate = gross > 0 ? (commission / gross) * 100.0 : 0.0;
      final share = platformGmv > 0 ? (gross / platformGmv) * 100.0 : 0.0;
      final (points, labels) = _buildTrendSeries(valid, today);

      final fallbackName = list.isNotEmpty ? list.first.sellerName : id;
      final shopName = account != null && account.shopName.trim().isNotEmpty
          ? account.shopName.trim()
          : (account?.name.trim().isNotEmpty == true
              ? account!.name.trim()
              : fallbackName);

      results.add(
        _SellerPortfolioStats(
          sellerId: id,
          shopName: shopName,
          ownerName: account?.name ?? fallbackName,
          email: account?.email ?? '',
          status: account?.sellerStatus ?? SellerApprovalStatus.approved,
          isDisabled: account?.isDisabled ?? false,
          grossSales: gross,
          adminCommission: commission,
          netEarnings: net,
          validOrders: valid.length,
          deliveredOrders: delivered,
          activeOrders: active,
          refundedOrders: refunded,
          aov: aov,
          effectiveFeeRate: effRate,
          sharePercent: share,
          trendPoints: points,
          trendLabels: labels,
          hasAccountRecord: account != null,
        ),
      );
    }

    results.sort((a, b) {
      final cmp = b.valueFor(_sort).compareTo(a.valueFor(_sort));
      if (cmp != 0) return cmp;
      return a.shopName.toLowerCase().compareTo(b.shopName.toLowerCase());
    });
    return results;
  }

  void _syncSelections(List<_SellerPortfolioStats> stats) {
    if (stats.isEmpty) return;
    if (_selectedSellerId == null ||
        !stats.any((s) => s.sellerId == _selectedSellerId)) {
      _selectedSellerId = stats.first.sellerId;
    }
    if (_compareLeftId == null ||
        !stats.any((s) => s.sellerId == _compareLeftId)) {
      _compareLeftId = stats.first.sellerId;
    }
    if (_compareRightId == null ||
        !stats.any((s) => s.sellerId == _compareRightId) ||
        (_compareRightId == _compareLeftId && stats.length > 1)) {
      _compareRightId =
          stats.length > 1 ? stats[1].sellerId : stats.first.sellerId;
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final tokens = context.storeTokens;
    final stats = _computeStats(state);
    _syncSelections(stats);

    final totalGmv = stats.fold<double>(0.0, (s, e) => s + e.grossSales);
    final totalComm = stats.fold<double>(0.0, (s, e) => s + e.adminCommission);
    final totalNet = stats.fold<double>(0.0, (s, e) => s + e.netEarnings);
    final totalOrders = stats.fold<int>(0, (s, e) => s + e.validOrders);
    final avgAov = totalOrders > 0 ? totalGmv / totalOrders : 0.0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Seller Portfolio Analytics'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(46),
          child: TabBar(
            controller: _tabs,
            tabs: const [
              Tab(text: 'Leaderboard'),
              Tab(text: 'Portfolio'),
              Tab(text: 'Compare'),
            ],
          ),
        ),
      ),
      body: Stack(
        children: [
          const Positioned.fill(
            child: FloatingAmbientBackdrop(subtle: true),
          ),
          Column(
            children: [
              // Date range segmented bar + platform totals strip
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: tokens.surfaceCard,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: tokens.borderColor, width: 1),
                      ),
                      child: Row(
                        children: _AnalyticsRange.values.map((r) {
                          final selected = _range == r;
                          return Expanded(
                            child: LiquidTouchSurface(
                              mode: LiquidTouchMode.pill,
                              borderRadius: 10,
                              enableHaptic: false,
                              onTap: () => setState(() => _range = r),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 8),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? tokens.textPrimary
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  r.label,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: selected
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                    color: selected
                                        ? tokens.surfaceCard
                                        : tokens.textMuted,
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _MiniMetricTile(
                            label: 'Total GMV',
                            value: state.formatPrice(totalGmv),
                            accent: tokens.buyActionColor,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _MiniMetricTile(
                            label: 'Commission',
                            value: state.formatPrice(totalComm),
                            accent: const Color(0xFF10B981),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _MiniMetricTile(
                            label: 'Seller Net',
                            value: state.formatPrice(totalNet),
                            accent: tokens.secondaryAccent,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _MiniMetricTile(
                            label: 'Avg AOV',
                            value: state.formatPrice(avgAov),
                            accent: const Color(0xFF6366F1),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Expanded(
                child: stats.isEmpty
                    ? Center(
                        child: Text(
                          'No sellers or seller orders yet.',
                          style: TextStyle(color: tokens.textMuted),
                        ),
                      )
                    : TabBarView(
                        controller: _tabs,
                        children: [
                          _buildLeaderboardTab(state, tokens, stats),
                          _buildPortfolioTab(state, tokens, stats),
                          _buildCompareTab(state, tokens, stats),
                        ],
                      ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLeaderboardTab(
    AppState state,
    StoreThemeTokens tokens,
    List<_SellerPortfolioStats> stats,
  ) {
    final topVal = stats.fold<double>(
      0.0,
      (m, e) => math.max(m, e.valueFor(_sort)),
    );

    return Column(
      children: [
        SizedBox(
          height: 44,
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            scrollDirection: Axis.horizontal,
            children: _LeaderboardSort.values.map((sortOpt) {
              final selected = _sort == sortOpt;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(
                    sortOpt.label,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: selected
                          ? tokens.buyActionForeground
                          : tokens.textPrimary,
                    ),
                  ),
                  selected: selected,
                  selectedColor: tokens.buyActionColor,
                  onSelected: (_) => setState(() => _sort = sortOpt),
                ),
              );
            }).toList(),
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
            itemCount: stats.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (_, i) {
              final s = stats[i];
              final ratio =
                  topVal > 0 ? (s.valueFor(_sort) / topVal).clamp(0.05, 1.0) : 0.0;
              final rankColor = switch (i) {
                0 => const Color(0xFFF59E0B),
                1 => const Color(0xFF94A3B8),
                2 => const Color(0xFFD97706),
                _ => tokens.textMuted,
              };

              return ThemeSurfaceCard(
                padding: const EdgeInsets.all(14),
                onTap: () {
                  setState(() => _selectedSellerId = s.sellerId);
                  _tabs.animateTo(1);
                },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: rankColor.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '#${i + 1}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              color: rankColor,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.shopName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 14.5,
                                ),
                              ),
                              Text(
                                '${s.validOrders} orders • ${s.sharePercent.toStringAsFixed(1)}% GMV share',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: tokens.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          _sort == _LeaderboardSort.orders
                              ? '${s.validOrders}'
                              : state.formatPrice(s.valueFor(_sort)),
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            color: tokens.buyActionColor,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: ratio,
                        minHeight: 6,
                        backgroundColor: tokens.surfaceSubtle,
                        color: i == 0
                            ? const Color(0xFF10B981)
                            : tokens.buyActionColor,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _InlineKV(
                            label: 'GMV',
                            value: state.formatPrice(s.grossSales),
                          ),
                        ),
                        Expanded(
                          child: _InlineKV(
                            label: 'Commission',
                            value: state.formatPrice(s.adminCommission),
                          ),
                        ),
                        Expanded(
                          child: _InlineKV(
                            label: 'Net',
                            value: state.formatPrice(s.netEarnings),
                          ),
                        ),
                        Expanded(
                          child: _InlineKV(
                            label: 'AOV',
                            value: state.formatPrice(s.aov),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildPortfolioTab(
    AppState state,
    StoreThemeTokens tokens,
    List<_SellerPortfolioStats> stats,
  ) {
    final selected = stats.firstWhere(
      (s) => s.sellerId == _selectedSellerId,
      orElse: () => stats.first,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        // Seller Picker Dropdown
        ThemeSurfaceCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              value: selected.sellerId,
              items: stats
                  .map(
                    (s) => DropdownMenuItem(
                      value: s.sellerId,
                      child: Text(
                        '${s.shopName} (${state.formatPrice(s.grossSales)})',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _selectedSellerId = v);
              },
            ),
          ),
        ),
        const SizedBox(height: 12),

        // 4 Core Portfolio KPI Cards
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 1.75,
          children: [
            _PortfolioKpiCard(
              label: 'Gross Sales (GMV)',
              value: state.formatPrice(selected.grossSales),
              subtitle: '${selected.sharePercent.toStringAsFixed(1)}% of store',
              accent: tokens.buyActionColor,
              icon: Icons.payments_outlined,
            ),
            _PortfolioKpiCard(
              label: 'Admin Commission',
              value: state.formatPrice(selected.adminCommission),
              subtitle: '${selected.effectiveFeeRate.toStringAsFixed(1)}% eff. fee',
              accent: const Color(0xFF10B981),
              icon: Icons.percent_rounded,
            ),
            _PortfolioKpiCard(
              label: 'Seller Net Earnings',
              value: state.formatPrice(selected.netEarnings),
              subtitle: '${selected.validOrders} valid orders',
              accent: tokens.secondaryAccent,
              icon: Icons.account_balance_wallet_outlined,
            ),
            _PortfolioKpiCard(
              label: 'Avg Order Value',
              value: state.formatPrice(selected.aov),
              subtitle:
                  '${selected.deliveredOrders} delivered • ${selected.activeOrders} active',
              accent: const Color(0xFF6366F1),
              icon: Icons.shopping_bag_outlined,
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Revenue Trend Chart
        ThemeSurfaceCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      _range.chartTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  Text(
                    state.formatPrice(selected.grossSales),
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      color: tokens.buyActionColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 170,
                child: AnimatedRevenueChart(
                  points: selected.trendPoints,
                  labels: selected.trendLabels,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Order Breakdown Summary + Quick Jump to Seller Details
        ThemeSurfaceCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Order Snapshot',
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14.5),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _MiniMetricTile(
                      label: 'Delivered',
                      value: '${selected.deliveredOrders}',
                      accent: const Color(0xFF10B981),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _MiniMetricTile(
                      label: 'Active',
                      value: '${selected.activeOrders}',
                      accent: tokens.buyActionColor,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _MiniMetricTile(
                      label: 'Refunded',
                      value: '${selected.refundedOrders}',
                      accent: const Color(0xFFEF4444),
                    ),
                  ),
                ],
              ),
              if (selected.hasAccountRecord) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MotionRoute.slideFade(
                        AdminSellerDetailScreen(sellerUid: selected.sellerId),
                      ),
                    ),
                    icon: const Icon(Icons.storefront_outlined, size: 18),
                    label: Text('Open ${selected.shopName} Profile'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCompareTab(
    AppState state,
    StoreThemeTokens tokens,
    List<_SellerPortfolioStats> stats,
  ) {
    if (stats.length < 2) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Need at least 2 sellers to compare side-by-side.',
            textAlign: TextAlign.center,
            style: TextStyle(color: tokens.textMuted),
          ),
        ),
      );
    }

    final left = stats.firstWhere(
      (s) => s.sellerId == _compareLeftId,
      orElse: () => stats[0],
    );
    final right = stats.firstWhere(
      (s) => s.sellerId == _compareRightId,
      orElse: () => stats[1],
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        Row(
          children: [
            Expanded(
              child: _SellerDropdownBox(
                label: 'Seller A',
                accent: tokens.buyActionColor,
                value: left.sellerId,
                stats: stats,
                onChanged: (v) {
                  if (v != null) setState(() => _compareLeftId = v);
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _SellerDropdownBox(
                label: 'Seller B',
                accent: const Color(0xFF6366F1),
                value: right.sellerId,
                stats: stats,
                onChanged: (v) {
                  if (v != null) setState(() => _compareRightId = v);
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        ThemeSurfaceCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              _CompareBarRow(
                metric: 'Gross Sales (GMV)',
                leftLabel: state.formatPrice(left.grossSales),
                rightLabel: state.formatPrice(right.grossSales),
                leftVal: left.grossSales,
                rightVal: right.grossSales,
                leftColor: tokens.buyActionColor,
                rightColor: const Color(0xFF6366F1),
              ),
              const Divider(height: 20),
              _CompareBarRow(
                metric: 'Admin Commission',
                leftLabel: state.formatPrice(left.adminCommission),
                rightLabel: state.formatPrice(right.adminCommission),
                leftVal: left.adminCommission,
                rightVal: right.adminCommission,
                leftColor: tokens.buyActionColor,
                rightColor: const Color(0xFF6366F1),
              ),
              const Divider(height: 20),
              _CompareBarRow(
                metric: 'Seller Net Earnings',
                leftLabel: state.formatPrice(left.netEarnings),
                rightLabel: state.formatPrice(right.netEarnings),
                leftVal: left.netEarnings,
                rightVal: right.netEarnings,
                leftColor: tokens.buyActionColor,
                rightColor: const Color(0xFF6366F1),
              ),
              const Divider(height: 20),
              _CompareBarRow(
                metric: 'Average Order Value (AOV)',
                leftLabel: state.formatPrice(left.aov),
                rightLabel: state.formatPrice(right.aov),
                leftVal: left.aov,
                rightVal: right.aov,
                leftColor: tokens.buyActionColor,
                rightColor: const Color(0xFF6366F1),
              ),
              const Divider(height: 20),
              _CompareBarRow(
                metric: 'Orders (Non-Refunded)',
                leftLabel: '${left.validOrders}',
                rightLabel: '${right.validOrders}',
                leftVal: left.validOrders.toDouble(),
                rightVal: right.validOrders.toDouble(),
                leftColor: tokens.buyActionColor,
                rightColor: const Color(0xFF6366F1),
              ),
              const Divider(height: 20),
              _CompareBarRow(
                metric: 'GMV Share %',
                leftLabel: '${left.sharePercent.toStringAsFixed(1)}%',
                rightLabel: '${right.sharePercent.toStringAsFixed(1)}%',
                leftVal: left.sharePercent,
                rightVal: right.sharePercent,
                leftColor: tokens.buyActionColor,
                rightColor: const Color(0xFF6366F1),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Trend charts for both sellers
        ThemeSurfaceCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${left.shopName} • ${_range.chartTitle}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w900,
                  color: tokens.buyActionColor,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 135,
                child: AnimatedRevenueChart(
                  points: left.trendPoints,
                  labels: left.trendLabels,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        ThemeSurfaceCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${right.shopName} • ${_range.chartTitle}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF6366F1),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 135,
                child: AnimatedRevenueChart(
                  points: right.trendPoints,
                  labels: right.trendLabels,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MiniMetricTile extends StatelessWidget {
  const _MiniMetricTile({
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w900,
              color: accent,
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: tokens.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _InlineKV extends StatelessWidget {
  const _InlineKV({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final tokens = context.storeTokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: tokens.textMuted,
          ),
        ),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
        ),
      ],
    );
  }
}

class _PortfolioKpiCard extends StatelessWidget {
  const _PortfolioKpiCard({
    required this.label,
    required this.value,
    required this.subtitle,
    required this.accent,
    required this.icon,
  });

  final String label;
  final String value;
  final String subtitle;
  final Color accent;
  final IconData icon;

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
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 15, color: accent),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: tokens.textMuted,
                  ),
                ),
              ),
            ],
          ),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
          ),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: accent,
            ),
          ),
        ],
      ),
    );
  }
}

class _SellerDropdownBox extends StatelessWidget {
  const _SellerDropdownBox({
    required this.label,
    required this.accent,
    required this.value,
    required this.stats,
    required this.onChanged,
  });

  final String label;
  final Color accent;
  final String value;
  final List<_SellerPortfolioStats> stats;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return ThemeSurfaceCard(
      padding: const EdgeInsets.fromLTRB(10, 6, 8, 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              color: accent,
            ),
          ),
          DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              value: value,
              items: stats
                  .map(
                    (s) => DropdownMenuItem(
                      value: s.sellerId,
                      child: Text(
                        s.shopName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  )
                  .toList(),
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }
}

class _CompareBarRow extends StatelessWidget {
  const _CompareBarRow({
    required this.metric,
    required this.leftLabel,
    required this.rightLabel,
    required this.leftVal,
    required this.rightVal,
    required this.leftColor,
    required this.rightColor,
  });

  final String metric;
  final String leftLabel;
  final String rightLabel;
  final double leftVal;
  final double rightVal;
  final Color leftColor;
  final Color rightColor;

  @override
  Widget build(BuildContext context) {
    final tokens = context.storeTokens;
    final maxV = math.max(leftVal, rightVal);
    final lRatio = maxV > 0 ? (leftVal / maxV).clamp(0.04, 1.0) : 0.0;
    final rRatio = maxV > 0 ? (rightVal / maxV).clamp(0.04, 1.0) : 0.0;
    final leftWins = leftVal > rightVal;
    final rightWins = rightVal > leftVal;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          metric,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: tokens.textMuted,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: Text(
                leftLabel,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: leftWins ? FontWeight.w900 : FontWeight.w700,
                  color: leftWins ? leftColor : tokens.textPrimary,
                ),
              ),
            ),
            Text(
              rightLabel,
              style: TextStyle(
                fontSize: 13,
                fontWeight: rightWins ? FontWeight.w900 : FontWeight.w700,
                color: rightWins ? rightColor : tokens.textPrimary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        Row(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(5),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: FractionallySizedBox(
                    widthFactor: lRatio == 0 ? 0.01 : lRatio,
                    child: Container(height: 7, color: leftColor),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(5),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: rRatio == 0 ? 0.01 : rRatio,
                    child: Container(height: 7, color: rightColor),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
