import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../services/app_state.dart';
import '../../services/validators.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';

class AdminMarketplaceScreen extends StatefulWidget {
  const AdminMarketplaceScreen({super.key});

  @override
  State<AdminMarketplaceScreen> createState() => _AdminMarketplaceScreenState();
}

class _AdminMarketplaceScreenState extends State<AdminMarketplaceScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<String?> _promptRejectionReason(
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
              hintText: 'e.g. Blurry photos, missing specs, or pricing mismatch',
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

  Future<void> _confirmSeedMarketplace(
    BuildContext context,
    AppState state,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Replace Products with Sample Sellers?'),
        content: const Text(
          'This removes ALL current products and seeds 3 approved Indian sellers (Kinetix Electronics, Northline Apparel, Botanica India) with 9 approved INR products + 1 pending item for approval testing.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Replace & Seed'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    await state.replaceWithSampleSellersAndProducts();
    messenger.showSnackBar(
      const SnackBar(
        content: Text(
          'Seeded 3 sellers & 10 products (9 approved, 1 pending approval)!',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final pendingItemCount = state.pendingApprovalProducts.length;
    final pendingSellerCount = state.pendingSellers.length;
    final pendingPayoutCount = state.payoutRequests
        .where((p) => p.status == PayoutStatus.pending)
        .length;

    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 12, 6),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Approvals & Commission',
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        'Moderate seller items, approve vendors & track fees',
                        style: TextStyle(fontSize: 11.5),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Replace products with sample sellers',
                  onPressed: () => _confirmSeedMarketplace(context, state),
                  icon: const Icon(Icons.auto_awesome_rounded),
                ),
              ],
            ),
          ),
          TabBar(
            controller: _tabs,
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Tab(text: 'Items ($pendingItemCount)'),
              Tab(text: 'Sellers ($pendingSellerCount)'),
              const Tab(text: 'Commission'),
              Tab(text: 'Payouts ($pendingPayoutCount)'),
            ],
          ),
          Expanded(
            child: TabBarView(
              controller: _tabs,
              children: [
                _ItemsApprovalTab(
                  onReject: (p) => _promptRejectionReason(
                    context,
                    'Reject "${p.name}"',
                  ),
                ),
                _SellersApprovalTab(
                  onReject: (s) => _promptRejectionReason(
                    context,
                    'Reject "${s.shopName.isNotEmpty ? s.shopName : s.name}"',
                  ),
                ),
                const _CommissionTab(),
                const _PayoutsTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ItemsApprovalTab extends StatefulWidget {
  const _ItemsApprovalTab({required this.onReject});

  final Future<String?> Function(Product) onReject;

  @override
  State<_ItemsApprovalTab> createState() => _ItemsApprovalTabState();
}

class _ItemsApprovalTabState extends State<_ItemsApprovalTab> {
  String _filter = 'Pending';

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final tokens = context.storeTokens;
    final items = state.allProducts.where((p) {
      return switch (_filter) {
        'Pending' => p.approvalStatus == ProductApprovalStatus.pending,
        'Approved' => p.approvalStatus == ProductApprovalStatus.approved,
        'Rejected' => p.approvalStatus == ProductApprovalStatus.rejected,
        _ => true,
      };
    }).toList();

    return Column(
      children: [
        SizedBox(
          height: 44,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            scrollDirection: Axis.horizontal,
            children: ['Pending', 'Approved', 'Rejected', 'All']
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
        Expanded(
          child: items.isEmpty
              ? Center(
                  child: Text(
                    'No $_filter items right now.',
                    style: TextStyle(color: tokens.textMuted),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 110),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final p = items[i];
                    final feePct =
                        (state.commissionRateForCategory(p.category) * 100)
                            .toStringAsFixed(0);
                    return ThemeSurfaceCard(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              SizedBox(
                                width: 58,
                                height: 58,
                                child: ProductVisual(
                                  product: p,
                                  borderRadius: 10,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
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
                                      '${state.formatPrice(p.price)} • ${p.category} • $feePct% fee',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: tokens.textMuted,
                                      ),
                                    ),
                                    Text(
                                      'Seller: ${p.sellerName.isNotEmpty ? p.sellerName : 'Unassigned'} • Stock: ${p.stock}',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: tokens.secondaryAccent,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          if (p.rejectionReason.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              'Rejected: ${p.rejectionReason}',
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: Color(0xFFEF4444),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              if (p.approvalStatus !=
                                  ProductApprovalStatus.approved)
                                Expanded(
                                  child: BuyPrimaryButton(
                                    label: 'Approve',
                                    icon: Icons.check_rounded,
                                    compact: true,
                                    onPressed: () => state.approveProduct(p.id),
                                  ),
                                ),
                              if (p.approvalStatus !=
                                      ProductApprovalStatus.approved &&
                                  p.approvalStatus !=
                                      ProductApprovalStatus.rejected)
                                const SizedBox(width: 8),
                              if (p.approvalStatus !=
                                  ProductApprovalStatus.rejected)
                                Expanded(
                                  child: OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: const Color(0xFFEF4444),
                                    ),
                                    onPressed: () async {
                                      final reason = await widget.onReject(p);
                                      if (reason != null) {
                                        await state.rejectProduct(p.id, reason);
                                      }
                                    },
                                    icon: const Icon(
                                      Icons.close_rounded,
                                      size: 16,
                                    ),
                                    label: const Text('Reject'),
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
}

class _SellersApprovalTab extends StatelessWidget {
  const _SellersApprovalTab({required this.onReject});

  final Future<String?> Function(AppUser) onReject;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final tokens = context.storeTokens;
    final sellers = state.allSellers;

    if (sellers.isEmpty) {
      return Center(
        child: Text(
          'No sellers registered yet.',
          style: TextStyle(color: tokens.textMuted),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
      itemCount: sellers.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, i) {
        final s = sellers[i];
        final badgeColor = switch (s.sellerStatus) {
          SellerApprovalStatus.approved => const Color(0xFF10B981),
          SellerApprovalStatus.pending => const Color(0xFFF59E0B),
          SellerApprovalStatus.rejected => const Color(0xFFEF4444),
        };
        return ThemeSurfaceCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      s.shopName.isNotEmpty ? s.shopName : s.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: badgeColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      s.sellerStatus.name.toUpperCase(),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        color: badgeColor,
                      ),
                    ),
                  ),
                ],
              ),
              Text(
                '${s.name} • ${s.email}\n${s.sellerPickupAddress} • Payout: ${s.sellerUpiOrBank}',
                style: TextStyle(fontSize: 12, color: tokens.textMuted),
              ),
              if (s.sellerGst.isNotEmpty)
                Text(
                  'GSTIN: ${s.sellerGst}',
                  style: TextStyle(fontSize: 11.5, color: tokens.textMuted),
                ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  if (s.sellerStatus != SellerApprovalStatus.approved)
                    BuyPrimaryButton(
                      label: 'Approve Seller',
                      compact: true,
                      onPressed: () => state.approveSeller(s.uid),
                    ),
                  if (s.sellerStatus != SellerApprovalStatus.rejected)
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFEF4444),
                      ),
                      onPressed: () async {
                        final reason = await onReject(s);
                        if (reason != null) {
                          await state.rejectSeller(s.uid, reason);
                        }
                      },
                      child: const Text('Reject'),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _CommissionTab extends StatelessWidget {
  const _CommissionTab();

  Future<void> _editDefaultCommission(
    BuildContext context,
    AppState state,
  ) async {
    final ctrl = TextEditingController(
      text: (state.defaultCommissionRate * 100).toStringAsFixed(1),
    );
    final key = GlobalKey<FormState>();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Default Commission (%)'),
        content: Form(
          key: key,
          child: TextFormField(
            controller: ctrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Commission % (0–60)',
            ),
            validator: (v) {
              final n = double.tryParse((v ?? '').trim());
              if (n == null || n < 0 || n > 60) return 'Enter 0 to 60';
              return null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (!(key.currentState?.validate() ?? false)) return;
              await state.updateCommissionSettings(
                defaultRate: double.parse(ctrl.text.trim()) / 100.0,
              );
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    ).whenComplete(ctrl.dispose);
  }

  Future<void> _editCategoryOverride(
    BuildContext context,
    AppState state,
    String category,
  ) async {
    final existing = state.categoryCommissionRates[category];
    final ctrl = TextEditingController(
      text: existing != null ? (existing * 100).toStringAsFixed(1) : '',
    );
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('$category Commission'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: 'Override % (blank = default ${(state.defaultCommissionRate * 100).toStringAsFixed(0)}%)',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final next =
                  Map<String, double>.from(state.categoryCommissionRates);
              final raw = ctrl.text.trim();
              if (raw.isEmpty) {
                next.remove(category);
              } else {
                final val = double.tryParse(raw);
                if (val == null || val < 0 || val > 60) return;
                next[category] = val / 100.0;
              }
              await state.updateCommissionSettings(
                defaultRate: state.defaultCommissionRate,
                categoryRates: next,
              );
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    ).whenComplete(ctrl.dispose);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final tokens = context.storeTokens;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
      children: [
        ThemeSurfaceCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Platform Commission Earned',
                style: TextStyle(fontSize: 12, color: tokens.textMuted),
              ),
              Text(
                state.formatPrice(state.totalPlatformCommission),
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF10B981),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Marketplace GMV: ${state.formatPrice(state.totalMarketplaceGmv)} • Default fee: ${(state.defaultCommissionRate * 100).toStringAsFixed(1)}%',
                style: TextStyle(fontSize: 12, color: tokens.textMuted),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => _editDefaultCommission(context, state),
                icon: const Icon(Icons.percent_rounded, size: 16),
                label: const Text('Edit Default Commission %'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Per-Category Commission Overrides',
          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14.5),
        ),
        const SizedBox(height: 8),
        ThemeSurfaceCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Column(
            children: state.availableCategories.map((cat) {
              final ov = state.categoryCommissionRates[cat];
              return ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  cat,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                trailing: Text(
                  ov != null
                      ? '${(ov * 100).toStringAsFixed(1)}% (custom)'
                      : '${(state.defaultCommissionRate * 100).toStringAsFixed(1)}% (default)',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: ov != null
                        ? tokens.buyActionColor
                        : tokens.textMuted,
                  ),
                ),
                onTap: () => _editCategoryOverride(context, state, cat),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Commission Ledger',
          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14.5),
        ),
        const SizedBox(height: 8),
        if (state.sellerOrders.isEmpty)
          ThemeSurfaceCard(
            padding: const EdgeInsets.all(14),
            child: Text(
              'No seller sales yet. Commissions appear automatically when orders are placed.',
              style: TextStyle(color: tokens.textMuted),
            ),
          )
        else
          ...state.sellerOrders.map(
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
                            '${o.id} • ${o.sellerName}',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          Text(
                            'Sale: ${state.formatPrice(o.grossAmount)} • Seller net: ${state.formatPrice(o.sellerNetAmount)}',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: tokens.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '+${state.formatPrice(o.commissionAmount)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF10B981),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _PayoutsTab extends StatelessWidget {
  const _PayoutsTab();

  Future<void> _markPaidWithRef(
    BuildContext context,
    AppState state,
    PayoutRequestModel r,
  ) async {
    final refCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Mark ${r.id} Paid'),
        content: TextField(
          controller: refCtrl,
          decoration: const InputDecoration(
            labelText: 'Bank Reference / UTR (optional)',
            hintText: 'e.g. UTR4029182736',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirm Paid'),
          ),
        ],
      ),
    );
    if (ok == true) {
      if (r.status == PayoutStatus.failed) {
        await state.retryFailedPayout(r.id, bankReference: refCtrl.text);
      } else {
        await state.markPayoutPaid(r.id, bankReference: refCtrl.text);
      }
    }
    refCtrl.dispose();
  }

  Future<void> _markFailedDialog(
    BuildContext context,
    AppState state,
    PayoutRequestModel r,
  ) async {
    final reasonCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Mark ${r.id} Failed?'),
        content: TextField(
          controller: reasonCtrl,
          decoration: const InputDecoration(
            labelText: 'Failure Reason',
            hintText: 'e.g. Invalid IFSC or bank timeout',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Return to Available'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await state.markPayoutFailed(r.id, reason: reasonCtrl.text);
    }
    reasonCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final tokens = context.storeTokens;
    final payouts = state.payoutRequests;
    final eligibleCount = state.sellerOrders
        .where(
          (o) =>
              o.payoutStatus == 'held' &&
              o.payoutId == null &&
              (o.status == OrderStatus.delivered ||
                  o.status == OrderStatus.completed) &&
              (!o.isCod || o.codCashReceived),
        )
        .length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
      children: [
        // Marketplace Report Card
        ThemeSurfaceCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Weekly Payouts • Next: ${DateFormat('EEE, d MMM').format(state.nextPayoutDate)}',
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 14.5,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _PayoutMetric(
                      label: 'Total Sales',
                      value: state.formatPrice(state.totalMarketplaceGmv),
                      color: tokens.buyActionColor,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _PayoutMetric(
                      label: 'Commission',
                      value: state.formatPrice(state.totalPlatformCommission),
                      color: const Color(0xFF10B981),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _PayoutMetric(
                      label: 'Refunds',
                      value: state.formatPrice(state.totalMarketplaceRefunds),
                      color: const Color(0xFFEF4444),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _PayoutMetric(
                      label: 'Owed to Sellers',
                      value: state.formatPrice(state.totalOwedToSellers),
                      color: const Color(0xFFF59E0B),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: eligibleCount > 0
                          ? () async {
                              final messenger = ScaffoldMessenger.of(context);
                              final n =
                                  await state.completeEligibleSellerOrders(
                                forceEarly: true,
                              );
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Released $n delivered order(s) to Available.',
                                  ),
                                ),
                              );
                            }
                          : null,
                      child: Text('Release ($eligibleCount)'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: BuyPrimaryButton(
                      label: 'Run Payouts',
                      compact: true,
                      onPressed: () async {
                        final messenger = ScaffoldMessenger.of(context);
                        final n = await state.runWeeklyPayouts();
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(
                              n > 0
                                  ? 'Created $n weekly payout batch(es)!'
                                  : 'No verified sellers due for payout.',
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        if (payouts.isEmpty)
          ThemeSurfaceCard(
            padding: const EdgeInsets.all(14),
            child: Text(
              'No payout batches yet. Verify seller bank details and tap "Run Payouts".',
              style: TextStyle(color: tokens.textMuted),
            ),
          )
        else
          ...payouts.map((r) {
            final stColor = switch (r.status) {
              PayoutStatus.paid => const Color(0xFF10B981),
              PayoutStatus.failed => const Color(0xFFEF4444),
              PayoutStatus.rejected => const Color(0xFFEF4444),
              PayoutStatus.pending => const Color(0xFFF59E0B),
            };
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: ThemeSurfaceCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${r.sellerName} • ${state.formatPrice(r.amount)}',
                            style: const TextStyle(fontWeight: FontWeight.w900),
                          ),
                        ),
                        Chip(
                          label: Text(
                            r.status.name.toUpperCase(),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              color: stColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      '${r.id} • ${r.upiOrBank} • ${DateFormat('MMM d, yyyy').format(r.createdAt)}',
                      style: TextStyle(fontSize: 12, color: tokens.textMuted),
                    ),
                    if (r.orderIds.isNotEmpty)
                      Text(
                        'Orders (${r.orderIds.length}): ${r.orderIds.join(', ')}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          color: tokens.textMuted,
                        ),
                      ),
                    if (r.bankReference.isNotEmpty)
                      Text(
                        'Ref: ${r.bankReference}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF10B981),
                        ),
                      ),
                    if (r.failureReason.isNotEmpty)
                      Text(
                        'Failed: ${r.failureReason}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFEF4444),
                        ),
                      ),
                    if (r.status == PayoutStatus.pending) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: BuyPrimaryButton(
                              label: 'Mark Paid',
                              compact: true,
                              onPressed: () =>
                                  _markPaidWithRef(context, state, r),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFFEF4444),
                              ),
                              onPressed: () =>
                                  _markFailedDialog(context, state, r),
                              child: const Text('Mark Failed'),
                            ),
                          ),
                        ],
                      ),
                    ] else if (r.status == PayoutStatus.failed) ...[
                      const SizedBox(height: 10),
                      BuyPrimaryButton(
                        label: 'Retry Payout',
                        compact: true,
                        onPressed: () => _markPaidWithRef(context, state, r),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}

class _PayoutMetric extends StatelessWidget {
  const _PayoutMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final tokens = context.storeTokens;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
            ),
          ),
          Text(
            label,
            style: TextStyle(fontSize: 10.5, color: tokens.textMuted),
          ),
        ],
      ),
    );
  }
}
