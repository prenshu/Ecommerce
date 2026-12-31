import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../services/app_state.dart';
import '../../services/validators.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/motion_kit.dart';
import 'admin_seller_analytics_screen.dart';

Future<String?> _promptAdminRejectReason(
  BuildContext context,
  String title,
) async {
  final ctrl = TextEditingController();
  final key = GlobalKey<FormState>();
  final res = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Form(
        key: key,
        child: TextFormField(
          controller: ctrl,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Reason for rejection',
            hintText: 'e.g. Missing business info or invalid listing',
          ),
          validator: (v) => Validators.requiredField(v, 'Reason'),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFEF4444),
            foregroundColor: Colors.white,
          ),
          onPressed: () {
            if (!(key.currentState?.validate() ?? false)) return;
            Navigator.pop(ctx, ctrl.text.trim());
          },
          child: const Text('Reject'),
        ),
      ],
    ),
  ).whenComplete(ctrl.dispose);
  return res;
}

Color _sellerStatusColor(SellerApprovalStatus status) => switch (status) {
      SellerApprovalStatus.approved => const Color(0xFF10B981),
      SellerApprovalStatus.pending => const Color(0xFFF59E0B),
      SellerApprovalStatus.rejected => const Color(0xFFEF4444),
    };

Color _productStatusColor(ProductApprovalStatus status) => switch (status) {
      ProductApprovalStatus.approved => const Color(0xFF10B981),
      ProductApprovalStatus.pending => const Color(0xFFF59E0B),
      ProductApprovalStatus.rejected => const Color(0xFFEF4444),
    };

// ============================================================================
// ADMIN SELLERS DIRECTORY & MANAGEMENT SCREEN
// ============================================================================

class AdminSellersManagementScreen extends StatefulWidget {
  const AdminSellersManagementScreen({super.key});

  @override
  State<AdminSellersManagementScreen> createState() =>
      _AdminSellersManagementScreenState();
}

class _AdminSellersManagementScreenState
    extends State<AdminSellersManagementScreen> {
  final _searchCtrl = TextEditingController();
  String _search = '';
  String _filter = 'All';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final tokens = context.storeTokens;
    final q = _search.trim().toLowerCase();

    final allSellers = state.allUsers.where((u) => u.isSeller).toList();
    final sellers = allSellers.where((s) {
      final matchesFilter = switch (_filter) {
        'Pending' => s.sellerStatus == SellerApprovalStatus.pending,
        'Approved' => s.sellerStatus == SellerApprovalStatus.approved,
        'Rejected' => s.sellerStatus == SellerApprovalStatus.rejected,
        'Disabled' => s.isDisabled,
        _ => true,
      };
      if (!matchesFilter) return false;
      if (q.isEmpty) return true;
      return s.shopName.toLowerCase().contains(q) ||
          s.name.toLowerCase().contains(q) ||
          s.email.toLowerCase().contains(q) ||
          s.phone.toLowerCase().contains(q);
    }).toList()
      ..sort((a, b) {
        // Pending sellers float to the top
        if (a.sellerStatus != b.sellerStatus) {
          if (a.sellerStatus == SellerApprovalStatus.pending) return -1;
          if (b.sellerStatus == SellerApprovalStatus.pending) return 1;
        }
        return (a.shopName.isNotEmpty ? a.shopName : a.name)
            .toLowerCase()
            .compareTo(
              (b.shopName.isNotEmpty ? b.shopName : b.name).toLowerCase(),
            );
      });

    final approvedCount = allSellers
        .where((s) => s.sellerStatus == SellerApprovalStatus.approved)
        .length;
    final pendingCount = allSellers
        .where((s) => s.sellerStatus == SellerApprovalStatus.pending)
        .length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sellers Management'),
        actions: [
          IconButton(
            tooltip: 'Seller Portfolio Analytics',
            onPressed: () => Navigator.of(context).push(
              MotionRoute.slideFade(const AdminSellerAnalyticsScreen()),
            ),
            icon: const Icon(Icons.analytics_outlined),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: tokens.borderColor),
        ),
      ),
      body: Stack(
        children: [
          const Positioned.fill(
            child: FloatingAmbientBackdrop(subtle: true),
          ),
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _DirectorySummaryTile(
                            label: 'Total Sellers',
                            value: '${allSellers.length}',
                            accent: tokens.buyActionColor,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _DirectorySummaryTile(
                            label: 'Active',
                            value: '$approvedCount',
                            accent: const Color(0xFF10B981),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _DirectorySummaryTile(
                            label: 'Pending',
                            value: '$pendingCount',
                            accent: const Color(0xFFF59E0B),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _searchCtrl,
                      onChanged: (v) => setState(() => _search = v),
                      decoration: InputDecoration(
                        isDense: true,
                        hintText: 'Search shop, owner, email or phone...',
                        prefixIcon: const Icon(Icons.search_rounded, size: 20),
                        suffixIcon: _search.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear_rounded, size: 18),
                                onPressed: () {
                                  _searchCtrl.clear();
                                  setState(() => _search = '');
                                },
                              )
                            : null,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 40,
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  children: ['All', 'Pending', 'Approved', 'Rejected', 'Disabled']
                      .map(
                        (f) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(f),
                            selected: _filter == f,
                            onSelected: (_) => setState(() => _filter = f),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: sellers.isEmpty
                    ? Center(
                        child: Text(
                          q.isNotEmpty
                              ? 'No sellers match "$q".'
                              : 'No sellers in this view yet.',
                          style: TextStyle(color: tokens.textMuted),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                        itemCount: sellers.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (_, i) {
                          final s = sellers[i];
                          final sProducts = state.allProducts
                              .where((p) => p.sellerId == s.uid)
                              .toList();
                          final sOrders = state.sellerOrders
                              .where((o) => o.sellerId == s.uid)
                              .toList();
                          final sRevenue = sOrders
                              .where((o) => o.status != OrderStatus.refunded)
                              .fold<double>(0, (sum, o) => sum + o.grossAmount);
                          final badgeColor = _sellerStatusColor(s.sellerStatus);
                          final displayShop = s.shopName.trim().isNotEmpty
                              ? s.shopName.trim()
                              : s.name;

                          return ThemeSurfaceCard(
                            padding: const EdgeInsets.all(14),
                            onTap: () => Navigator.of(context).push(
                              MotionRoute.slideFade(
                                AdminSellerDetailScreen(sellerUid: s.uid),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 20,
                                      backgroundColor:
                                          badgeColor.withValues(alpha: 0.14),
                                      child: Icon(
                                        Icons.storefront_rounded,
                                        color: badgeColor,
                                        size: 20,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            displayShop,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w900,
                                              fontSize: 15,
                                            ),
                                          ),
                                          Text(
                                            '${s.name} • ${s.email}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: tokens.textMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    _StatusTag(
                                      label: s.isDisabled
                                          ? 'DISABLED'
                                          : s.sellerStatus.name.toUpperCase(),
                                      color: s.isDisabled
                                          ? const Color(0xFFEF4444)
                                          : badgeColor,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    _InlineStat(
                                      icon: Icons.inventory_2_outlined,
                                      text: '${sProducts.length} items',
                                    ),
                                    const SizedBox(width: 12),
                                    _InlineStat(
                                      icon: Icons.local_shipping_outlined,
                                      text: '${sOrders.length} orders',
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: _InlineStat(
                                        icon: Icons.payments_outlined,
                                        text: state.formatPrice(sRevenue),
                                      ),
                                    ),
                                    Icon(
                                      Icons.chevron_right_rounded,
                                      size: 20,
                                      color: tokens.textMuted,
                                    ),
                                  ],
                                ),
                                if (s.sellerStatus ==
                                    SellerApprovalStatus.pending) ...[
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: BuyPrimaryButton(
                                          label: 'Approve',
                                          compact: true,
                                          onPressed: () =>
                                              state.approveSeller(s.uid),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: OutlinedButton(
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor:
                                                const Color(0xFFEF4444),
                                          ),
                                          onPressed: () async {
                                            final reason =
                                                await _promptAdminRejectReason(
                                              context,
                                              'Reject "$displayShop"',
                                            );
                                            if (reason == null) return;
                                            await state.rejectSeller(
                                              s.uid,
                                              reason,
                                            );
                                          },
                                          child: const Text('Reject'),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// ADMIN SELLER DETAIL SCREEN (PROFILE + PRODUCTS + ORDERS + PAYOUTS)
// ============================================================================

class AdminSellerDetailScreen extends StatefulWidget {
  const AdminSellerDetailScreen({super.key, required this.sellerUid});

  final String sellerUid;

  @override
  State<AdminSellerDetailScreen> createState() =>
      _AdminSellerDetailScreenState();
}

class _AdminSellerDetailScreenState extends State<AdminSellerDetailScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final tokens = context.storeTokens;
    final idx = state.allUsers.indexWhere((u) => u.uid == widget.sellerUid);
    if (idx < 0) {
      return Scaffold(
        appBar: AppBar(title: const Text('Seller Details')),
        body: Center(
          child: Text(
            'Seller account not found.',
            style: TextStyle(color: tokens.textMuted),
          ),
        ),
      );
    }

    final seller = state.allUsers[idx];
    final shopName =
        seller.shopName.trim().isNotEmpty ? seller.shopName.trim() : seller.name;
    final products = state.allProducts
        .where((p) => p.sellerId == seller.uid)
        .toList();
    final orders = state.sellerOrders
        .where((o) => o.sellerId == seller.uid)
        .toList();
    final payouts = state.payoutRequests
        .where((p) => p.sellerId == seller.uid)
        .toList();
    final grossSales = orders
        .where((o) => o.status != OrderStatus.refunded)
        .fold<double>(0, (sum, o) => sum + o.grossAmount);
    final statusColor = _sellerStatusColor(seller.sellerStatus);

    return Scaffold(
      appBar: AppBar(
        title: Text(shopName),
        actions: [
          IconButton(
            tooltip: 'Portfolio Analytics',
            onPressed: () => Navigator.of(context).push(
              MotionRoute.slideFade(
                AdminSellerAnalyticsScreen(
                  initialSellerId: seller.uid,
                  initialTab: 1,
                ),
              ),
            ),
            icon: const Icon(Icons.analytics_outlined),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: TabBar(
            controller: _tabs,
            tabs: [
              Tab(text: 'Products (${products.length})'),
              Tab(text: 'Orders (${orders.length})'),
              Tab(text: 'Payouts (${payouts.length})'),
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
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: ThemeSurfaceCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  seller.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 15.5,
                                  ),
                                ),
                                Text(
                                  seller.email,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: tokens.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          _StatusTag(
                            label: seller.isDisabled
                                ? 'DISABLED'
                                : seller.sellerStatus.name.toUpperCase(),
                            color: seller.isDisabled
                                ? const Color(0xFFEF4444)
                                : statusColor,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (seller.phone.isNotEmpty)
                        Text(
                          'Phone: ${seller.phone}',
                          style: TextStyle(fontSize: 12, color: tokens.textMuted),
                        ),
                      if (seller.sellerPickupAddress.isNotEmpty)
                        Text(
                          'Pickup: ${seller.sellerPickupAddress}',
                          style: TextStyle(fontSize: 12, color: tokens.textMuted),
                        ),
                      if (seller.hasBankDetails)
                        Text(
                          'Bank: ${seller.bankHolderName} • ${seller.maskedBankAccount} (${seller.bankIfsc}) • ${seller.bankVerified ? 'VERIFIED' : 'UNVERIFIED'}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: seller.bankVerified
                                ? const Color(0xFF10B981)
                                : const Color(0xFFD97706),
                          ),
                        )
                      else if (seller.sellerUpiOrBank.isNotEmpty)
                        Text(
                          'Payout: ${seller.sellerUpiOrBank} (no bank added)',
                          style: TextStyle(fontSize: 12, color: tokens.textMuted),
                        ),
                      if (seller.payoutsOnHold)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            'Payouts held: ${seller.payoutHoldReason.isNotEmpty ? seller.payoutHoldReason : 'Admin hold active'}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFFEF4444),
                            ),
                          ),
                        ),
                      if (seller.sellerGst.isNotEmpty)
                        Text(
                          'GSTIN: ${seller.sellerGst}',
                          style: TextStyle(fontSize: 12, color: tokens.textMuted),
                        ),
                      if (seller.sellerRejectionReason.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            'Rejection note: ${seller.sellerRejectionReason}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFFEF4444),
                            ),
                          ),
                        ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _DirectorySummaryTile(
                              label: 'Gross Sales',
                              value: state.formatPrice(grossSales),
                              accent: tokens.buyActionColor,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _DirectorySummaryTile(
                              label: 'Available',
                              value: state.formatPrice(seller.sellerBalance),
                              accent: const Color(0xFF10B981),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _DirectorySummaryTile(
                              label: 'Pending',
                              value: state.formatPrice(
                                seller.sellerPendingBalance,
                              ),
                              accent: const Color(0xFFF59E0B),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (seller.sellerStatus !=
                              SellerApprovalStatus.approved)
                            BuyPrimaryButton(
                              label: 'Approve Seller',
                              compact: true,
                              onPressed: () => state.approveSeller(seller.uid),
                            ),
                          if (seller.sellerStatus ==
                              SellerApprovalStatus.pending)
                            OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFFEF4444),
                              ),
                              onPressed: () async {
                                final reason = await _promptAdminRejectReason(
                                  context,
                                  'Reject "$shopName"',
                                );
                                if (reason == null) return;
                                await state.rejectSeller(seller.uid, reason);
                              },
                              child: const Text('Reject'),
                            ),
                          if (seller.hasBankDetails)
                            OutlinedButton.icon(
                              onPressed: () => state.setSellerBankVerified(
                                seller.uid,
                                !seller.bankVerified,
                              ),
                              icon: Icon(
                                seller.bankVerified
                                    ? Icons.verified_user_rounded
                                    : Icons.account_balance_outlined,
                                size: 16,
                                color: seller.bankVerified
                                    ? const Color(0xFF10B981)
                                    : const Color(0xFFD97706),
                              ),
                              label: Text(
                                seller.bankVerified
                                    ? 'Unverify Bank'
                                    : 'Verify Bank',
                              ),
                            ),
                          OutlinedButton.icon(
                            onPressed: () async {
                              if (seller.payoutsOnHold) {
                                await state.setSellerPayoutHold(
                                  seller.uid,
                                  false,
                                );
                                return;
                              }
                              final reason = await _promptAdminRejectReason(
                                context,
                                'Hold Payouts for "$shopName"',
                              );
                              if (reason == null) return;
                              await state.setSellerPayoutHold(
                                seller.uid,
                                true,
                                reason: reason,
                              );
                            },
                            icon: Icon(
                              seller.payoutsOnHold
                                  ? Icons.lock_open_rounded
                                  : Icons.pause_circle_outline_rounded,
                              size: 16,
                            ),
                            label: Text(
                              seller.payoutsOnHold
                                  ? 'Release Hold'
                                  : 'Hold Payouts',
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => state.setUserDisabled(
                              seller.uid,
                              !seller.isDisabled,
                            ),
                            icon: Icon(
                              seller.isDisabled
                                  ? Icons.check_circle_outline
                                  : Icons.block_rounded,
                              size: 16,
                              color: seller.isDisabled
                                  ? const Color(0xFF10B981)
                                  : const Color(0xFFEF4444),
                            ),
                            label: Text(
                              seller.isDisabled ? 'Enable' : 'Disable',
                              style: TextStyle(
                                color: seller.isDisabled
                                    ? const Color(0xFF10B981)
                                    : const Color(0xFFEF4444),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: TabBarView(
                  controller: _tabs,
                  children: [
                    // 1. SELLER PRODUCTS
                    products.isEmpty
                        ? Center(
                            child: Text(
                              'This seller has not listed any products yet.',
                              style: TextStyle(color: tokens.textMuted),
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                            itemCount: products.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 10),
                            itemBuilder: (_, i) {
                              final p = products[i];
                              final pColor =
                                  _productStatusColor(p.approvalStatus);
                              return ThemeSurfaceCard(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        SizedBox(
                                          width: 52,
                                          height: 52,
                                          child: ProductVisual(
                                            product: p,
                                            borderRadius: 10,
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                p.name,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                              Text(
                                                '${state.formatPrice(p.price)} • ${p.stock} stock • ${p.category}',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: tokens.textMuted,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        _StatusTag(
                                          label: p.approvalStatus.name
                                              .toUpperCase(),
                                          color: pColor,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 6,
                                      children: [
                                        if (p.approvalStatus !=
                                            ProductApprovalStatus.approved)
                                          BuyPrimaryButton(
                                            label: 'Approve',
                                            compact: true,
                                            onPressed: () =>
                                                state.approveProduct(p.id),
                                          ),
                                        if (p.approvalStatus !=
                                            ProductApprovalStatus.rejected)
                                          OutlinedButton(
                                            style: OutlinedButton.styleFrom(
                                              foregroundColor:
                                                  const Color(0xFFEF4444),
                                              visualDensity:
                                                  VisualDensity.compact,
                                            ),
                                            onPressed: () async {
                                              final reason =
                                                  await _promptAdminRejectReason(
                                                context,
                                                'Reject "${p.name}"',
                                              );
                                              if (reason == null) return;
                                              await state.rejectProduct(
                                                p.id,
                                                reason,
                                              );
                                            },
                                            child: const Text('Reject'),
                                          ),
                                        IconButton(
                                          tooltip: 'Delete product',
                                          icon: const Icon(
                                            Icons.delete_outline_rounded,
                                            color: Color(0xFFEF4444),
                                            size: 20,
                                          ),
                                          onPressed: () async {
                                            final ok = await showDialog<bool>(
                                              context: context,
                                              builder: (ctx) => AlertDialog(
                                                title: const Text(
                                                  'Delete Product?',
                                                ),
                                                content: Text(
                                                  'Remove "${p.name}" permanently from SnapMart?',
                                                ),
                                                actions: [
                                                  TextButton(
                                                    onPressed: () =>
                                                        Navigator.pop(
                                                      ctx,
                                                      false,
                                                    ),
                                                    child:
                                                        const Text('Cancel'),
                                                  ),
                                                  ElevatedButton(
                                                    style: ElevatedButton
                                                        .styleFrom(
                                                      backgroundColor:
                                                          const Color(
                                                        0xFFEF4444,
                                                      ),
                                                      foregroundColor:
                                                          Colors.white,
                                                    ),
                                                    onPressed: () =>
                                                        Navigator.pop(
                                                      ctx,
                                                      true,
                                                    ),
                                                    child:
                                                        const Text('Delete'),
                                                  ),
                                                ],
                                              ),
                                            );
                                            if (ok == true) {
                                              await state.deleteProduct(p.id);
                                            }
                                          },
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),

                    // 2. SELLER ORDERS
                    orders.isEmpty
                        ? Center(
                            child: Text(
                              'No orders for this seller yet.',
                              style: TextStyle(color: tokens.textMuted),
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                            itemCount: orders.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 10),
                            itemBuilder: (_, i) {
                              final o = orders[i];
                              return ThemeSurfaceCard(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            '${o.id} • ${o.buyerName}',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                        _StatusTag(
                                          label: o.status.label.toUpperCase(),
                                          color: tokens.buyActionColor,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Gross: ${state.formatPrice(o.grossAmount)} • Fee: ${state.formatPrice(o.commissionAmount)} • Net: ${state.formatPrice(o.sellerNetAmount)}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: tokens.textMuted,
                                      ),
                                    ),
                                    Text(
                                      '${o.items.length} item(s) • ${DateFormat('MMM d, yyyy').format(o.createdAt)}',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: tokens.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),

                    // 3. SELLER PAYOUTS
                    payouts.isEmpty
                        ? Center(
                            child: Text(
                              'No payout requests from this seller yet.',
                              style: TextStyle(color: tokens.textMuted),
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                            itemCount: payouts.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 10),
                            itemBuilder: (_, i) {
                              final r = payouts[i];
                              return ThemeSurfaceCard(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            '${r.id} • ${state.formatPrice(r.amount)}',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                        _StatusTag(
                                          label: r.status.name.toUpperCase(),
                                          color: r.status == PayoutStatus.paid
                                              ? const Color(0xFF10B981)
                                              : (r.status ==
                                                      PayoutStatus.rejected
                                                  ? const Color(0xFFEF4444)
                                                  : const Color(0xFFF59E0B)),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${r.upiOrBank} • ${DateFormat('MMM d, yyyy').format(r.createdAt)}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: tokens.textMuted,
                                      ),
                                    ),
                                    if (r.status == PayoutStatus.pending) ...[
                                      const SizedBox(height: 8),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: BuyPrimaryButton(
                                              label: 'Mark Paid',
                                              compact: true,
                                              onPressed: () =>
                                                  state.markPayoutPaid(r.id),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: OutlinedButton(
                                              style: OutlinedButton.styleFrom(
                                                foregroundColor:
                                                    const Color(0xFFEF4444),
                                              ),
                                              onPressed: () => state
                                                  .rejectPayoutRequest(r.id),
                                              child:
                                                  const Text('Reject & Refund'),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
                              );
                            },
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

// ============================================================================
// ADMIN SHOPPERS DIRECTORY SCREEN
// ============================================================================

class AdminShoppersDirectoryScreen extends StatefulWidget {
  const AdminShoppersDirectoryScreen({super.key});

  @override
  State<AdminShoppersDirectoryScreen> createState() =>
      _AdminShoppersDirectoryScreenState();
}

class _AdminShoppersDirectoryScreenState
    extends State<AdminShoppersDirectoryScreen> {
  final _searchCtrl = TextEditingController();
  String _search = '';
  String _filter = 'All';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _openShopperDetails(
    BuildContext context,
    AppState state,
    AppUser shopper,
  ) {
    final orders = state.orders
        .where((o) => o.userId == shopper.uid)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final totalSpent = orders
        .where((o) => o.status != OrderStatus.refunded)
        .fold<double>(0, (s, o) => s + o.total);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.62,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        builder: (ctx, sc) {
          final tokens = ctx.storeTokens;
          return ListView(
            controller: sc,
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
            children: [
              Text(
                shopper.name,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(
                shopper.email,
                style: TextStyle(fontSize: 13, color: tokens.textMuted),
              ),
              if (shopper.phone.isNotEmpty)
                Text(
                  'Phone: ${shopper.phone}',
                  style: TextStyle(fontSize: 12.5, color: tokens.textMuted),
                ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _DirectorySummaryTile(
                      label: 'Orders',
                      value: '${orders.length}',
                      accent: tokens.buyActionColor,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _DirectorySummaryTile(
                      label: 'Spent',
                      value: state.formatPrice(totalSpent),
                      accent: const Color(0xFF10B981),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _DirectorySummaryTile(
                      label: 'Points',
                      value: '${shopper.rewardPoints}',
                      accent: const Color(0xFFF59E0B),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Text(
                'Order History',
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
              ),
              const SizedBox(height: 8),
              if (orders.isEmpty)
                Text(
                  'No orders placed yet.',
                  style: TextStyle(color: tokens.textMuted),
                )
              else
                ...orders.map(
                  (o) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: ThemeSurfaceCard(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  o.id,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  '${o.items.length} item(s) • ${DateFormat('MMM d, yyyy').format(o.createdAt)}',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: tokens.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                state.formatPrice(o.total),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              Text(
                                o.status.label,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: tokens.secondaryAccent,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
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
    final q = _search.trim().toLowerCase();

    final allShoppers = state.allUsers
        .where((u) => u.role == AppRole.user)
        .toList();
    final shoppers = allShoppers.where((u) {
      final orderCount = state.orders.where((o) => o.userId == u.uid).length;
      final matchesFilter = switch (_filter) {
        'Active' => !u.isDisabled,
        'Disabled' => u.isDisabled,
        'With Orders' => orderCount > 0,
        _ => true,
      };
      if (!matchesFilter) return false;
      if (q.isEmpty) return true;
      return u.name.toLowerCase().contains(q) ||
          u.email.toLowerCase().contains(q) ||
          u.phone.toLowerCase().contains(q);
    }).toList();

    final activeCount = allShoppers.where((u) => !u.isDisabled).length;
    final buyersCount = allShoppers
        .where((u) => state.orders.any((o) => o.userId == u.uid))
        .length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Shoppers Directory'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: tokens.borderColor),
        ),
      ),
      body: Stack(
        children: [
          const Positioned.fill(
            child: FloatingAmbientBackdrop(subtle: true),
          ),
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _DirectorySummaryTile(
                            label: 'Total Shoppers',
                            value: '${allShoppers.length}',
                            accent: tokens.buyActionColor,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _DirectorySummaryTile(
                            label: 'Active',
                            value: '$activeCount',
                            accent: const Color(0xFF10B981),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _DirectorySummaryTile(
                            label: 'Ordered',
                            value: '$buyersCount',
                            accent: const Color(0xFFF59E0B),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _searchCtrl,
                      onChanged: (v) => setState(() => _search = v),
                      decoration: InputDecoration(
                        isDense: true,
                        hintText: 'Search shopper name, email or phone...',
                        prefixIcon: const Icon(Icons.search_rounded, size: 20),
                        suffixIcon: _search.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear_rounded, size: 18),
                                onPressed: () {
                                  _searchCtrl.clear();
                                  setState(() => _search = '');
                                },
                              )
                            : null,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 40,
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  children: ['All', 'With Orders', 'Active', 'Disabled']
                      .map(
                        (f) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(f),
                            selected: _filter == f,
                            onSelected: (_) => setState(() => _filter = f),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: shoppers.isEmpty
                    ? Center(
                        child: Text(
                          q.isNotEmpty
                              ? 'No shoppers match "$q".'
                              : 'No shoppers in this view yet.',
                          style: TextStyle(color: tokens.textMuted),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                        itemCount: shoppers.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (_, i) {
                          final u = shoppers[i];
                          final uOrders = state.orders
                              .where((o) => o.userId == u.uid)
                              .toList();
                          final spent = uOrders
                              .where((o) => o.status != OrderStatus.refunded)
                              .fold<double>(0, (sum, o) => sum + o.total);
                          return ThemeSurfaceCard(
                            padding: const EdgeInsets.all(14),
                            onTap: () =>
                                _openShopperDetails(context, state, u),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor: tokens.surfaceSubtle,
                                  child: Text(
                                    u.name.isNotEmpty
                                        ? u.name[0].toUpperCase()
                                        : 'S',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              u.name,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ),
                                          if (u.isDisabled)
                                            const _StatusTag(
                                              label: 'DISABLED',
                                              color: Color(0xFFEF4444),
                                            ),
                                        ],
                                      ),
                                      Text(
                                        u.email,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: tokens.textMuted,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        '${uOrders.length} orders • ${state.formatPrice(spent)} spent • ${u.rewardPoints} pts',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                          color: tokens.secondaryAccent,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: u.isDisabled
                                      ? 'Enable shopper'
                                      : 'Disable shopper',
                                  onPressed: () => state.setUserDisabled(
                                    u.uid,
                                    !u.isDisabled,
                                  ),
                                  icon: Icon(
                                    u.isDisabled
                                        ? Icons.check_circle_outline
                                        : Icons.block_rounded,
                                    size: 20,
                                    color: u.isDisabled
                                        ? const Color(0xFF10B981)
                                        : const Color(0xFFEF4444),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DirectorySummaryTile extends StatelessWidget {
  const _DirectorySummaryTile({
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withValues(alpha: 0.24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w900,
                color: tokens.textPrimary,
              ),
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: tokens.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusTag extends StatelessWidget {
  const _StatusTag({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }
}

class _InlineStat extends StatelessWidget {
  const _InlineStat({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final tokens = context.storeTokens;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: tokens.textMuted),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: tokens.textMuted,
            ),
          ),
        ),
      ],
    );
  }
}
