import 'package:flutter/material.dart';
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
                    hintText: 'e.g. Dispatched via DHL Express',
                  ),
                ),
                const SizedBox(height: 14),
                BuyPrimaryButton(
                  label: 'Save & Notify Customer',
                  onPressed: () async {
                    await state.updateOrderAdmin(
                      order.id,
                      status: selectedStatus,
                      trackingNumber: trackingCtrl.text,
                      estimatedDelivery: etaCtrl.text,
                      customNote: noteCtrl.text,
                    );
                    if (!ctx.mounted) return;
                    Navigator.pop(ctx);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final tokens = context.storeTokens;

    final orders = state.orders.where((o) {
      switch (_filter) {
        case 'Active':
          return o.status != OrderStatus.delivered &&
              o.status != OrderStatus.refunded;
        case 'Delivered':
          return o.status == OrderStatus.delivered;
        case 'Returns':
          return o.returnRequest != null;
        case 'Refunded':
          return o.status == OrderStatus.refunded;
        default:
          return true;
      }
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
                  'Fulfillment & Returns',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                ),
                Text(
                  'Update live shipping stages, carrier info & approve refunds',
                  style: TextStyle(fontSize: 12, color: tokens.textMuted),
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
                ? const Center(child: Text('No orders match this filter.'))
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 110),
                    itemCount: orders.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                      final o = orders[i];
                      final nextStageLabel = switch (o.status) {
                        OrderStatus.placed => 'Mark as Packed',
                        OrderStatus.packed => 'Mark as Shipped',
                        OrderStatus.shipped => 'Mark as Out for Delivery',
                        OrderStatus.outForDelivery => 'Mark as Delivered',
                        _ => null,
                      };
                      const trackingStages = [
                        'Placed',
                        'Packed',
                        'Shipped',
                        'Out for Delivery',
                        'Delivered',
                      ];
                      final activeStep = o.status.trackingStepIndex;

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
                                    color: tokens.surfaceSubtle,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    o.status.label,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${o.items.length} item(s) • ${state.formatPrice(o.total)} • ${o.paymentMethod} • ${o.trackingNumber}\n'
                              'ETA: ${o.estimatedDelivery} • ${o.shippingAddress.formatted}',
                              style: TextStyle(
                                fontSize: 12,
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
                            if (o.history.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                'Latest update: ${o.history.last.note}',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: tokens.secondaryAccent,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                            if (o.returnRequest != null) ...[
                              const SizedBox(height: 8),
                              Text(
                                'Return Request: ${o.returnRequest!.type.label} (${o.returnRequest!.reason}) — ${o.returnRequest!.status}',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFFF59E0B),
                                ),
                              ),
                            ],
                            const SizedBox(height: 8),
                            Row(
                              children: List.generate(trackingStages.length, (s) {
                                final done = s <= activeStep;
                                return Expanded(
                                  child: Column(
                                    children: [
                                      Container(
                                        height: 4,
                                        margin: EdgeInsets.only(
                                          right: s < trackingStages.length - 1 ? 3 : 0,
                                        ),
                                        decoration: BoxDecoration(
                                          color: done
                                              ? tokens.buyActionColor
                                              : tokens.surfaceSubtle,
                                          borderRadius: BorderRadius.circular(2),
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        trackingStages[s],
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 8.5,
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
                                );
                              }),
                            ),
                            const SizedBox(height: 10),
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
                                  icon: const Icon(Icons.edit_outlined, size: 16),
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
