import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../services/app_state.dart';
import '../../services/validators.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/motion_kit.dart';

class CartCheckoutScreen extends StatefulWidget {
  const CartCheckoutScreen({super.key, this.onOrderPlaced});

  final VoidCallback? onOrderPlaced;

  @override
  State<CartCheckoutScreen> createState() => _CartCheckoutScreenState();
}

class _CartCheckoutScreenState extends State<CartCheckoutScreen> {
  final _promoCtrl = TextEditingController();
  String? _appliedPromo;
  bool _inCheckout = false;
  int _checkoutStep = 0;
  bool _expressDelivery = false;
  bool _useRewardPoints = false;
  bool _useWallet = false;
  String _paymentType = 'Card';

  // Address & Card form keys
  final _newAddrFormKey = GlobalKey<FormState>();
  final _addrLabelCtrl = TextEditingController(text: 'Home');
  final _addrNameCtrl = TextEditingController();
  final _addrPhoneCtrl = TextEditingController();
  final _addrStreetCtrl = TextEditingController();
  final _addrCityCtrl = TextEditingController();
  final _addrZipCtrl = TextEditingController();
  String? _selectedAddressId;

  final _cardFormKey = GlobalKey<FormState>();
  final _cardNumCtrl = TextEditingController();
  final _cardExpCtrl = TextEditingController();
  final _cardCvvCtrl = TextEditingController();
  final _cardHolderCtrl = TextEditingController();
  final _cvvFocus = FocusNode();
  bool _cvvFocused = false;
  bool _placingOrder = false;

  late final Listenable _cardListenable;

  @override
  void initState() {
    super.initState();
    _cvvFocus.addListener(() {
      if (mounted) setState(() => _cvvFocused = _cvvFocus.hasFocus);
    });
    _cardListenable = Listenable.merge([
      _cardNumCtrl,
      _cardExpCtrl,
      _cardCvvCtrl,
      _cardHolderCtrl,
    ]);
    final user = context.read<AppState>().currentUser;
    if (user != null) {
      _addrNameCtrl.text = user.name;
      _addrPhoneCtrl.text = user.phone;
      _cardHolderCtrl.text = user.name;
      if (user.addresses.isNotEmpty) {
        final def = user.addresses.firstWhere(
          (a) => a.isDefault,
          orElse: () => user.addresses.first,
        );
        _selectedAddressId = def.id;
      }
    }
  }

  @override
  void dispose() {
    _promoCtrl.dispose();
    _addrLabelCtrl.dispose();
    _addrNameCtrl.dispose();
    _addrPhoneCtrl.dispose();
    _addrStreetCtrl.dispose();
    _addrCityCtrl.dispose();
    _addrZipCtrl.dispose();
    _cardNumCtrl.dispose();
    _cardExpCtrl.dispose();
    _cardCvvCtrl.dispose();
    _cardHolderCtrl.dispose();
    _cvvFocus.dispose();
    super.dispose();
  }

  double _discountFor(double subtotal) {
    if (_appliedPromo == null) return 0;
    return context.read<AppState>().validatePromo(_appliedPromo!, subtotal).discount;
  }

  void _removePromo() {
    final removed = _appliedPromo;
    setState(() {
      _appliedPromo = null;
      _promoCtrl.clear();
    });
    if (removed != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Promo $removed removed.')),
      );
    }
  }

  void _applyPromo() {
    final state = context.read<AppState>();
    final code = _promoCtrl.text.trim().toUpperCase();
    final res = state.validatePromo(code, state.cartSubtotal);
    if (res.error == null && res.promo != null) {
      setState(() => _appliedPromo = res.promo!.code);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Promo ${res.promo!.code} applied (-${state.formatPrice(res.discount)})!',
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.error ?? 'Invalid promo code.')),
      );
    }
  }

  Future<void> _completeOrder() async {
    final state = context.read<AppState>();
    final addresses = state.currentUser?.addresses ?? const [];
    if (addresses.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add a shipping address first.')),
      );
      setState(() => _checkoutStep = 0);
      return;
    }
    final subtotal = state.cartSubtotal;
    final discount = _discountFor(subtotal);
    final afterPromo = (subtotal - discount).clamp(0.0, double.infinity);
    final pointsPreview = _useRewardPoints
        ? state.previewPointsRedemption(afterPromo)
        : (pointsToUse: 0, discountUsd: 0.0);
    final baseShip = subtotal >= state.freeShippingThreshold
        ? 0.0
        : AppState.standardShippingFee;
    final shipping = state.cart.isEmpty
        ? 0.0
        : (_expressDelivery ? AppState.expressShippingFee : baseShip);
    final taxable =
        (afterPromo - pointsPreview.discountUsd).clamp(0.0, double.infinity);
    final tax = taxable * state.taxRate;
    final total = taxable + shipping + tax;
    final walletApplied = _useWallet ? state.previewWalletUsage(total) : 0.0;
    final amountDue = (total - walletApplied).clamp(0.0, double.infinity);
    final coveredByWallet = _useWallet && amountDue <= 0.005;

    if (!coveredByWallet &&
        _paymentType == 'Card' &&
        !(_cardFormKey.currentState?.validate() ?? false)) {
      return;
    }

    // Enforce Two-Factor Authentication verification when enabled in Settings
    if (state.currentUser?.twoFactorEnabled ?? false) {
      final verified = await _verifyTwoFactorCheckout();
      if (!verified || !mounted) return;
    }

    final addr = addresses.firstWhere(
      (a) => a.id == _selectedAddressId,
      orElse: () => addresses.first,
    );

    final digits = _cardNumCtrl.text.replaceAll(RegExp(r'\s+'), '');
    final payLabel = coveredByWallet
        ? 'SnapMart Wallet'
        : (_paymentType == 'Card'
            ? 'Card •••• ${digits.length >= 4 ? digits.substring(digits.length - 4) : '4242'}'
            : _paymentType);

    setState(() => _placingOrder = true);
    final result = await state.placeOrder(
      address: addr,
      paymentMethod: payLabel,
      expressDelivery: _expressDelivery,
      promoCode: _appliedPromo,
      redeemPoints: _useRewardPoints,
      useWallet: _useWallet,
    );
    if (!mounted) return;
    setState(() => _placingOrder = false);

    if (result.error != null || result.order == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.error ?? 'Order failed. Please try again.')),
      );
      return;
    }

    final order = result.order!;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Stack(
          alignment: Alignment.center,
          children: [
            const ConfettiBurstOverlay(height: 120),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.2, end: 1.0),
                  duration: const Duration(milliseconds: 520),
                  curve: Curves.elasticOut,
                  builder: (_, s, child) => Transform.scale(scale: s, child: child),
                  child: const Icon(
                    Icons.check_circle_rounded,
                    color: Color(0xFF10B981),
                    size: 58,
                  ),
                ),
                const SizedBox(height: 10),
                const Text('Order Confirmed!', textAlign: TextAlign.center),
              ],
            ),
          ],
        ),
        content: Text(
          'Order ${order.id} is placed and queued for live tracking.\n'
          'Tracking ID: ${order.trackingNumber}\n'
          'ETA: ${order.estimatedDelivery}'
          '${order.pointsRedeemed > 0 ? '\nRewards redeemed: ${order.pointsRedeemed} pts (-${state.formatPrice(order.pointsDiscount)})' : ''}'
          '${order.walletUsed > 0 ? '\nWallet used: -${state.formatPrice(order.walletUsed)}' : ''}'
          '\nEarn +${(order.total / 100).floor()} SnapMart pts upon delivery!'
          '${(state.currentUser?.emailReceipts ?? false) ? '\nReceipt emailed to ${state.currentUser!.email}' : ''}',
          textAlign: TextAlign.center,
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: BuyPrimaryButton(
              label: 'Track Live Order',
              icon: Icons.local_shipping_outlined,
              onPressed: () {
                state.requestUserTab(2);
                Navigator.pop(ctx);
                Navigator.of(context).popUntil((route) => route.isFirst);
                widget.onOrderPlaced?.call();
              },
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final tokens = context.storeTokens;
    final subtotal = state.cartSubtotal;
    final discount = _discountFor(subtotal);
    final afterPromo = (subtotal - discount).clamp(0.0, double.infinity);
    final pointsPreview = _useRewardPoints
        ? state.previewPointsRedemption(afterPromo)
        : (pointsToUse: 0, discountUsd: 0.0);
    final baseShip = subtotal >= state.freeShippingThreshold
        ? 0.0
        : AppState.standardShippingFee;
    final shipping = state.cart.isEmpty
        ? 0.0
        : (_expressDelivery ? AppState.expressShippingFee : baseShip);
    final taxable =
        (afterPromo - pointsPreview.discountUsd).clamp(0.0, double.infinity);
    final tax = taxable * state.taxRate;
    final total = taxable + shipping + tax;
    final walletApplied = _useWallet ? state.previewWalletUsage(total) : 0.0;
    final amountDue = (total - walletApplied).clamp(0.0, double.infinity);

    return PopScope(
      canPop: !_inCheckout,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _inCheckout) {
          setState(() => _inCheckout = false);
        }
      },
      child: Scaffold(
      appBar: AppBar(
        title: Text(_inCheckout ? 'Secure Checkout' : 'Your Bag (${state.cartCount})'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            if (_inCheckout) {
              setState(() => _inCheckout = false);
            } else {
              Navigator.pop(context);
            }
          },
        ),
      ),
      body: Stack(
        children: [
          const Positioned.fill(
            child: FloatingAmbientBackdrop(subtle: true),
          ),
          state.cart.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.shopping_bag_outlined,
                        size: 64,
                        color: tokens.textMuted,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Your shopping bag is empty',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Explore our multi-theme catalog to add items.',
                        style: TextStyle(color: tokens.textMuted),
                      ),
                    ],
                  ),
                )
              : AnimatedSwitcher(
                  duration: const Duration(milliseconds: 280),
                  child: _inCheckout
                      ? _buildCheckoutFlow(
                          context,
                          state,
                          tokens,
                          total,
                          walletApplied,
                          amountDue,
                        )
                      : _buildCartView(
                          context,
                          state,
                          tokens,
                          subtotal,
                          discount,
                          shipping,
                          tax,
                          total,
                        ),
                ),
        ],
      ),
      ),
    );
  }

  Widget _buildCartView(
    BuildContext context,
    AppState state,
    StoreThemeTokens tokens,
    double subtotal,
    double discount,
    double shipping,
    double tax,
    double total,
  ) {
    final remainingFree = (state.freeShippingThreshold - subtotal).clamp(
      0.0,
      state.freeShippingThreshold,
    );
    final freeProgress =
        (subtotal / state.freeShippingThreshold).clamp(0.0, 1.0);
    final afterPromo = (subtotal - discount).clamp(0.0, double.infinity);
    final pointsPreview = _useRewardPoints
        ? state.previewPointsRedemption(afterPromo)
        : (pointsToUse: 0, discountUsd: 0.0);

    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        // Free shipping progress indicator
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: ThemeSurfaceCard(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    remainingFree == 0
                        ? 'You unlocked FREE standard shipping!'
                        : 'Add ${state.formatPrice(remainingFree)} more for FREE shipping',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: tokens.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: freeProgress,
                      minHeight: 7,
                      backgroundColor: tokens.surfaceSubtle,
                      color: tokens.secondaryAccent,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          sliver: SliverList.separated(
            itemCount: state.cart.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (_, i) {
              final item = state.cart[i];
              final liveProduct = state.liveProductFor(item.product);
              final liveLineTotal = liveProduct.price * item.quantity;
              return Dismissible(
                key: ValueKey('${item.product.id}-${item.selectedVariant}'),
                direction: DismissDirection.endToStart,
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 20),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEF4444),
                    borderRadius: BorderRadius.circular(tokens.cardRadius),
                  ),
                  child: const Icon(Icons.delete_outline, color: Colors.white),
                ),
                onDismissed: (_) => state.removeFromCart(item),
                child: ThemeSurfaceCard(
                  padding: const EdgeInsets.all(10),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 78,
                        height: 78,
                        child: ProductVisual(product: liveProduct),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              liveProduct.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14.5,
                              ),
                            ),
                            Text(
                              '${item.selectedVariant}${liveProduct.stock <= 0 ? ' • Out of stock' : ''}',
                              style: TextStyle(
                                fontSize: 12,
                                color: liveProduct.stock <= 0
                                    ? const Color(0xFFEF4444)
                                    : tokens.textMuted,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              state.formatPrice(liveLineTotal),
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 15,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Row(
                        children: [
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.remove_circle_outline),
                            onPressed: () => state.updateCartQuantity(
                              item,
                              item.quantity - 1,
                            ),
                          ),
                          Text(
                            '${item.quantity}',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.add_circle_outline),
                            onPressed: () => state.updateCartQuantity(
                              item,
                              item.quantity + 1,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),

        // Promo + Summary Footer anchored at bottom when space allows, scrollable when keyboard opens
        SliverFillRemaining(
          hasScrollBody: false,
          child: Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: GlassContainer(
                padding: const EdgeInsets.all(14),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _promoCtrl,
                            decoration: InputDecoration(
                              hintText: 'Enter promo code',
                              isDense: true,
                              suffixIcon: _appliedPromo != null
                                  ? IconButton(
                                      tooltip: 'Remove Promo',
                                      icon: const Icon(
                                        Icons.close_rounded,
                                        size: 18,
                                      ),
                                      onPressed: _removePromo,
                                    )
                                  : null,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        OutlinedButton(
                          onPressed:
                              _appliedPromo != null ? _removePromo : _applyPromo,
                          child: Text(_appliedPromo != null ? 'Remove' : 'Apply'),
                        ),
                        const SizedBox(width: 4),
                        IconButton(
                          tooltip: 'View Available Coupons',
                          onPressed: () =>
                              _showAvailableCouponsSheet(state, subtotal),
                          icon: Icon(
                            Icons.local_offer_outlined,
                            color: tokens.buyActionColor,
                          ),
                        ),
                      ],
                    ),
                    if (_appliedPromo != null) ...[
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: InputChip(
                          avatar: const Icon(
                            Icons.check_circle_rounded,
                            size: 16,
                            color: Color(0xFF10B981),
                          ),
                          label: Text(
                            '$_appliedPromo applied (-${state.formatPrice(discount)})',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          deleteIcon: const Icon(Icons.close_rounded, size: 16),
                          deleteButtonTooltipMessage: 'Remove promo code',
                          onDeleted: _removePromo,
                        ),
                      ),
                    ],
                    if (state.userRewardPoints > 0) ...[
                      const SizedBox(height: 6),
                      Builder(
                        builder: (context) {
                          final maxPts = state.previewPointsRedemption(afterPromo);
                          return SquashSwitchListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            secondary: Icon(
                              Icons.stars_rounded,
                              color: tokens.ratingBadgeColor,
                            ),
                            title: Text(
                              'Use SnapMart Points (${state.userRewardPoints} pts)',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                            subtitle: Text(
                              maxPts.pointsToUse > 0
                                  ? 'Save ${state.formatPrice(maxPts.discountUsd)} using ${maxPts.pointsToUse} pts'
                                  : 'Add items to redeem points',
                              style: const TextStyle(fontSize: 11.5),
                            ),
                            value: _useRewardPoints && maxPts.pointsToUse > 0,
                            onChanged: maxPts.pointsToUse > 0
                                ? (v) => setState(() => _useRewardPoints = v)
                                : null,
                          );
                        },
                      ),
                    ],
                    if (state.userWalletBalance > 0) ...[
                      const SizedBox(height: 4),
                      Builder(
                        builder: (context) {
                          final maxWallet = state.previewWalletUsage(total);
                          return SquashSwitchListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            secondary: const Icon(
                              Icons.account_balance_wallet_rounded,
                              color: Color(0xFF10B981),
                            ),
                            title: Text(
                              'Use SnapMart Wallet (${state.formatPrice(state.userWalletBalance)})',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                            subtitle: Text(
                              maxWallet > 0
                                  ? 'Apply ${state.formatPrice(maxWallet)} toward this order'
                                  : 'Add items to use wallet balance',
                              style: const TextStyle(fontSize: 11.5),
                            ),
                            value: _useWallet && maxWallet > 0,
                            onChanged: maxWallet > 0
                                ? (v) => setState(() => _useWallet = v)
                                : null,
                          );
                        },
                      ),
                    ],
                    const SizedBox(height: 10),
                    _SummaryRow('Subtotal', state.formatPrice(subtotal)),
                    if (discount > 0)
                      _SummaryRow(
                        'Promo ($_appliedPromo)',
                        '-${state.formatPrice(discount)}',
                        highlight: true,
                      ),
                    if (pointsPreview.discountUsd > 0)
                      _SummaryRow(
                        'Rewards (${pointsPreview.pointsToUse} pts)',
                        '-${state.formatPrice(pointsPreview.discountUsd)}',
                        highlight: true,
                      ),
                    _SummaryRow(
                      'Estimated Shipping',
                      shipping == 0 ? 'FREE' : state.formatPrice(shipping),
                    ),
                    _SummaryRow(
                      'Tax (${(state.taxRate * 100).toStringAsFixed(0)}%)',
                      state.formatPrice(tax),
                    ),
                    if (_useWallet && state.previewWalletUsage(total) > 0)
                      _SummaryRow(
                        'SnapMart Wallet',
                        '-${state.formatPrice(state.previewWalletUsage(total))}',
                        highlight: true,
                      ),
                    const Divider(),
                    _SummaryRow(
                      _useWallet && state.previewWalletUsage(total) > 0
                          ? 'Amount Due'
                          : 'Total',
                      state.formatPrice(
                        (total -
                                (_useWallet
                                    ? state.previewWalletUsage(total)
                                    : 0.0))
                            .clamp(0.0, double.infinity),
                      ),
                      bold: true,
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: BuyPrimaryButton(
                        label: 'Proceed to Secure Checkout',
                        icon: Icons.lock_outline_rounded,
                        onPressed: () => setState(() => _inCheckout = true),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCheckoutFlow(
    BuildContext context,
    AppState state,
    StoreThemeTokens tokens,
    double total,
    double walletApplied,
    double amountDue,
  ) {
    final coveredByWallet = _useWallet && amountDue <= 0.005;
    final addresses = state.currentUser?.addresses ?? const [];

    return Stepper(
      currentStep: _checkoutStep,
      onStepTapped: (step) => setState(() => _checkoutStep = step),
      controlsBuilder: (ctx, details) {
        return Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Row(
            children: [
              if (_checkoutStep < 2)
                BuyPrimaryButton(
                  label: 'Continue',
                  onPressed: () {
                    if (_checkoutStep == 0 && addresses.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Please add a shipping address first.'),
                        ),
                      );
                      return;
                    }
                    setState(() => _checkoutStep++);
                  },
                )
              else
                BuyPrimaryButton(
                  label: coveredByWallet
                      ? 'Place Order with Wallet'
                      : 'Pay ${state.formatPrice(amountDue)}',
                  icon: coveredByWallet
                      ? Icons.account_balance_wallet_rounded
                      : Icons.verified_user_outlined,
                  isLoading: _placingOrder,
                  onPressed: _completeOrder,
                ),
              if (_checkoutStep > 0) ...[
                const SizedBox(width: 10),
                TextButton(
                  onPressed: () => setState(() => _checkoutStep--),
                  child: const Text('Back'),
                ),
              ],
            ],
          ),
        );
      },
      steps: [
        // Step 1: Address
        Step(
          title: const Text('Shipping Address'),
          isActive: _checkoutStep >= 0,
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              RadioGroup<String>(
                groupValue: _selectedAddressId,
                onChanged: (v) => setState(() => _selectedAddressId = v),
                child: Column(
                  children: addresses
                      .map(
                        (a) => RadioListTile<String>(
                          value: a.id,
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            '${a.label} • ${a.fullName}',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text('${a.formatted}\n${a.phone}'),
                        ),
                      )
                      .toList(),
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => _openAddAddressDialog(context),
                icon: const Icon(Icons.add_location_alt_outlined),
                label: const Text('Add New Address'),
              ),
            ],
          ),
        ),

        // Step 2: Delivery Speed
        Step(
          title: const Text('Delivery Speed'),
          isActive: _checkoutStep >= 1,
          content: RadioGroup<bool>(
            groupValue: _expressDelivery,
            onChanged: (v) => setState(() => _expressDelivery = v ?? false),
            child: Column(
              children: [
                RadioListTile<bool>(
                  value: false,
                  title: const Text('Standard Delivery (Tomorrow)'),
                  subtitle: Text(
                    state.cartSubtotal >= state.freeShippingThreshold
                        ? 'FREE on this order'
                        : state.formatPrice(AppState.standardShippingFee),
                  ),
                ),
                RadioListTile<bool>(
                  value: true,
                  title: const Text('Hyper-Express Courier (25 mins)'),
                  subtitle: Text(
                    '${state.formatPrice(AppState.expressShippingFee)} • Live rider tracking',
                  ),
                ),
              ],
            ),
          ),
        ),

        // Step 3: Secure Payment
        Step(
          title: const Text('Secure Payment'),
          isActive: _checkoutStep >= 2,
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (walletApplied > 0) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFF10B981).withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.account_balance_wallet_rounded,
                        color: Color(0xFF10B981),
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          coveredByWallet
                              ? 'Full amount (${state.formatPrice(walletApplied)}) covered by SnapMart Wallet!'
                              : '${state.formatPrice(walletApplied)} applied from SnapMart Wallet • Remaining due: ${state.formatPrice(amountDue)}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF065F46),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (!coveredByWallet) ...[
              Wrap(
                spacing: 8,
                children: ['Card', 'Google / Apple Pay', 'Cash on Delivery']
                    .map(
                      (m) => ChoiceChip(
                        label: Text(m),
                        selected: _paymentType == m,
                        onSelected: (_) => setState(() => _paymentType = m),
                      ),
                    )
                    .toList(),
              ),
              if (_paymentType == 'Card') ...[
                const SizedBox(height: 12),
                AnimatedBuilder(
                  animation: _cardListenable,
                  builder: (_, _) => InteractiveCreditCard3D(
                    cardNumber: _cardNumCtrl.text,
                    holderName: _cardHolderCtrl.text,
                    expiry: _cardExpCtrl.text,
                    cvv: _cardCvvCtrl.text,
                    showBack: _cvvFocused,
                  ),
                ),
                const SizedBox(height: 14),
                Form(
                  key: _cardFormKey,
                  child: Column(
                    children: [
                      TextFormField(
                        controller: _cardHolderCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Cardholder Name',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                        validator: Validators.fullName,
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: _cardNumCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Card Number',
                          hintText: '4532 0151 1283 0366',
                          prefixIcon: Icon(Icons.credit_card_rounded),
                        ),
                        validator: Validators.cardNumber,
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _cardExpCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Expiry (MM/YY)',
                                hintText: '12/28',
                              ),
                              validator: Validators.cardExpiry,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextFormField(
                              controller: _cardCvvCtrl,
                              focusNode: _cvvFocus,
                              keyboardType: TextInputType.number,
                              obscureText: true,
                              decoration: const InputDecoration(
                                labelText: 'CVV',
                                hintText: '123',
                              ),
                              validator: Validators.cvv,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ] else
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    _paymentType == 'Cash on Delivery'
                        ? 'Pay conveniently via cash or UPI at your doorstep.'
                        : 'Instant 256-bit tokenized Express Wallet checkout.',
                    style: TextStyle(color: tokens.textMuted),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  void _showAvailableCouponsSheet(AppState state, double subtotal) {
    final promos = state.activePromos;
    final tokens = context.storeTokens;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Available Coupons',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 10),
              if (promos.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Center(
                    child: Text('No active promo codes available right now.'),
                  ),
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: promos.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                      final p = promos[i];
                      final eligible = subtotal >= p.minOrderAmount;
                      final savings = p.computeDiscount(subtotal);
                      final badge = p.discountType == PromoDiscountType.percent
                          ? '${p.value.toStringAsFixed(0)}% OFF'
                          : '${state.formatPrice(p.value)} OFF';
                      return ThemeSurfaceCard(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: tokens.buyActionColor.withValues(
                                  alpha: 0.14,
                                ),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                badge,
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 12,
                                  color: tokens.buyActionColor,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${p.code} • ${p.title}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13.5,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    eligible
                                        ? 'Save ${state.formatPrice(savings)} on this bag!'
                                        : 'Min order ${state.formatPrice(p.minOrderAmount)} (Add ${state.formatPrice(p.minOrderAmount - subtotal)} more)',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: eligible
                                          ? const Color(0xFF10B981)
                                          : tokens.textMuted,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton(
                              onPressed: _appliedPromo == p.code
                                  ? () {
                                      Navigator.pop(ctx);
                                      _removePromo();
                                    }
                                  : (eligible
                                      ? () {
                                          _promoCtrl.text = p.code;
                                          Navigator.pop(ctx);
                                          _applyPromo();
                                        }
                                      : null),
                              child: Text(
                                _appliedPromo == p.code ? 'Remove' : 'Apply',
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
        ),
      ),
    );
  }

  Future<bool> _verifyTwoFactorCheckout() async {
    final state = context.read<AppState>();
    final email = state.currentUser?.email ?? 'your email';
    final otpDispatch = await state.requestTwoFactorEmailOtp();
    if (!mounted) return false;

    final codeCtrl = TextEditingController();
    final key = GlobalKey<FormState>();
    String? serverError = otpDispatch.error;
    bool resending = false;

    final ok = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.mark_email_read_outlined),
              SizedBox(width: 8),
              Expanded(child: Text('Email 2FA Verification')),
            ],
          ),
          content: SingleChildScrollView(
            child: Form(
              key: key,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'A 6-digit verification code was requested for $email. '
                    'Enter the exact code from your email to authorize payment.',
                    style: const TextStyle(fontSize: 12.5),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: codeCtrl,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    decoration: const InputDecoration(
                      labelText: '6-Digit Email Code',
                      hintText: 'Enter 6-digit code',
                    ),
                    onChanged: (_) {
                      if (serverError != null) {
                        setDialogState(() => serverError = null);
                      }
                    },
                    validator: (v) {
                      if (!RegExp(r'^\d{6}$').hasMatch((v ?? '').trim())) {
                        return 'Enter the 6-digit verification code';
                      }
                      return null;
                    },
                  ),
                  if (serverError != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEF4444).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: const Color(0xFFEF4444).withValues(alpha: 0.4),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.error_outline_rounded,
                            size: 16,
                            color: Color(0xFFEF4444),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              serverError!,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFFEF4444),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: resending
                          ? null
                          : () async {
                              final messenger = ScaffoldMessenger.of(context);
                              setDialogState(() => resending = true);
                              final res = await state.requestTwoFactorEmailOtp();
                              if (!ctx.mounted) return;
                              setDialogState(() {
                                resending = false;
                                serverError = res.error;
                              });
                              if (res.emailQueued) {
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Verification code resent to $email.',
                                    ),
                                  ),
                                );
                              }
                            },
                      icon: const Icon(Icons.refresh_rounded, size: 16),
                      label: Text(resending ? 'Sending...' : 'Resend Code'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (!(key.currentState?.validate() ?? false)) return;
                final err = state.verifyTwoFactorEmailOtp(codeCtrl.text);
                if (err != null) {
                  setDialogState(() => serverError = err);
                  return;
                }
                Navigator.pop(ctx, true);
              },
              child: const Text('Verify & Pay'),
            ),
          ],
        ),
      ),
    );
    return ok == true;
  }

  void _openAddAddressDialog(BuildContext context) {
    bool isSaving = false;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('New Shipping Address'),
          content: SingleChildScrollView(
            child: Form(
              key: _newAddrFormKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: _addrLabelCtrl,
                    decoration: const InputDecoration(labelText: 'Label (Home/Work)'),
                    validator: (v) => Validators.requiredField(v, 'Label'),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _addrNameCtrl,
                    decoration: const InputDecoration(labelText: 'Recipient Name'),
                    validator: Validators.fullName,
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _addrPhoneCtrl,
                    keyboardType: TextInputType.phone,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    decoration: const InputDecoration(labelText: 'Phone Number'),
                    validator: (v) => Validators.phone(v, required: true),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _addrStreetCtrl,
                    decoration: const InputDecoration(labelText: 'Street Address'),
                    validator: (v) => Validators.requiredField(v, 'Street'),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _addrCityCtrl,
                          decoration: const InputDecoration(labelText: 'City'),
                          validator: (v) => Validators.requiredField(v, 'City'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextFormField(
                          controller: _addrZipCtrl,
                          decoration: const InputDecoration(labelText: 'ZIP'),
                          validator: Validators.zipCode,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSaving ? null : () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: isSaving
                  ? null
                  : () async {
                      if (!(_newAddrFormKey.currentState?.validate() ?? false)) {
                        return;
                      }
                      setDialogState(() => isSaving = true);
                      try {
                        final state = context.read<AppState>();
                        final id = 'addr-${DateTime.now().millisecondsSinceEpoch}';
                        await state.addAddress(
                          ShippingAddress(
                            id: id,
                            label: _addrLabelCtrl.text.trim(),
                            fullName: _addrNameCtrl.text.trim(),
                            phone: _addrPhoneCtrl.text.trim(),
                            street: _addrStreetCtrl.text.trim(),
                            city: _addrCityCtrl.text.trim(),
                            zipCode: _addrZipCtrl.text.trim(),
                            isDefault: true,
                          ),
                        );
                        if (mounted) {
                          setState(() => _selectedAddressId = id);
                        }
                        if (!ctx.mounted) return;
                        Navigator.pop(ctx);
                      } catch (_) {
                        if (ctx.mounted) {
                          setDialogState(() => isSaving = false);
                        }
                      }
                    },
              child: isSaving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow(
    this.label,
    this.value, {
    this.bold = false,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool bold;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontWeight: bold ? FontWeight.w900 : FontWeight.w600,
      fontSize: bold ? 16 : 13,
      color: highlight ? const Color(0xFF10B981) : null,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [Text(label, style: style), Text(value, style: style)],
      ),
    );
  }
}
