import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../services/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';

class AdminOrdersScreen extends StatefulWidget {
  const AdminOrdersScreen({
    super.key,
    this.requestedFilter = 'All',
    this.filterRequestId = 0,
  });

  final String requestedFilter;
  final int filterRequestId;

  @override
  State<AdminOrdersScreen> createState() => _AdminOrdersScreenState();
}

class _AdminOrdersScreenState extends State<AdminOrdersScreen> {
  late String _filter;
  String _search = '';
  final _searchCtrl = TextEditingController();
  final Set<String> _expandedOrderIds = {};

  static const _trackingStages = [
    (OrderStatus.placed, 'Placed'),
    (OrderStatus.packed, 'Packed'),
    (OrderStatus.shipped, 'Shipped'),
    (OrderStatus.outForDelivery, 'Out'),
    (OrderStatus.delivered, 'Delivered'),
  ];

  @override
  void initState() {
    super.initState();
    _filter = widget.requestedFilter;
  }

  @override
  void didUpdateWidget(covariant AdminOrdersScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.filterRequestId != oldWidget.filterRequestId) {
      setState(() => _filter = widget.requestedFilter);
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Color _statusColor(OrderStatus status) {
    return switch (status) {
      OrderStatus.placed => const Color(0xFF3B82F6),
      OrderStatus.packed => const Color(0xFF6366F1),
      OrderStatus.shipped => const Color(0xFF0EA5E9),
      OrderStatus.outForDelivery => const Color(0xFFF59E0B),
      OrderStatus.delivered => const Color(0xFF10B981),
      OrderStatus.returnRequested => const Color(0xFFF97316),
      OrderStatus.returned => const Color(0xFF8B5CF6),
      OrderStatus.refunded => const Color(0xFFEF4444),
    };
  }

  Future<void> _openOrderEditor(
    BuildContext context,
    AppState state,
    OrderModel order,
  ) async {
    OrderStatus selectedStatus = order.status;
    final trackingCtrl = TextEditingController(text: order.trackingNumber);
    final etaCtrl = TextEditingController(text: order.estimatedDelivery);
    final noteCtrl = TextEditingController();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            6,
            20,
            MediaQuery.viewInsetsOf(ctx).bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Manage Order ${order.id}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<OrderStatus>(
                  initialValue: selectedStatus,
                  decoration: const InputDecoration(labelText: 'Order Status'),
                  items: OrderStatus.values
                      .map(
                        (s) => DropdownMenuItem(value: s, child: Text(s.label)),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setModalState(() => selectedStatus = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: trackingCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Tracking Number / Carrier Ref',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: etaCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Estimated Delivery (ETA)',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: noteCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Timeline Update Note (optional)',
                    hintText: 'e.g. Dispatched via BlueDart / Delhivery',
                  ),
                ),
                const SizedBox(height: 14),
                BuyPrimaryButton(
                  label: 'Save & Notify Customer',
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    await state.updateOrderAdmin(
                      order.id,
                      status: selectedStatus,
                      trackingNumber: trackingCtrl.text,
                      estimatedDelivery: etaCtrl.text,
                      customNote: noteCtrl.text,
                    );
                    if (!ctx.mounted) return;
                    Navigator.pop(ctx);
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(
                          '${order.id} updated to ${selectedStatus.label}',
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    ).whenComplete(() {
      trackingCtrl.dispose();
      etaCtrl.dispose();
      noteCtrl.dispose();
    });
  }

  Future<void> _jumpToStage(
    BuildContext context,
    AppState state,
    OrderModel order,
    OrderStatus target,
  ) async {
    if (order.status == target) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Update ${order.id}?'),
        content: Text(
          'Change status from "${order.status.label}" to "${target.label}" and notify ${order.userName}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Update Stage'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    await state.updateOrderAdmin(order.id, status: target);
    messenger.showSnackBar(
      SnackBar(content: Text('${order.id} moved to ${target.label}')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final tokens = context.storeTokens;
    final q = _search.trim().toLowerCase();

    final orders = state.orders.where((o) {
      final matchesFilter = switch (_filter) {
        'Active' => o.status != OrderStatus.delivered &&
            o.status != OrderStatus.refunded &&
            o.status != OrderStatus.returned,
        'Delivered' => o.status == OrderStatus.delivered,
        'Returns' => o.returnRequest != null ||
            o.status == OrderStatus.returnRequested ||
            o.status == OrderStatus.returned,
        'Refunded' => o.status == OrderStatus.refunded,
        _ => true,
      };
      if (!matchesFilter) return false;
      if (q.isEmpty) return true;
      return o.id.toLowerCase().contains(q) ||
          o.trackingNumber.toLowerCase().contains(q) ||
          o.userName.toLowerCase().contains(q) ||
          o.userEmail.toLowerCase().contains(q);
    }).toList();

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Fulfillment & Tracking',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                ),
                Text(
                  'Tap any stage dot to update live shipping, search by tracking # & manage refunds',
                  style: TextStyle(fontSize: 12, color: tokens.textMuted),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _searchCtrl,
                  onChanged: (v) => setState(() => _search = v),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: 'Search Order ID, tracking #, customer...',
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
            height: 42,
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              children: ['All', 'Active', 'Delivered', 'Returns', 'Refunded']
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
            child: orders.isEmpty
                ? Center(
                    child: Text(
                      q.isNotEmpty
                          ? 'No orders match "$q".'
                          : 'No orders match this filter.',
                      style: TextStyle(color: tokens.textMuted),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 110),
                    itemCount: orders.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                      final o = orders[i];
                      final statusColor = _statusColor(o.status);
                      final isReturnOrRefund =
                          o.status == OrderStatus.returnRequested ||
                              o.status == OrderStatus.returned ||
                              o.status == OrderStatus.refunded;
                      final activeStep = isReturnOrRefund
                          ? -1
                          : o.status.trackingStepIndex;
                      final expanded = _expandedOrderIds.contains(o.id);

                      final nextStageLabel = switch (o.status) {
                        OrderStatus.placed => 'Mark as Packed',
                        OrderStatus.packed => 'Mark as Shipped',
                        OrderStatus.shipped => 'Mark as Out for Delivery',
                        OrderStatus.outForDelivery => 'Mark as Delivered',
                        _ => null,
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
                                    '${o.id} • ${o.userName}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 15,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: statusColor.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: statusColor.withValues(alpha: 0.4),
                                    ),
                                  ),
                                  child: Text(
                                    o.status.label,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 11,
                                      color: statusColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${o.items.length} item(s) • ${state.formatPrice(o.total)} • ${o.paymentMethod}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: tokens.textPrimary,
                                    ),
                                  ),
                                ),
                                InkWell(
                                  borderRadius: BorderRadius.circular(8),
                                  onTap: () {
                                    Clipboard.setData(
                                      ClipboardData(text: o.trackingNumber),
                                    );
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Copied tracking: ${o.trackingNumber}',
                                        ),
                                      ),
                                    );
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.copy_rounded,
                                          size: 13,
                                          color: tokens.buyActionColor,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          o.trackingNumber,
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w800,
                                            color: tokens.buyActionColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'ETA: ${o.estimatedDelivery} • ${o.shippingAddress.formatted}',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: tokens.textMuted,
                              ),
                            ),
                            const SizedBox(height: 6),
                            ...o.items.map(
                              (item) => Text(
                                '• ${item.quantity} × ${item.product.name} (${item.selectedVariant})',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: tokens.textPrimary,
                                ),
                              ),
                            ),
                            if (o.returnRequest != null) ...[
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF59E0B)
                                      .withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  'Return Request: ${o.returnRequest!.type.label} (${o.returnRequest!.reason}) — ${o.returnRequest!.status}\n'
                                  'Refund to: ${o.returnRequest!.refundToWallet ? 'SnapMart Wallet (Instant)' : 'Original Payment Method'}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFFB45309),
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 10),
                            if (isReturnOrRefund)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: statusColor.withValues(alpha: 0.10),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.info_outline_rounded,
                                      size: 15,
                                      color: statusColor,
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        'Fulfillment paused/closed — Status: ${o.status.label}',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                          color: statusColor,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            else
                              Row(
                                children: List.generate(
                                  _trackingStages.length,
                                  (s) {
                                    final stage = _trackingStages[s];
                                    final done = s <= activeStep;
                                    final isCurrent = s == activeStep;
                                    return Expanded(
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(6),
                                        onTap: () => _jumpToStage(
                                          context,
                                          state,
                                          o,
                                          stage.$1,
                                        ),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 4,
                                          ),
                                          child: Column(
                                            children: [
                                              Container(
                                                height: isCurrent ? 6 : 4,
                                                margin: EdgeInsets.only(
                                                  right: s <
                                                          _trackingStages
                                                                  .length -
                                                              1
                                                      ? 3
                                                      : 0,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: done
                                                      ? statusColor
                                                      : tokens.surfaceSubtle,
                                                  borderRadius:
                                                      BorderRadius.circular(3),
                                                ),
                                              ),
                                              const SizedBox(height: 3),
                                              Text(
                                                stage.$2,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 9,
                                                  fontWeight: done
                                                      ? FontWeight.w800
                                                      : FontWeight.w500,
                                                  color: done
                                                      ? tokens.textPrimary
                                                      : tokens.textMuted,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            if (o.history.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              InkWell(
                                borderRadius: BorderRadius.circular(8),
                                onTap: () => setState(() {
                                  if (expanded) {
                                    _expandedOrderIds.remove(o.id);
                                  } else {
                                    _expandedOrderIds.add(o.id);
                                  }
                                }),
                                child: Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 4),
                                  child: Row(
                                    children: [
                                      Icon(
                                        expanded
                                            ? Icons.expand_less_rounded
                                            : Icons.expand_more_rounded,
                                        size: 18,
                                        color: tokens.secondaryAccent,
                                      ),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: Text(
                                          expanded
                                              ? 'Hide tracking timeline (${o.history.length} events)'
                                              : 'Latest: ${o.history.last.note}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            color: tokens.secondaryAccent,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              if (expanded)
                                Padding(
                                  padding:
                                      const EdgeInsets.fromLTRB(8, 4, 0, 6),
                                  child: Column(
                                    children: o.history.reversed.map((event) {
                                      final evColor =
                                          _statusColor(event.status);
                                      return Padding(
                                        padding:
                                            const EdgeInsets.only(bottom: 6),
                                        child: Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Container(
                                              width: 8,
                                              height: 8,
                                              margin: const EdgeInsets.only(
                                                top: 4,
                                                right: 8,
                                              ),
                                              decoration: BoxDecoration(
                                                color: evColor,
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    '${event.status.label} • ${DateFormat('MMM d, h:mm a').format(event.timestamp)}',
                                                    style: TextStyle(
                                                      fontSize: 11,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      color: tokens.textPrimary,
                                                    ),
                                                  ),
                                                  Text(
                                                    event.note,
                                                    style: TextStyle(
                                                      fontSize: 11.5,
                                                      color: tokens.textMuted,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                ),
                            ],
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                if (nextStageLabel != null)
                                  BuyPrimaryButton(
                                    label: nextStageLabel,
                                    icon: Icons.local_shipping_outlined,
                                    compact: true,
                                    onPressed: () async {
                                      final messenger =
                                          ScaffoldMessenger.of(context);
                                      await state.advanceOrderStatus(o.id);
                                      messenger.showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            '${o.id}: $nextStageLabel complete!',
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                OutlinedButton.icon(
                                  onPressed: () =>
                                      _openOrderEditor(context, state, o),
                                  icon:
                                      const Icon(Icons.edit_outlined, size: 16),
                                  label: const Text('Edit / Tracking'),
                                ),
                                if (o.status == OrderStatus.returnRequested)
                                  BuyPrimaryButton(
                                    label: 'Approve & Refund',
                                    icon: Icons.check_circle_outline,
                                    compact: true,
                                    onPressed: () =>
                                        state.approveAndRefundReturn(o.id),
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
      ),
    );
  }
}
