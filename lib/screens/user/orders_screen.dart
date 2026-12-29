import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../services/app_state.dart';
import '../../services/invoice_pdf.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/motion_kit.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  String _filter = 'All';

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final tokens = context.storeTokens;
    final allOrders = state.currentUserOrders;
    final orders = allOrders.where((o) {
      switch (_filter) {
        case 'Active':
          return o.status != OrderStatus.delivered &&
              o.status != OrderStatus.refunded &&
              o.status != OrderStatus.returned;
        case 'Delivered':
          return o.status == OrderStatus.delivered;
        case 'Returns':
          return o.returnRequest != null ||
              o.status == OrderStatus.returnRequested ||
              o.status == OrderStatus.returned ||
              o.status == OrderStatus.refunded;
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
                Text(
                  'Live Orders & Returns',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: tokens.textPrimary,
                  ),
                ),
                Text(
                  'Real-time shipment tracking & hassle-free 1-tap returns',
                  style: TextStyle(fontSize: 12.5, color: tokens.textMuted),
                ),
              ],
            ),
          ),
          if (allOrders.isNotEmpty)
            SizedBox(
              height: 40,
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                children: ['All', 'Active', 'Delivered', 'Returns']
                    .map(
                      (f) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: LiquidTouchSurface(
                          mode: LiquidTouchMode.pill,
                          borderRadius: 20,
                          enableHaptic: false,
                          child: ChoiceChip(
                            label: Text(f),
                            selected: _filter == f,
                            onSelected: (_) => setState(() => _filter = f),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          const SizedBox(height: 4),
          Expanded(
            child: orders.isEmpty
                ? Center(
                    child: Text(
                      allOrders.isEmpty
                          ? 'No orders placed yet.'
                          : 'No orders match "$_filter".',
                      style: TextStyle(color: tokens.textMuted),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 110),
                    itemCount: orders.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (_, i) {
                      final order = orders[i];
                      return StaggeredFadeSlide(
                        index: i,
                        child: _OrderTrackingCard(order: order),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _OrderTrackingCard extends StatefulWidget {
  const _OrderTrackingCard({required this.order});

  final OrderModel order;

  @override
  State<_OrderTrackingCard> createState() => _OrderTrackingCardState();
}

class _OrderTrackingCardState extends State<_OrderTrackingCard> {
  bool _showTimeline = false;

  static const _stages = [
    ('Placed', Icons.receipt_long_rounded),
    ('Packed', Icons.inventory_2_outlined),
    ('Shipped', Icons.local_shipping_outlined),
    ('Out for Delivery', Icons.delivery_dining_rounded),
    ('Delivered', Icons.check_circle_outline_rounded),
  ];

  void _openReturnModal(BuildContext context, OrderModel order) {
    ReturnType type = ReturnType.returnItem;
    bool refundToWallet = true;
    String reason = 'Size or fit didn’t match';
    final detailsCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    const reasons = [
      'Size or fit didn’t match',
      'Changed my mind',
      'Item arrived damaged',
      'Received wrong variant',
    ];

    showModalBottomSheet<void>(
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
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Hassle-Free Return • ${order.id}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Refund amount: ${context.read<AppState>().formatPrice(order.total)} • Free doorstep pickup',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: Color(0xFF10B981),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: ReturnType.values
                      .map(
                        (t) => ChoiceChip(
                          label: Text(t.label),
                          selected: type == t,
                          onSelected: (_) => setModalState(() => type = t),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Refund Destination',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    ChoiceChip(
                      avatar: const Icon(
                        Icons.account_balance_wallet_rounded,
                        size: 16,
                      ),
                      label: const Text('SnapMart Wallet (Instant)'),
                      selected: refundToWallet,
                      onSelected: (_) =>
                          setModalState(() => refundToWallet = true),
                    ),
                    ChoiceChip(
                      avatar: const Icon(Icons.credit_card_rounded, size: 16),
                      label: const Text('Original Payment Method'),
                      selected: !refundToWallet,
                      onSelected: (_) =>
                          setModalState(() => refundToWallet = false),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: reason,
                  decoration: const InputDecoration(labelText: 'Reason'),
                  items: reasons
                      .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setModalState(() => reason = v);
                  },
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: detailsCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Additional notes (optional)',
                    hintText: 'Pickup window or exchange preference...',
                  ),
                  validator: (v) =>
                      (v != null && v.length > 200) ? 'Keep under 200 chars' : null,
                ),
                const SizedBox(height: 14),
                BuyPrimaryButton(
                  label: 'Submit ${type.label}',
                  onPressed: () async {
                    if (!(formKey.currentState?.validate() ?? false)) return;
                    await context.read<AppState>().requestOrderReturn(
                          orderId: order.id,
                          type: type,
                          reason: reason,
                          details: detailsCtrl.text,
                          refundToWallet: refundToWallet,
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
    final order = widget.order;
    final state = context.watch<AppState>();
    final tokens = context.storeTokens;
    final activeStep = order.status.trackingStepIndex;
    final isReturnLifecycle =
        order.status == OrderStatus.returnRequested ||
        order.status == OrderStatus.returned ||
        order.status == OrderStatus.refunded;
    final canAdvance = !isReturnLifecycle && order.status != OrderStatus.delivered;

    return ThemeSurfaceCard(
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
                      '${order.id} • ${order.status.label}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                      ),
                    ),
                    GestureDetector(
                      onTap: () {
                        Clipboard.setData(
                          ClipboardData(text: order.trackingNumber),
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Tracking ID ${order.trackingNumber} copied!',
                            ),
                          ),
                        );
                      },
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              '${order.estimatedDelivery} • ${order.trackingNumber}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: tokens.textMuted,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.copy_rounded,
                            size: 13,
                            color: tokens.textMuted,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                state.formatPrice(order.total),
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Real-Time Tracking Progress Bar
          Row(
            children: List.generate(_stages.length, (i) {
              final done = i <= activeStep;
              final isCurrent = i == activeStep && canAdvance;
              final barColor = isReturnLifecycle
                  ? const Color(0xFFF59E0B)
                  : tokens.buyActionColor;

              return Expanded(
                child: Column(
                  children: [
                    Row(
                      children: [
                        if (i > 0)
                          Expanded(
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 350),
                              height: 3,
                              color: i <= activeStep
                                  ? barColor
                                  : tokens.surfaceSubtle,
                            ),
                          ),
                        PulsingBeacon(
                          size: isCurrent ? 38 : 26,
                          active: isCurrent,
                          color: tokens.secondaryAccent,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 350),
                            width: isCurrent ? 28 : 24,
                            height: isCurrent ? 28 : 24,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: done ? barColor : tokens.surfaceSubtle,
                              border: isCurrent
                                  ? Border.all(
                                      color: tokens.secondaryAccent,
                                      width: 2,
                                    )
                                  : null,
                            ),
                            child: Icon(
                              _stages[i].$2,
                              size: 13,
                              color: done
                                  ? (isReturnLifecycle
                                      ? Colors.black
                                      : tokens.buyActionForeground)
                                  : tokens.textMuted,
                            ),
                          ),
                        ),
                        if (i < _stages.length - 1)
                          Expanded(
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 350),
                              height: 3,
                              color: i < activeStep
                                  ? barColor
                                  : tokens.surfaceSubtle,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      _stages[i].$1,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: done ? FontWeight.w800 : FontWeight.w500,
                        color: done ? tokens.textPrimary : tokens.textMuted,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ),

          const SizedBox(height: 12),
          // Ordered Items summary
          ...order.items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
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
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                        Text(
                          '${item.quantity} × ${item.selectedVariant}',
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
            ),
          ),

          if (order.returnRequest != null) ...[
            const SizedBox(height: 8),
            GlassContainer(
              padding: const EdgeInsets.all(10),
              child: Row(
                children: [
                  Icon(
                    order.status == OrderStatus.refunded
                        ? Icons.check_circle_rounded
                        : Icons.assignment_return_outlined,
                    color: order.status == OrderStatus.refunded
                        ? const Color(0xFF10B981)
                        : const Color(0xFFF59E0B),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${order.returnRequest!.id} • ${order.returnRequest!.type.label}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 12.5,
                          ),
                        ),
                        Text(
                          'Status: ${order.returnRequest!.status} • ${order.returnRequest!.reason}',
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
            ),
          ],

          // Expandable Full Shipment Timeline
          if (order.history.isNotEmpty) ...[
            const SizedBox(height: 6),
            InkWell(
              onTap: () => setState(() => _showTimeline = !_showTimeline),
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Latest: ${order.history.last.note} (${DateFormat.jm().format(order.history.last.timestamp)})',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: tokens.textMuted,
                        ),
                      ),
                    ),
                    Icon(
                      _showTimeline
                          ? Icons.expand_less_rounded
                          : Icons.expand_more_rounded,
                      size: 18,
                      color: tokens.textMuted,
                    ),
                  ],
                ),
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
              child: !_showTimeline
                  ? const SizedBox.shrink()
                  : Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Column(
                        children: order.history.reversed.map((ev) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.circle,
                                  size: 8,
                                  color: tokens.buyActionColor,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    '${ev.status.label}: ${ev.note} • ${DateFormat.MMMd().add_jm().format(ev.timestamp)}',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: tokens.textPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ),
            ),
          ],

          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (order.status == OrderStatus.placed ||
                  order.status == OrderStatus.packed)
                OutlinedButton.icon(
                  onPressed: () async {
                    bool refundToWallet = true;
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => StatefulBuilder(
                        builder: (ctx, setDialogState) => AlertDialog(
                          title: Text('Cancel ${order.id}?'),
                          content: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Items will be restocked and ${state.formatPrice(order.total)} will be refunded:',
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  ChoiceChip(
                                    label: const Text('SnapMart Wallet (Instant)'),
                                    selected: refundToWallet,
                                    onSelected: (_) => setDialogState(
                                      () => refundToWallet = true,
                                    ),
                                  ),
                                  ChoiceChip(
                                    label: const Text('Original Payment'),
                                    selected: !refundToWallet,
                                    onSelected: (_) => setDialogState(
                                      () => refundToWallet = false,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx, false),
                              child: const Text('Keep Order'),
                            ),
                            ElevatedButton(
                              onPressed: () => Navigator.pop(ctx, true),
                              child: const Text('Cancel Order'),
                            ),
                          ],
                        ),
                      ),
                    );
                    if (confirm == true) {
                      await state.cancelOrder(
                        order.id,
                        refundToWallet: refundToWallet,
                      );
                    }
                  },
                  icon: const Icon(
                    Icons.cancel_outlined,
                    size: 17,
                    color: Color(0xFFEF4444),
                  ),
                  label: const Text(
                    'Cancel Order',
                    style: TextStyle(color: Color(0xFFEF4444)),
                  ),
                ),
              if (order.status == OrderStatus.delivered &&
                  order.returnRequest == null)
                OutlinedButton.icon(
                  onPressed: () => _openReturnModal(context, order),
                  icon: const Icon(Icons.assignment_return_outlined, size: 17),
                  label: const Text('Return / Exchange / Refund'),
                ),
              if (order.status == OrderStatus.delivered ||
                  order.status == OrderStatus.refunded)
                OutlinedButton.icon(
                  onPressed: () {
                    final added = state.reorderItems(order);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          added > 0
                              ? 'Added $added item(s) back to your bag!'
                              : 'Items from this order are currently out of stock.',
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.replay_rounded, size: 17),
                  label: const Text('Buy Again'),
                ),
              OutlinedButton.icon(
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  final navigator = Navigator.of(context);
                  const currency = 'INR';
                  final storeName = state.storeName;
                  final filename = 'SnapMart_Receipt_${order.id}.pdf';
                  try {
                    if (kIsWeb) {
                      final bytes = await buildOrderInvoicePdf(
                        order,
                        storeName: storeName,
                        currency: currency,
                      );
                      await Printing.sharePdf(
                        bytes: bytes,
                        filename: filename,
                      );
                      messenger.showSnackBar(
                        SnackBar(content: Text('Receipt $filename downloaded!')),
                      );
                    } else {
                      await navigator.push(
                        MaterialPageRoute<void>(
                          builder: (_) => _ReceiptPreviewScreen(
                            order: order,
                            storeName: storeName,
                            currency: currency,
                            filename: filename,
                          ),
                        ),
                      );
                    }
                  } catch (e) {
                    messenger.showSnackBar(
                      SnackBar(content: Text('Could not generate receipt: $e')),
                    );
                  }
                },
                icon: const Icon(Icons.download_rounded, size: 17),
                label: const Text('Download Receipt'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ReceiptPreviewScreen extends StatelessWidget {
  const _ReceiptPreviewScreen({
    required this.order,
    required this.storeName,
    required this.currency,
    required this.filename,
  });

  final OrderModel order;
  final String storeName;
  final String currency;
  final String filename;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Receipt • ${order.id}'),
        actions: [
          IconButton(
            tooltip: 'Save as PDF',
            icon: const Icon(Icons.download_rounded),
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              try {
                await Printing.layoutPdf(
                  name: filename,
                  onLayout: (_) => buildOrderInvoicePdf(
                    order,
                    storeName: storeName,
                    currency: currency,
                  ),
                );
              } catch (e) {
                messenger.showSnackBar(
                  SnackBar(content: Text('Could not save PDF: $e')),
                );
              }
            },
          ),
          IconButton(
            tooltip: 'Share PDF',
            icon: const Icon(Icons.share_rounded),
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              try {
                final bytes = await buildOrderInvoicePdf(
                  order,
                  storeName: storeName,
                  currency: currency,
                );
                await Printing.sharePdf(bytes: bytes, filename: filename);
              } catch (e) {
                messenger.showSnackBar(
                  SnackBar(content: Text('Could not share PDF: $e')),
                );
              }
            },
          ),
        ],
      ),
      body: PdfPreview(
        build: (_) => buildOrderInvoicePdf(
          order,
          storeName: storeName,
          currency: currency,
        ),
        pdfFileName: filename,
        allowPrinting: true,
        allowSharing: true,
        canChangePageFormat: false,
        canChangeOrientation: false,
        canDebug: false,
      ),
    );
  }
}
