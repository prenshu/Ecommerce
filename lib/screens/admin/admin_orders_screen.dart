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
      OrderStatus.completed => const Color(0xFF059669),
      OrderStatus.returnRequested => const Color(0xFFF97316),
      OrderStatus.returned => const Color(0xFF8B5CF6),
      OrderStatus.refunded => const Color(0xFFEF4444),
    };
  }

  String _itemSummary(OrderModel order) {
    if (order.items.isEmpty) return '0 items';
    final first = order.items.first.product.name;
    final totalQty = order.items.fold<int>(0, (s, it) => s + it.quantity);
    if (order.items.length == 1) {
      return '$totalQty item${totalQty == 1 ? '' : 's'} • $first';
    }
    return '$totalQty items • $first +${order.items.length - 1} more';
  }

  Future<void> _openOrderEditor(
    BuildContext context,
    AppState state,
    OrderModel order,
  ) async {
    const fulfillmentStages = [
      (OrderStatus.placed, 'Placed', Icons.receipt_long_outlined),
      (OrderStatus.packed, 'Packed', Icons.inventory_2_outlined),
      (OrderStatus.shipped, 'Shipped', Icons.local_shipping_outlined),
      (OrderStatus.outForDelivery, 'Out', Icons.delivery_dining_outlined),
      (OrderStatus.delivered, 'Delivered', Icons.check_circle_outline),
    ];
    const outcomeStages = [
      OrderStatus.completed,
      OrderStatus.returnRequested,
      OrderStatus.returned,
      OrderStatus.refunded,
    ];
    const etaPresets = ['Today', 'Tomorrow', '2 Days', '3–5 Days'];
    const notePresets = [
      'Picked up by BlueDart',
      'Arrived at local hub',
      'Delivered safely',
    ];

    OrderStatus selectedStatus = order.status;
    final trackingCtrl = TextEditingController(text: order.trackingNumber);
    final etaCtrl = TextEditingController(text: order.estimatedDelivery);
    final noteCtrl = TextEditingController();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final tokens = ctx.storeTokens;
          final currentColor = _statusColor(order.status);
          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              4,
              20,
              MediaQuery.viewInsetsOf(ctx).bottom + 24,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Header
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Edit Status & Tracking',
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Text(
                              '${order.id} • ${order.userName}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: tokens.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      _OrderStatusBadge(
                        label: order.status.label,
                        color: currentColor,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Order Summary Card
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: tokens.surfaceSubtle,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: tokens.borderColor),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          order.shippingAddress.formatted,
                          style: TextStyle(
                            fontSize: 12,
                            color: tokens.textMuted,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${order.items.length} item(s) • ${order.paymentMethod}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              state.formatPrice(order.total),
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w900,
                                color: tokens.buyActionColor,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Fulfillment Stage Stepper
                  const Text(
                    'Fulfillment Stage',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: List.generate(fulfillmentStages.length, (i) {
                      final st = fulfillmentStages[i];
                      final stColor = _statusColor(st.$1);
                      final isSelected = selectedStatus == st.$1;
                      return Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(
                            right: i < fulfillmentStages.length - 1 ? 6 : 0,
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () =>
                                setModalState(() => selectedStatus = st.$1),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: const EdgeInsets.symmetric(
                                vertical: 9,
                                horizontal: 2,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? stColor.withValues(alpha: 0.14)
                                    : tokens.surfaceCard,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isSelected
                                      ? stColor
                                      : tokens.borderColor,
                                  width: isSelected ? 1.6 : 1,
                                ),
                              ),
                              child: Column(
                                children: [
                                  Icon(
                                    st.$3,
                                    size: 18,
                                    color: isSelected
                                        ? stColor
                                        : tokens.textMuted,
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    st.$2,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      fontWeight: isSelected
                                          ? FontWeight.w900
                                          : FontWeight.w600,
                                      color: isSelected
                                          ? stColor
                                          : tokens.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 10),

                  // Admin Completion / Return / Refund Status Chips
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: outcomeStages.map((st) {
                      final stColor = _statusColor(st);
                      final isSelected = selectedStatus == st;
                      return ChoiceChip(
                        label: Text(
                          st.label,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: isSelected ? stColor : tokens.textPrimary,
                          ),
                        ),
                        selected: isSelected,
                        selectedColor: stColor.withValues(alpha: 0.16),
                        onSelected: (_) =>
                            setModalState(() => selectedStatus = st),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),

                  // Editable Tracking / AWB Number + Copy
                  TextField(
                    controller: trackingCtrl,
                    decoration: InputDecoration(
                      labelText: 'Tracking / AWB Number',
                      helperText:
                          'Editable — enter courier AWB or carrier reference',
                      prefixIcon: const Icon(Icons.qr_code_2_rounded, size: 20),
                      suffixIcon: IconButton(
                        tooltip: 'Copy tracking number',
                        icon: const Icon(Icons.copy_rounded, size: 18),
                        onPressed: () {
                          Clipboard.setData(
                            ClipboardData(text: trackingCtrl.text.trim()),
                          );
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Tracking number copied!'),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Quick ETA chips + custom field
                  const Text(
                    'Estimated Delivery (ETA)',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: etaPresets
                        .map(
                          (preset) => ChoiceChip(
                            label: Text(preset),
                            selected: etaCtrl.text.trim() == preset,
                            onSelected: (_) =>
                                setModalState(() => etaCtrl.text = preset),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: etaCtrl,
                    onChanged: (_) => setModalState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Custom ETA',
                      prefixIcon: Icon(Icons.schedule_outlined, size: 20),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Quick customer note chips + field
                  const Text(
                    'Timeline Note (optional)',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: notePresets
                        .map(
                          (preset) => ActionChip(
                            label: Text(
                              preset,
                              style: const TextStyle(fontSize: 11.5),
                            ),
                            onPressed: () =>
                                setModalState(() => noteCtrl.text = preset),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: noteCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Custom note for customer',
                      hintText: 'e.g. Dispatched via Delhivery Express',
                      prefixIcon: Icon(Icons.notes_rounded, size: 20),
                    ),
                  ),
                  const SizedBox(height: 16),

                  BuyPrimaryButton(
                    label: 'Save • ${selectedStatus.label} & Notify',
                    icon: Icons.check_rounded,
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
          );
        },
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

  void _openOrderDetailsSheet(BuildContext context, String orderId) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.78,
        minChildSize: 0.45,
        maxChildSize: 0.94,
        builder: (ctx, sc) => Consumer<AppState>(
          builder: (ctx, state, _) {
            final idx = state.orders.indexWhere((x) => x.id == orderId);
            if (idx < 0) {
              return const Center(child: Text('Order no longer exists.'));
            }
            final o = state.orders[idx];
            final tokens = ctx.storeTokens;
            final statusColor = _statusColor(o.status);
            final isReturnOrRefund =
                o.status == OrderStatus.returnRequested ||
                    o.status == OrderStatus.returned ||
                    o.status == OrderStatus.refunded;
            final activeStep =
                isReturnOrRefund ? -1 : o.status.trackingStepIndex;
            final nextStageLabel = switch (o.status) {
              OrderStatus.placed => 'Mark as Packed',
              OrderStatus.packed => 'Mark as Shipped',
              OrderStatus.shipped => 'Mark Out for Delivery',
              OrderStatus.outForDelivery => 'Mark as Delivered',
              _ => null,
            };

            return ListView(
              controller: sc,
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            o.id,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          Text(
                            DateFormat('MMM d, yyyy • h:mm a')
                                .format(o.createdAt),
                            style: TextStyle(
                              fontSize: 12,
                              color: tokens.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _OrderStatusBadge(label: o.status.label, color: statusColor),
                  ],
                ),
                const SizedBox(height: 14),

                // Customer & Shipping Card
                ThemeSurfaceCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Customer & Shipping',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${o.userName} • ${o.userEmail}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        o.shippingAddress.formatted,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: tokens.textMuted,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'ETA: ${o.estimatedDelivery} • ${o.paymentMethod}',
                              style: TextStyle(
                                fontSize: 12,
                                color: tokens.textMuted,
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
                                vertical: 3,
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
                    ],
                  ),
                ),

                if (o.returnRequest != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF59E0B).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: const Color(0xFFF59E0B).withValues(alpha: 0.3),
                      ),
                    ),
                    child: Text(
                      'Return Request: ${o.returnRequest!.type.label} (${o.returnRequest!.reason}) — ${o.returnRequest!.status}\n'
                      'Refund to: ${o.returnRequest!.refundToWallet ? 'SnapMart Wallet (Instant)' : 'Original Payment Method'}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFB45309),
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 14),
                const Text(
                  'Fulfillment Progress',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
                ),
                const SizedBox(height: 8),
                if (isReturnOrRefund)
                  Text(
                    'Fulfillment paused/closed — Status: ${o.status.label}',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: statusColor,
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
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Column(
                                children: [
                                  Container(
                                    height: isCurrent ? 7 : 4.5,
                                    margin: EdgeInsets.only(
                                      right:
                                          s < _trackingStages.length - 1 ? 4 : 0,
                                    ),
                                    decoration: BoxDecoration(
                                      color: done
                                          ? statusColor
                                          : tokens.surfaceSubtle,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    stage.$2,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 10,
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

                const SizedBox(height: 12),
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
                          final messenger = ScaffoldMessenger.of(context);
                          await state.advanceOrderStatus(o.id);
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text('${o.id}: $nextStageLabel done!'),
                            ),
                          );
                        },
                      ),
                    OutlinedButton.icon(
                      onPressed: () => _openOrderEditor(context, state, o),
                      icon: const Icon(Icons.edit_outlined, size: 16),
                      label: const Text('Edit / Tracking'),
                    ),
                    if (o.status == OrderStatus.returnRequested)
                      BuyPrimaryButton(
                        label: 'Approve & Refund',
                        icon: Icons.check_circle_outline,
                        compact: true,
                        onPressed: () => state.approveAndRefundReturn(o.id),
                      ),
                  ],
                ),

                const SizedBox(height: 16),
                Text(
                  'Order Items (${o.items.length})',
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 8),
                ThemeSurfaceCard(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      ...o.items.map(
                        (item) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 44,
                                height: 44,
                                child: ProductVisual(
                                  product: item.product,
                                  borderRadius: 8,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.product.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13,
                                      ),
                                    ),
                                    Text(
                                      '${item.quantity} × ${state.formatPrice(item.product.price)} • ${item.selectedVariant}',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: tokens.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                state.formatPrice(item.lineTotal),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const Divider(height: 18),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Order Total',
                            style: TextStyle(fontWeight: FontWeight.w900),
                          ),
                          Text(
                            state.formatPrice(o.total),
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 16,
                              color: tokens.buyActionColor,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                if (o.history.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(
                    'Timeline (${o.history.length})',
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...o.history.reversed.map((event) {
                    final evColor = _statusColor(event.status);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            margin: const EdgeInsets.only(top: 5, right: 10),
                            decoration: BoxDecoration(
                              color: evColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${event.status.label} • ${DateFormat('MMM d, h:mm a').format(event.timestamp)}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  event.note,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: tokens.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ],
            );
          },
        ),
      ),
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
                  'Orders & Tracking',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                ),
                Text(
                  'Tap any order to view full items, address & timeline',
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
            height: 40,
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
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
                    itemCount: orders.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                      final o = orders[i];
                      final statusColor = _statusColor(o.status);
                      final nextStageLabel = switch (o.status) {
                        OrderStatus.placed => 'Mark Packed',
                        OrderStatus.packed => 'Mark Shipped',
                        OrderStatus.shipped => 'Out for Delivery',
                        OrderStatus.outForDelivery => 'Mark Delivered',
                        _ => null,
                      };

                      return ThemeSurfaceCard(
                        padding: const EdgeInsets.all(14),
                        onTap: () => _openOrderDetailsSheet(context, o.id),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Row 1: Order ID + Status Badge
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    o.id,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 15,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                _OrderStatusBadge(
                                  label: o.status.label,
                                  color: statusColor,
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            // Row 2: Customer + Date
                            Text(
                              '${o.userName} • ${DateFormat('MMM d, h:mm a').format(o.createdAt)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: tokens.textMuted,
                              ),
                            ),
                            const SizedBox(height: 8),
                            // Row 3: Compact Item Summary + Total
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    _itemSummary(o),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  state.formatPrice(o.total),
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            // Row 4: Clean Action Strip
                            Row(
                              children: [
                                if (o.status == OrderStatus.returnRequested)
                                  Expanded(
                                    child: BuyPrimaryButton(
                                      label: 'Review Return',
                                      compact: true,
                                      onPressed: () =>
                                          _openOrderDetailsSheet(context, o.id),
                                    ),
                                  )
                                else if (nextStageLabel != null)
                                  Expanded(
                                    child: BuyPrimaryButton(
                                      label: nextStageLabel,
                                      compact: true,
                                      onPressed: () async {
                                        final messenger =
                                            ScaffoldMessenger.of(context);
                                        await state.advanceOrderStatus(o.id);
                                        messenger.showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              '${o.id}: $nextStageLabel done!',
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  )
                                else
                                  Expanded(
                                    child: Text(
                                      o.trackingNumber,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: tokens.textMuted,
                                      ),
                                    ),
                                  ),
                                const SizedBox(width: 8),
                                OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    visualDensity: VisualDensity.compact,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 8,
                                    ),
                                  ),
                                  onPressed: () =>
                                      _openOrderDetailsSheet(context, o.id),
                                  child: const Text(
                                    'Details',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12.5,
                                    ),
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
      ),
    );
  }
}

class _OrderStatusBadge extends StatelessWidget {
  const _OrderStatusBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontWeight: FontWeight.w800,
          fontSize: 10.5,
          color: color,
        ),
      ),
    );
  }
}
