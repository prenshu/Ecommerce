import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../services/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/motion_kit.dart';
import 'product_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.onOpenSearch,
    required this.onOpenCart,
    required this.onOpenNotifications,
    required this.onOpenSupport,
  });

  final void Function({bool startVoice, bool startImage}) onOpenSearch;
  final VoidCallback onOpenCart;
  final VoidCallback onOpenNotifications;
  final VoidCallback onOpenSupport;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _heroController = PageController(viewportFraction: 0.92);
  final _scrollController = ScrollController();
  final _showScrollTop = ValueNotifier<bool>(false);
  int _heroPage = 0;
  String _selectedCategory = 'All';

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final shouldShow = _scrollController.offset > 420;
    if (_showScrollTop.value != shouldShow) {
      _showScrollTop.value = shouldShow;
    }
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    _showScrollTop.dispose();
    _heroController.dispose();
    super.dispose();
  }

  void _openProduct(Product p, [BuildContext? sourceContext]) {
    final route = sourceContext != null
        ? MotionRoute.containerMorph(
            sourceContext: sourceContext,
            startRadius: context.storeTokens.cardRadius,
            page: ProductDetailScreen(product: p, heroPrefix: 'home'),
          )
        : MotionRoute.slideFade(
            ProductDetailScreen(product: p, heroPrefix: 'home'),
          );
    Navigator.of(context).push(route);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final tokens = context.storeTokens;
    final user = state.currentUser;
    final width = MediaQuery.sizeOf(context).width;
    final crossAxisCount = width > 1050 ? 4 : (width > 700 ? 3 : 2);

    final activeCategory = state.categories.contains(_selectedCategory)
        ? _selectedCategory
        : 'All';

    final filtered = activeCategory == 'All'
        ? state.products
        : state.products
            .where((p) => p.category == activeCategory)
            .toList();

    final featured = state.products.where((p) => p.isFeatured).toList();
    final customBanners = state.activeBanners;
    final heroCount =
        customBanners.isNotEmpty ? customBanners.length : featured.length;
    final flashPromo = state.activeFlashPromo;

    return SafeArea(
      bottom: false,
      child: Stack(
        children: [
          CustomScrollView(
            controller: _scrollController,
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            slivers: [
        // Top Header
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.72, end: 1.0),
                  duration: const Duration(milliseconds: 520),
                  curve: Curves.easeOutBack,
                  builder: (_, s, c) => Transform.scale(scale: s, child: c),
                  child: const SnapMartLogo(size: 40),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.0, end: 1.0),
                    duration: const Duration(milliseconds: 420),
                    curve: Curves.easeOutCubic,
                    builder: (_, t, c) => Opacity(
                      opacity: t,
                      child: Transform.translate(
                        offset: Offset((1 - t) * 14, 0),
                        child: c,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          state.storeName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: tokens.secondaryAccent,
                          ),
                        ),
                        Text(
                          'Hey, ${user?.name.split(' ').first ?? 'Shopper'}',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: tokens.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Notifications bell
                LiquidTouchSurface(
                  mode: LiquidTouchMode.icon,
                  borderRadius: 20,
                  child: IconButton(
                    tooltip: 'Order Notifications',
                    onPressed: widget.onOpenNotifications,
                    icon: AnimatedNumericBadge(
                      count: state.unreadNotificationCount,
                      badgeColor: const Color(0xFFEF4444),
                      child: Icon(
                        Icons.notifications_none_rounded,
                        color: tokens.textPrimary,
                      ),
                    ),
                  ),
                ),
                // Live Cart bag icon with numeric badge
                FlyToBagTarget(
                  child: LiquidTouchSurface(
                    mode: LiquidTouchMode.icon,
                    borderRadius: 20,
                    child: IconButton(
                      tooltip: 'Shopping Bag',
                      onPressed: widget.onOpenCart,
                      icon: AnimatedNumericBadge(
                        count: state.cartCount,
                        child: Icon(
                          Icons.shopping_bag_outlined,
                          color: tokens.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        // Smart Search Bar Shortcut
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: LiquidTouchSurface(
              mode: LiquidTouchMode.pill,
              borderRadius: tokens.buttonRadius,
              onTap: () => widget.onOpenSearch(),
              child: GlassContainer(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                borderRadius: tokens.buttonRadius,
                child: Row(
                  children: [
                    Icon(Icons.search_rounded, color: tokens.textMuted),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Search products, brands, or tags...',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: tokens.textMuted,
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),

        // Hero Carousel (uses Admin CMS Banners when created, else featured items)
        if (heroCount > 0)
          SliverToBoxAdapter(
            child: Column(
              children: [
                const SizedBox(height: 10),
                SizedBox(
                  height: 214,
                  child: PageView.builder(
                    controller: _heroController,
                    itemCount: heroCount,
                    onPageChanged: (i) => setState(() => _heroPage = i),
                    itemBuilder: (_, i) {
                      final isBanner = customBanners.isNotEmpty;
                      final banner = isBanner ? customBanners[i] : null;
                      final item = isBanner ? null : featured[i];

                      return AnimatedBuilder(
                        animation: _heroController,
                        builder: (_, child) {
                          double offset = 0;
                          if (_heroController.hasClients &&
                              _heroController.position.haveDimensions) {
                            offset = (_heroController.page ?? _heroPage.toDouble()) - i;
                          }
                          final dist = offset.abs().clamp(0.0, 1.0);
                          final scale = (1 - dist * 0.08).clamp(0.90, 1.0);
                          final dy = dist * 8.0;
                          final opacity = (1 - dist * 0.22).clamp(0.75, 1.0);
                          return Opacity(
                            opacity: opacity,
                            child: Transform(
                              alignment: Alignment.center,
                              transform: Matrix4.identity()
                                ..translateByDouble(0.0, dy, 0.0, 1.0)
                                ..scaleByDouble(scale, scale, 1.0, 1.0),
                              child: child,
                            ),
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 5),
                          child: TactilePressWrapper(
                            onTap: () {
                              if (banner != null) {
                                final linked = banner.targetProductId == null
                                    ? null
                                    : state.products
                                          .where(
                                            (p) => p.id == banner.targetProductId,
                                          )
                                          .firstOrNull;
                                if (linked != null) {
                                  _openProduct(linked);
                                } else {
                                  setState(
                                    () => _selectedCategory =
                                        banner.targetCategory,
                                  );
                                }
                              } else if (item != null) {
                                _openProduct(item);
                              }
                            },
                            child: ThemeSurfaceCard(
                              padding: const EdgeInsets.all(14),
                              child: Row(
                                children: [
                                  Expanded(
                                    flex: 6,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: tokens.surfaceSubtle,
                                            borderRadius: BorderRadius.circular(
                                              20,
                                            ),
                                          ),
                                          child: Text(
                                            banner != null
                                                ? banner.badge
                                                : 'FEATURED • ${item!.deliveryTag}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w800,
                                              color: tokens.textPrimary,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Flexible(
                                          child: Text(
                                            banner != null
                                                ? banner.title
                                                : item!.name,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w900,
                                              color: tokens.textPrimary,
                                              height: 1.15,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          banner != null
                                              ? banner.subtitle
                                              : state.formatPrice(item!.price),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: banner != null ? 12 : 15.5,
                                            fontWeight: FontWeight.w900,
                                            color: tokens.secondaryAccent,
                                          ),
                                        ),
                                        const Spacer(),
                                        const SizedBox(height: 4),
                                        BuyPrimaryButton(
                                          label: banner != null
                                              ? 'Explore'
                                              : (item!.variants.length > 1
                                                  ? 'Choose'
                                                  : 'Buy Now'),
                                          compact: true,
                                          onPressed: () {
                                            if (banner != null) {
                                              setState(
                                                () => _selectedCategory =
                                                    banner.targetCategory,
                                              );
                                            } else if (item != null) {
                                              if (item.variants.length > 1) {
                                                _openProduct(item);
                                              } else {
                                                state.addToCart(
                                                  item,
                                                  showPopup: false,
                                                );
                                                widget.onOpenCart();
                                              }
                                            }
                                          },
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    flex: 5,
                                    child: SizedBox.expand(
                                      child: banner != null
                                          ? ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(14),
                                              child: Image.network(
                                                banner.imageUrl,
                                                fit: BoxFit.cover,
                                                errorBuilder: (_, _, _) =>
                                                    Container(
                                                  color: tokens.productImageStage,
                                                  child: const Icon(
                                                    Icons.campaign_rounded,
                                                    size: 40,
                                                  ),
                                                ),
                                              ),
                                            )
                                          : ProductVisual(
                                              product: item!,
                                              borderRadius: 14,
                                            ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    heroCount,
                    (i) => AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: _heroPage == i ? 20 : 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: _heroPage == i
                            ? tokens.buyActionColor
                            : tokens.textMuted.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

        // Dynamic Flash Deal + Promo Code Banner (uses buyGradient on gradient themes)
        if (flashPromo != null)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
              child: Builder(
                builder: (_) {
                  final grad = tokens.buyGradient;
                  final onGrad = grad != null;
                  final content = Row(
                    children: [
                      PulsingBeacon(
                        size: 44,
                        color: onGrad
                            ? tokens.buyActionForeground
                            : tokens.ratingBadgeColor,
                        child: Container(
                          padding: const EdgeInsets.all(9),
                          decoration: BoxDecoration(
                            color: onGrad
                                ? tokens.buyActionForeground
                                    .withValues(alpha: 0.16)
                                : tokens.ratingBadgeColor
                                    .withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.local_fire_department_rounded,
                            color: onGrad
                                ? tokens.buyActionForeground
                                : tokens.ratingBadgeColor,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _PromoCountdownText(
                              title: flashPromo.title,
                              expiresAt: flashPromo.expiresAt,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: onGrad
                                    ? tokens.buyActionForeground
                                    : tokens.textPrimary,
                              ),
                            ),
                            Text(
                              'Tap to copy ${flashPromo.code} for '
                              '${flashPromo.discountType == PromoDiscountType.percent ? '${flashPromo.value.toStringAsFixed(0)}% off' : '${state.formatPrice(flashPromo.value)} off'}',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: onGrad
                                    ? tokens.buyActionForeground
                                        .withValues(alpha: 0.85)
                                    : tokens.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      ActionChip(
                        backgroundColor: onGrad
                            ? tokens.buyActionForeground.withValues(alpha: 0.18)
                            : null,
                        side: onGrad
                            ? BorderSide(
                                color: tokens.buyActionForeground
                                    .withValues(alpha: 0.45),
                              )
                            : null,
                        label: Text(
                          flashPromo.code,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 11,
                            color: onGrad ? tokens.buyActionForeground : null,
                          ),
                        ),
                        onPressed: () {
                          Clipboard.setData(
                            ClipboardData(text: flashPromo.code),
                          );
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Promo code ${flashPromo.code} copied!',
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  );
                  if (grad != null) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        gradient: grad,
                        borderRadius: BorderRadius.circular(tokens.cardRadius),
                        boxShadow: [
                          BoxShadow(
                            color: grad.colors.last.withValues(alpha: 0.25),
                            blurRadius: 14,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: content,
                    );
                  }
                  return GlassContainer(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: content,
                  );
                },
              ),
            ),
          ),

        // Category Filter Pills
        SliverToBoxAdapter(
          child: SizedBox(
            height: 46,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: state.categories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final cat = state.categories[i];
                final selected = _selectedCategory == cat;
                return LiquidTouchSurface(
                  mode: LiquidTouchMode.pill,
                  borderRadius: 20,
                  enableHaptic: false,
                  child: AnimatedScale(
                    scale: selected ? 1.04 : 1.0,
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOutBack,
                    child: ChoiceChip(
                      label: Text(
                        cat,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: selected
                              ? tokens.buyActionForeground
                              : tokens.textPrimary,
                        ),
                      ),
                      selected: selected,
                      selectedColor: tokens.buyActionColor,
                      backgroundColor: tokens.surfaceCard,
                      side: BorderSide(
                        color: selected ? tokens.buyActionColor : tokens.borderColor,
                        width: tokens.borderWidth,
                      ),
                      onSelected: (_) {
                        HapticFeedback.selectionClick();
                        setState(() => _selectedCategory = cat);
                      },
                    ),
                  ),
                );
              },
            ),
          ),
        ),

        // Section Heading
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Row(
              children: [
                const SnapMartLogo(size: 40),
                const SizedBox(width: 10),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 240),
                    layoutBuilder: (cur, prev) => Stack(
                      alignment: Alignment.centerLeft,
                      children: [...prev, ?cur],
                    ),
                    child: Text(
                      _selectedCategory == 'All'
                          ? 'Curated For You (${filtered.length})'
                          : '$_selectedCategory (${filtered.length})',
                      key: ValueKey('$_selectedCategory-${filtered.length}'),
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        color: tokens.textPrimary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        // Product Grid with Smooth Skeleton Handoff
        if (state.isLoadingProducts && filtered.isEmpty)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
            sliver: SliverGrid(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossAxisCount,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.67,
              ),
              delegate: SliverChildBuilderDelegate(
                (_, _) => const ProductCardSkeleton(),
                childCount: 6,
              ),
            ),
          )
        else if (filtered.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 110),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.storefront_outlined,
                      size: 56,
                      color: tokens.textMuted,
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'No products available yet',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Products added by Admin will appear here live.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: tokens.textMuted),
                    ),
                  ],
                ),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
            sliver: SliverGrid(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossAxisCount,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.67,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final product = filtered[index];
                  return ScrollWaveCard(
                    index: index,
                    child: Builder(
                      builder: (cardCtx) => ProductCard(
                        product: product,
                        heroPrefix: 'home',
                        onTap: () => _openProduct(product, cardCtx),
                      ),
                    ),
                  );
                },
                childCount: filtered.length,
              ),
            ),
          ),
      ],
      ),
          AnimatedPositioned(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            left: 16,
            bottom: state.comparedProducts.isNotEmpty ? 152 : 94,
            child: ValueListenableBuilder<bool>(
              valueListenable: _showScrollTop,
              builder: (_, show, _) => IgnorePointer(
                ignoring: !show,
                child: AnimatedScale(
                  scale: show ? 1.0 : 0.6,
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOutBack,
                  child: AnimatedOpacity(
                    opacity: show ? 1.0 : 0.0,
                    duration: const Duration(milliseconds: 180),
                    child: GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        if (_scrollController.hasClients) {
                          _scrollController.animateTo(
                            0,
                            duration: const Duration(milliseconds: 520),
                            curve: Curves.easeOutCubic,
                          );
                        }
                      },
                      child: GlassContainer(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        borderRadius: 20,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.arrow_upward_rounded,
                              size: 16,
                              color: tokens.textPrimary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Top',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: tokens.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Isolated 1-second ticker so countdown updates never rebuild the entire HomeScreen.
class _PromoCountdownText extends StatefulWidget {
  const _PromoCountdownText({
    required this.title,
    required this.expiresAt,
    required this.style,
  });

  final String title;
  final DateTime expiresAt;
  final TextStyle style;

  @override
  State<_PromoCountdownText> createState() => _PromoCountdownTextState();
}

class _PromoCountdownTextState extends State<_PromoCountdownText> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (MotionConfig.infiniteAnimations) {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _formatDuration(Duration d) {
    final h = d.inHours.toString().padLeft(2, '0');
    final m = (d.inMinutes % 60).toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final diff = widget.expiresAt.difference(DateTime.now());
    final remaining = diff.isNegative ? Duration.zero : diff;
    return Text(
      '${widget.title} • Ends in ${_formatDuration(remaining)}',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: widget.style,
    );
  }
}
