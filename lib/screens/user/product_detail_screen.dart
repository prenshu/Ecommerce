import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../models/models.dart';
import '../../services/app_state.dart';
import '../../services/validators.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/motion_kit.dart';
import 'cart_checkout_screen.dart';

class ProductDetailScreen extends StatefulWidget {
  const ProductDetailScreen({
    super.key,
    required this.product,
    this.heroPrefix = 'home',
  });

  final Product product;
  final String heroPrefix;

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  late String _selectedVariant;
  int _quantity = 1;
  int _galleryPage = 0;
  String _reviewFilter = 'All';
  late final PageController _galleryController;
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _galleryController = PageController();
    _selectedVariant = widget.product.variants.isNotEmpty
        ? widget.product.variants.first
        : 'Standard';
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _galleryController.dispose();
    super.dispose();
  }

  void _openLightbox({
    required List<String> urls,
    String? memoryBase64,
    List<String> memoryImagesBase64 = const [],
    int initialIndex = 0,
  }) {
    final memList = memoryImagesBase64.isNotEmpty
        ? memoryImagesBase64
        : (memoryBase64 != null && memoryBase64.isNotEmpty
            ? [memoryBase64]
            : const <String>[]);
    final total = memList.isNotEmpty
        ? memList.length
        : (urls.isEmpty ? 1 : urls.length);
    final safeInitial = initialIndex.clamp(0, total - 1);
    final controller = PageController(initialPage: safeInitial);
    int current = safeInitial;

    showDialog<void>(
      context: context,
      useSafeArea: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => Dialog.fullscreen(
          backgroundColor: Colors.black,
          child: Stack(
            children: [
              PageView.builder(
                controller: controller,
                itemCount: total,
                onPageChanged: (i) => setDialogState(() => current = i),
                itemBuilder: (_, index) {
                  Widget content;
                  if (memList.isNotEmpty) {
                    content = Image.memory(
                      base64Decode(memList[index]),
                      fit: BoxFit.contain,
                    );
                  } else if (urls.isNotEmpty) {
                    content = ProductVisual.buildImageRef(
                      urls[index],
                      fit: BoxFit.contain,
                      borderRadius: 0,
                      fallback: const Icon(
                        Icons.broken_image_outlined,
                        color: Colors.white54,
                        size: 48,
                      ),
                    );
                  } else {
                    content = const Icon(
                      Icons.image_outlined,
                      color: Colors.white54,
                      size: 64,
                    );
                  }
                  return InteractiveViewer(
                    minScale: 1.0,
                    maxScale: 4.0,
                    child: Center(child: content),
                  );
                },
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      if (total > 1)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${current + 1} / $total',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      const Spacer(),
                      IconButton.filled(
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.black54,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () => Navigator.pop(ctx),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ).whenComplete(controller.dispose);
  }

  String _formatEditWindowLeft(Duration remaining) {
    if (remaining.inHours >= 1) {
      return '${remaining.inHours}h left';
    }
    final mins = remaining.inMinutes.clamp(1, 59);
    return '${mins}m left';
  }

  Future<void> _confirmDeleteReview(
    BuildContext context,
    AppState state,
    ProductReview review,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Review?'),
        content: const Text(
          'Are you sure you want to delete your review? This cannot be undone.',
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
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final err = await state.deleteProductReview(review.id);
    messenger.showSnackBar(
      SnackBar(
        content: Text(err ?? 'Review deleted.'),
      ),
    );
  }

  Future<void> _showWriteReviewModal(
    BuildContext context,
    Product product, {
    ProductReview? existing,
  }) async {
    final isEditing = existing != null;
    int stars = existing?.rating ?? 5;
    final commentCtrl = TextEditingController(text: existing?.comment ?? '');
    final formKey = GlobalKey<FormState>();
    final reviewPhotosBase64 = <String>[...?existing?.allPhotosBase64];
    final picker = ImagePicker();
    const maxPhotos = 5;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        final tokens = ctx.storeTokens;
        return StatefulBuilder(
          builder: (ctx, setModalState) => Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              8,
              20,
              MediaQuery.viewInsetsOf(ctx).bottom + 24,
            ),
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      isEditing ? 'Edit Your Review' : 'Write a Customer Review',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isEditing
                          ? '${_formatEditWindowLeft(existing.editTimeRemaining)} to edit or delete this review.'
                          : 'You can edit or delete your review within 24 hours of posting.',
                      style: TextStyle(fontSize: 11.5, color: tokens.textMuted),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(5, (i) {
                        final active = i < stars;
                        return IconButton(
                          onPressed: () => setModalState(() => stars = i + 1),
                          icon: Icon(
                            active ? Icons.star_rounded : Icons.star_border_rounded,
                            color: const Color(0xFFF59E0B),
                            size: 34,
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: commentCtrl,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Your experience with this item',
                        hintText: 'Share quality, fit, battery, or delivery thoughts...',
                      ),
                      validator: (v) {
                        final req = Validators.requiredField(v, 'Review comment');
                        if (req != null) return req;
                        if (v!.trim().length < 8) {
                          return 'Please write at least 8 characters';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        OutlinedButton.icon(
                          onPressed: reviewPhotosBase64.length >= maxPhotos
                              ? null
                              : () async {
                                  final remaining =
                                      maxPhotos - reviewPhotosBase64.length;
                                  final pickedList = await picker.pickMultiImage(
                                    maxWidth: 720,
                                    imageQuality: 72,
                                  );
                                  if (pickedList.isEmpty) return;
                                  final encoded = <String>[];
                                  for (final file
                                      in pickedList.take(remaining)) {
                                    final bytes = await file.readAsBytes();
                                    encoded.add(base64Encode(bytes));
                                  }
                                  if (!ctx.mounted) return;
                                  setModalState(() {
                                    reviewPhotosBase64.addAll(encoded);
                                  });
                                },
                          icon: const Icon(Icons.add_photo_alternate_outlined, size: 18),
                          label: Text(
                            reviewPhotosBase64.isEmpty
                                ? 'Add Photos (Up to $maxPhotos)'
                                : 'Add More (${reviewPhotosBase64.length}/$maxPhotos)',
                          ),
                        ),
                        const Spacer(),
                        if (reviewPhotosBase64.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: tokens.buyActionColor.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: tokens.buyActionColor.withValues(alpha: 0.4),
                              ),
                            ),
                            child: Text(
                              '${reviewPhotosBase64.length} added',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: tokens.buyActionColor,
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (reviewPhotosBase64.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 88,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: reviewPhotosBase64.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 10),
                          itemBuilder: (_, idx) => _BorderedReviewPhotoTile(
                            base64Data: reviewPhotosBase64[idx],
                            size: 82,
                            tokens: tokens,
                            onTap: () => _openLightbox(
                              urls: const [],
                              memoryImagesBase64: reviewPhotosBase64,
                              initialIndex: idx,
                            ),
                            onRemove: () => setModalState(
                              () => reviewPhotosBase64.removeAt(idx),
                            ),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    BuyPrimaryButton(
                      label: isEditing ? 'Save Changes' : 'Post Review',
                      onPressed: () async {
                        if (!(formKey.currentState?.validate() ?? false)) return;
                        final messenger = ScaffoldMessenger.of(context);
                        final appState = context.read<AppState>();
                        if (isEditing) {
                          final err = await appState.updateProductReview(
                            reviewId: existing.id,
                            rating: stars,
                            comment: commentCtrl.text,
                            photosBase64: List<String>.from(reviewPhotosBase64),
                          );
                          if (!ctx.mounted) return;
                          Navigator.pop(ctx);
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text(err ?? 'Review updated!'),
                            ),
                          );
                        } else {
                          await appState.addProductReview(
                            productId: product.id,
                            rating: stars,
                            comment: commentCtrl.text,
                            photosBase64: List<String>.from(reviewPhotosBase64),
                          );
                          if (!ctx.mounted) return;
                          Navigator.pop(ctx);
                          messenger.showSnackBar(
                            const SnackBar(
                              content: Text('Thanks! Your review is live.'),
                            ),
                          );
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    ).whenComplete(commentCtrl.dispose);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final tokens = context.storeTokens;
    // Pick latest product snapshot if admin updated it
    final product = state.products.firstWhere(
      (p) => p.id == widget.product.id,
      orElse: () => widget.product,
    );
    final wishlisted = state.isWishlisted(product.id);
    final compared = state.isCompared(product.id);
    final allReviews = state.reviewsForProduct(product.id);
    final reviews = switch (_reviewFilter) {
      '5★ Only' => allReviews.where((r) => r.rating == 5).toList(),
      'With Photos' =>
          allReviews.where((r) => r.allPhotosBase64.isNotEmpty).toList(),
      'Verified' => allReviews.where((r) => r.verifiedPurchase).toList(),
      _ => allReviews,
    };
    final hasLocalPhoto =
        product.localImageBase64 != null && product.localImageBase64!.isNotEmpty;
    final baseRefs = hasLocalPhoto
        ? <String>['data:image/jpeg;base64,${product.localImageBase64!}']
        : product.allGalleryUrls;
    final seenRefs = <String>{...baseRefs};
    final gallery = <String>[...baseRefs];
    for (final v in product.variants) {
      final vImg = product.imageForVariant(v);
      if (vImg != null && vImg.isNotEmpty && seenRefs.add(vImg)) {
        gallery.add(vImg);
      }
    }
    final pageCount = gallery.isEmpty ? 1 : gallery.length;
    final activeVariantImg = product.imageForVariant(_selectedVariant);
    final headerThumbProduct = activeVariantImg != null
        ? product.copyWith(imageUrl: activeVariantImg, localImageBase64: '')
        : product;
    final isLowStock =
        product.stock > 0 && product.stock <= state.lowStockThreshold;
    final hasRestockAlert = state.hasRestockAlert(product.id);

    return Scaffold(
      extendBodyBehindAppBar: false,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(kToolbarHeight),
        child: AnimatedBuilder(
          animation: _scrollController,
          builder: (_, _) {
            final offset = _scrollController.hasClients
                ? _scrollController.offset
                : 0.0;
            final morph = ((offset - 90.0) / 110.0).clamp(0.0, 1.0);
            final surfaceColor = Theme.of(context)
                .scaffoldBackgroundColor
                .withValues(alpha: morph * 0.96);

            return DecoratedBox(
              decoration: BoxDecoration(
                color: surfaceColor,
                border: Border(
                  bottom: BorderSide(
                    color: tokens.borderColor.withValues(alpha: morph * 0.8),
                    width: 1,
                  ),
                ),
              ),
              child: AppBar(
                backgroundColor: Colors.transparent,
                elevation: 0,
                scrolledUnderElevation: 0,
                  title: Stack(
                    alignment: Alignment.centerLeft,
                    children: [
                      Opacity(
                        opacity: (1.0 - morph * 1.4).clamp(0.0, 1.0),
                        child: Text(product.brand),
                      ),
                      Opacity(
                        opacity: morph,
                        child: Transform.translate(
                          offset: Offset(0, (1.0 - morph) * 10),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 30,
                                height: 30,
                                child: ProductVisual(
                                  product: headerThumbProduct,
                                  borderRadius: 8,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      product.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    Text(
                                      state.formatPrice(product.price),
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: tokens.buyActionColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  actions: [
                    LiquidTouchSurface(
                      mode: LiquidTouchMode.icon,
                      borderRadius: 20,
                      child: IconButton(
                        tooltip: compared ? 'Compare selected' : 'Compare item',
                        onPressed: () {
                          final err = state.toggleCompare(product);
                          if (err != null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(err)),
                            );
                          } else if (state.comparedProducts.length == 2) {
                            showProductCompareSheet(context);
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  state.isCompared(product.id)
                                      ? '${product.name} added to compare'
                                      : '${product.name} removed from compare',
                                ),
                                action: state.comparedProducts.isNotEmpty
                                    ? SnackBarAction(
                                        label: 'View',
                                        onPressed: () =>
                                            showProductCompareSheet(context),
                                      )
                                    : null,
                              ),
                            );
                          }
                        },
                        icon: Icon(
                          Icons.compare_arrows_rounded,
                          color: compared ? tokens.buyActionColor : null,
                        ),
                      ),
                    ),
                    LiquidTouchSurface(
                      mode: LiquidTouchMode.icon,
                      borderRadius: 20,
                      child: IconButton(
                        tooltip: 'Share product',
                        onPressed: () async {
                          final shareUrl = state.productShareUrl(product.id);
                          final shareText =
                              'Check out ${product.name} (${state.formatPrice(product.price)}) on ${state.storeName}!\n$shareUrl';
                          final messenger = ScaffoldMessenger.of(context);
                          try {
                            await SharePlus.instance.share(
                              ShareParams(
                                text: shareText,
                                subject: '${product.name} • ${state.storeName}',
                              ),
                            );
                          } catch (_) {
                            await Clipboard.setData(
                              ClipboardData(text: shareText),
                            );
                            messenger.showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Product share link copied to clipboard!',
                                ),
                              ),
                            );
                          }
                        },
                        icon: const Icon(Icons.share_outlined),
                      ),
                    ),
                    LiquidTouchSurface(
                      mode: LiquidTouchMode.icon,
                      borderRadius: 20,
                      child: IconButton(
                        onPressed: () => state.toggleWishlist(product.id),
                        icon: Icon(
                          wishlisted
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          color: wishlisted ? const Color(0xFFEF4444) : null,
                        ),
                      ),
                    ),
                    FlyToBagTarget(
                      child: LiquidTouchSurface(
                        mode: LiquidTouchMode.icon,
                        borderRadius: 20,
                        child: IconButton(
                          onPressed: () {
                            Navigator.of(context).push(
                              MotionRoute.slideFade(const CartCheckoutScreen()),
                            );
                          },
                          icon: AnimatedNumericBadge(
                            count: state.cartCount,
                            child: const Icon(Icons.shopping_bag_outlined),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                ),
              );
          },
        ),
      ),
      body: Stack(
        children: [
          const Positioned.fill(
            child: FloatingAmbientBackdrop(subtle: true),
          ),
          SingleChildScrollView(
            controller: _scrollController,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Clean Product Gallery Stage (no Hero/parallax glitch on back after scrolling)
                AspectRatio(
                  aspectRatio: 1.15,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(tokens.cardRadius),
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: Container(
                            color: tokens.productImageStage,
                            child: PageView.builder(
                              controller: _galleryController,
                              itemCount: pageCount,
                              onPageChanged: (i) =>
                                  setState(() => _galleryPage = i),
                              itemBuilder: (_, idx) {
                                final ref = idx < gallery.length
                                    ? gallery[idx]
                                    : '';
                                return GestureDetector(
                                  onTap: () => _openLightbox(
                                    urls: gallery,
                                    initialIndex: idx,
                                  ),
                                  child: ref.isNotEmpty
                                      ? ProductVisual.buildImageRef(
                                          ref,
                                          fit: BoxFit.cover,
                                          borderRadius: 0,
                                          fallback: ProductVisual(
                                            product: product,
                                            borderRadius: 0,
                                          ),
                                        )
                                      : ProductVisual(
                                          product: product,
                                          borderRadius: 0,
                                        ),
                                );
                              },
                            ),
                          ),
                        ),
                          Positioned(
                            right: 12,
                            bottom: 12,
                            child: GestureDetector(
                              onTap: () => _openLightbox(
                                urls: gallery,
                                initialIndex:
                                    _galleryPage.clamp(0, pageCount - 1),
                              ),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.62),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.zoom_in_rounded,
                                    size: 14,
                                    color: Colors.white,
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    'Zoom',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        if (pageCount > 1)
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 12,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: List.generate(
                                pageCount,
                                (i) => AnimatedContainer(
                                  duration: const Duration(milliseconds: 220),
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 3,
                                  ),
                                  width: _galleryPage == i ? 18 : 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: _galleryPage == i
                                        ? tokens.buyActionColor
                                        : Colors.black38,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        Positioned(
                          left: 12,
                          top: 12,
                          child: GlassContainer(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            borderRadius: 20,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.bolt_rounded,
                                  size: 14,
                                  color: tokens.secondaryAccent,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Delivery: ${product.deliveryTag}',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    color: tokens.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (product.discountPercent > 0)
                          Positioned(
                            right: 12,
                            top: 12,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: tokens.buyGradient != null
                                  ? BoxDecoration(
                                      gradient: tokens.buyGradient,
                                      borderRadius: BorderRadius.circular(12),
                                    )
                                  : BoxDecoration(
                                      color: tokens.ratingBadgeColor,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                              child: Text(
                                'SAVE ${product.discountPercent}%',
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 11.5,
                                  color: tokens.buyGradient != null
                                      ? tokens.buyActionForeground
                                      : Colors.black,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Category, Stock & Rating Row (wraps cleanly on narrow phones)
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.surfaceSubtle,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        product.category,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: tokens.textPrimary,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: product.stock <= 0
                            ? const Color(0xFFEF4444).withValues(alpha: 0.14)
                            : isLowStock
                                ? const Color(0xFFF59E0B).withValues(alpha: 0.18)
                                : const Color(0xFF10B981).withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (isLowStock) ...[
                            const Icon(
                              Icons.local_fire_department_rounded,
                              size: 13,
                              color: Color(0xFFD97706),
                            ),
                            const SizedBox(width: 3),
                          ],
                          Text(
                            product.stock <= 0
                                ? 'Out of stock'
                                : isLowStock
                                    ? 'Only ${product.stock} left!'
                                    : '${product.stock} in stock',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: product.stock <= 0
                                  ? const Color(0xFFEF4444)
                                  : isLowStock
                                      ? const Color(0xFFD97706)
                                      : const Color(0xFF10B981),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.star_rounded,
                          color: tokens.ratingBadgeColor,
                          size: 18,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          '${product.rating} (${product.reviewCount})',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: tokens.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                Text(
                  product.name,
                  style: TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w900,
                    color: tokens.textPrimary,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 8),

                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      state.formatPrice(product.price),
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: tokens.textPrimary,
                      ),
                    ),
                    if (product.originalPrice != null &&
                        product.originalPrice! > product.price) ...[
                      const SizedBox(width: 10),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Text(
                          state.formatPrice(product.originalPrice!),
                          style: TextStyle(
                            fontSize: 15,
                            decoration: TextDecoration.lineThrough,
                            color: tokens.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 16),

                // Variant selector with photos (if attached) or automatic color swatches
                Row(
                  children: [
                    Text(
                      'Select Option',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: tokens.textPrimary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _selectedVariant,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: tokens.buyActionColor,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: product.variants.map((v) {
                    final selected = v == _selectedVariant;
                    final swatch = resolveVariantSwatchColor(v);
                    final vImg = product.imageForVariant(v);
                    final hasPhoto = vImg != null && vImg.isNotEmpty;

                    return GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _selectedVariant = v);
                        if (hasPhoto && _galleryController.hasClients) {
                          final idx = gallery.indexOf(vImg);
                          if (idx >= 0) {
                            _galleryController.animateToPage(
                              idx,
                              duration: const Duration(milliseconds: 340),
                              curve: Curves.easeOutCubic,
                            );
                          }
                        }
                      },
                      child: AnimatedScale(
                        scale: selected ? 1.03 : 1.0,
                        duration: const Duration(milliseconds: 180),
                        curve: Curves.easeOutBack,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOutCubic,
                          padding: EdgeInsets.symmetric(
                            horizontal: hasPhoto ? 6 : 12,
                            vertical: hasPhoto ? 5 : 9,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? tokens.buyActionColor.withValues(alpha: 0.12)
                                : tokens.surfaceCard,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: selected
                                  ? tokens.buyActionColor
                                  : tokens.borderColor,
                              width: selected ? 2.0 : 1.0,
                            ),
                            boxShadow: selected
                                ? [
                                    BoxShadow(
                                      color: tokens.buyActionColor
                                          .withValues(alpha: 0.18),
                                      blurRadius: 8,
                                      offset: const Offset(0, 3),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (hasPhoto) ...[
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(9),
                                  child: Container(
                                    width: 34,
                                    height: 34,
                                    color: tokens.productImageStage,
                                    child: ProductVisual.buildImageRef(
                                      vImg,
                                      fit: BoxFit.cover,
                                      borderRadius: 9,
                                      fallback: const Icon(
                                        Icons.image_outlined,
                                        size: 16,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                              ] else if (swatch != null) ...[
                                Container(
                                  width: 14,
                                  height: 14,
                                  decoration: BoxDecoration(
                                    color: swatch,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: selected
                                          ? tokens.buyActionColor
                                          : tokens.borderColor,
                                      width: 1.4,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                              ],
                              ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 160),
                                child: Text(
                                  v,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: selected
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                    color: selected
                                        ? tokens.buyActionColor
                                        : tokens.textPrimary,
                                  ),
                                ),
                              ),
                              if (hasPhoto) const SizedBox(width: 6),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                if (product.stock <= 0) ...[
                  const SizedBox(height: 14),
                  ThemeSurfaceCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          hasRestockAlert
                              ? Icons.notifications_active_rounded
                              : Icons.notifications_none_rounded,
                          color: tokens.buyActionColor,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Notify Me When Back in Stock',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                ),
                              ),
                              Text(
                                hasRestockAlert
                                    ? 'You will receive an alert as soon as Admin restocks this item.'
                                    : 'Get an instant push notification when this item returns.',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: tokens.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        SquashSwitch(
                          value: hasRestockAlert,
                          onChanged: (_) => state.toggleRestockAlert(product.id),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),

                // Quantity Stepper
                Row(
                  children: [
                    Text(
                      'Quantity',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: tokens.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    ThemeSurfaceCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      child: Row(
                        children: [
                          LiquidTouchSurface(
                            mode: LiquidTouchMode.icon,
                            borderRadius: 16,
                            enabled: _quantity > 1,
                            child: IconButton(
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(Icons.remove_rounded, size: 18),
                              onPressed: _quantity > 1
                                  ? () => setState(() => _quantity--)
                                  : null,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: Text(
                              '$_quantity',
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 15,
                              ),
                            ),
                          ),
                          LiquidTouchSurface(
                            mode: LiquidTouchMode.icon,
                            borderRadius: 16,
                            enabled: _quantity < product.stock,
                            child: IconButton(
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(Icons.add_rounded, size: 18),
                              onPressed: _quantity < product.stock
                                  ? () => setState(() => _quantity++)
                                  : null,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                Text(
                  'About this product',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15.5,
                    color: tokens.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  product.description,
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.5,
                    color: tokens.textMuted,
                  ),
                ),
                const SizedBox(height: 22),

                // Customer Reviews & Ratings
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Customer Reviews (${allReviews.length})',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 16.5,
                          color: tokens.textPrimary,
                        ),
                      ),
                    ),
                    LiquidTouchSurface(
                      mode: LiquidTouchMode.pill,
                      borderRadius: tokens.buttonRadius,
                      child: OutlinedButton.icon(
                        onPressed: () => _showWriteReviewModal(context, product),
                        icon: const Icon(Icons.rate_review_outlined, size: 17),
                        label: const Text('Write Review'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _RatingBreakdownCard(
                  rating: product.rating,
                  totalReviews: product.reviewCount,
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: ['All', '5★ Only', 'With Photos', 'Verified']
                        .map(
                          (f) => Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: LiquidTouchSurface(
                              mode: LiquidTouchMode.pill,
                              borderRadius: 20,
                              enableHaptic: false,
                              child: ChoiceChip(
                                label: Text(f),
                                selected: _reviewFilter == f,
                                selectedColor: tokens.buyActionColor,
                                labelStyle: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: _reviewFilter == f
                                      ? tokens.buyActionForeground
                                      : tokens.textPrimary,
                                ),
                                onSelected: (_) =>
                                    setState(() => _reviewFilter = f),
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
                const SizedBox(height: 12),
                if (reviews.isEmpty)
                  Text(
                    allReviews.isEmpty
                        ? 'Be the first to review this item!'
                        : 'No reviews match "$_reviewFilter".',
                  )
                else
                  ...reviews.map(
                    (r) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: ThemeSurfaceCard(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 15,
                                  backgroundColor: tokens.surfaceSubtle,
                                  child: Text(
                                    r.userName.isNotEmpty
                                        ? r.userName[0].toUpperCase()
                                        : 'U',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: tokens.textPrimary,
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
                                          Flexible(
                                            child: Text(
                                              r.userName,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w800,
                                                fontSize: 13,
                                              ),
                                            ),
                                          ),
                                          if (r.isEdited) ...[
                                            const SizedBox(width: 6),
                                            Text(
                                              '(edited)',
                                              style: TextStyle(
                                                fontSize: 10.5,
                                                fontStyle: FontStyle.italic,
                                                color: tokens.textMuted,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                      if (r.verifiedPurchase ||
                                          state.canModifyReview(r))
                                        Wrap(
                                          spacing: 8,
                                          crossAxisAlignment:
                                              WrapCrossAlignment.center,
                                          children: [
                                            if (r.verifiedPurchase)
                                              const Text(
                                                'Verified Purchase',
                                                style: TextStyle(
                                                  fontSize: 10.5,
                                                  color: Color(0xFF10B981),
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            if (state.canModifyReview(r))
                                              Text(
                                                _formatEditWindowLeft(
                                                  r.editTimeRemaining,
                                                ),
                                                style: TextStyle(
                                                  fontSize: 10.5,
                                                  color: tokens.buyActionColor,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                          ],
                                        ),
                                    ],
                                  ),
                                ),
                                Row(
                                  children: List.generate(
                                    r.rating,
                                    (_) => Icon(
                                      Icons.star_rounded,
                                      size: 15,
                                      color: tokens.ratingBadgeColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              r.comment,
                              style: TextStyle(
                                fontSize: 13,
                                color: tokens.textPrimary,
                              ),
                            ),
                            if (r.allPhotosBase64.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              SizedBox(
                                height: 112,
                                child: ListView.separated(
                                  scrollDirection: Axis.horizontal,
                                  itemCount: r.allPhotosBase64.length,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(width: 10),
                                  itemBuilder: (_, photoIdx) =>
                                      _BorderedReviewPhotoTile(
                                    base64Data: r.allPhotosBase64[photoIdx],
                                    size: 104,
                                    tokens: tokens,
                                    onTap: () => _openLightbox(
                                      urls: const [],
                                      memoryImagesBase64: r.allPhotosBase64,
                                      initialIndex: photoIdx,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                if (state.canModifyReview(r)) ...[
                                  TextButton.icon(
                                    style: TextButton.styleFrom(
                                      visualDensity: VisualDensity.compact,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                      ),
                                    ),
                                    onPressed: () => _showWriteReviewModal(
                                      context,
                                      product,
                                      existing: r,
                                    ),
                                    icon: const Icon(
                                      Icons.edit_outlined,
                                      size: 14,
                                    ),
                                    label: const Text('Edit'),
                                  ),
                                  TextButton.icon(
                                    style: TextButton.styleFrom(
                                      foregroundColor: const Color(0xFFEF4444),
                                      visualDensity: VisualDensity.compact,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                      ),
                                    ),
                                    onPressed: () => _confirmDeleteReview(
                                      context,
                                      state,
                                      r,
                                    ),
                                    icon: const Icon(
                                      Icons.delete_outline_rounded,
                                      size: 15,
                                    ),
                                    label: const Text('Delete'),
                                  ),
                                ],
                                const Spacer(),
                                TextButton.icon(
                                  onPressed: () =>
                                      state.incrementHelpfulReview(r.id),
                                icon: const Icon(
                                  Icons.thumb_up_alt_outlined,
                                  size: 14,
                                ),
                                  label: Text('Helpful (${r.helpfulCount})'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                Builder(
                  builder: (context) {
                    final sameCategory = state.products
                        .where(
                          (p) =>
                              p.id != product.id &&
                              p.category == product.category,
                        )
                        .toList();
                    final related = (sameCategory.isNotEmpty
                            ? sameCategory
                            : state.products
                                  .where((p) => p.id != product.id)
                                  .toList())
                        .take(6)
                        .toList();
                    if (related.isEmpty) return const SizedBox.shrink();
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 24),
                        Text(
                          'You May Also Like',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 256,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: related.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 12),
                            itemBuilder: (context, index) {
                              final item = related[index];
                              return SizedBox(
                                width: 175,
                                child: Builder(
                                  builder: (cardCtx) => ProductCard(
                                    product: item,
                                    heroPrefix: 'related_${product.id}',
                                    onTap: () {
                                      Navigator.of(context).push(
                                        MotionRoute.containerMorph(
                                          sourceContext: cardCtx,
                                          startRadius: tokens.cardRadius,
                                          page: ProductDetailScreen(
                                            product: item,
                                            heroPrefix: 'related_${product.id}',
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),

          // Sticky Glassmorphic Bottom Buy Bar
          Positioned(
            left: 14,
            right: 14,
            bottom: 14,
            child: SafeArea(
              child: GlassContainer(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(
                      child: Builder(
                        builder: (btnCtx) => LiquidTouchSurface(
                          mode: LiquidTouchMode.pill,
                          borderRadius: tokens.buttonRadius,
                          enabled: product.stock > 0,
                          child: OutlinedButton.icon(
                            onPressed: product.stock > 0
                                ? () {
                                    FlyToBag.launch(
                                      fromContext: btnCtx,
                                      ringColor: tokens.buyActionColor,
                                      visual: activeVariantImg != null
                                          ? ProductVisual.buildImageRef(
                                              activeVariantImg,
                                              fit: BoxFit.cover,
                                              borderRadius: 12,
                                              fallback: ProductVisual(
                                                product: product,
                                                borderRadius: 12,
                                              ),
                                            )
                                          : ProductVisual(
                                              product: product,
                                              borderRadius: 12,
                                            ),
                                    );
                                    state.addToCart(
                                      product,
                                      variant: _selectedVariant,
                                      quantity: _quantity,
                                      showPopup: false,
                                    );
                                  }
                                : null,
                            icon: const Icon(Icons.add_shopping_cart_rounded),
                            label: const Text('Add to Bag'),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: BuyPrimaryButton(
                        label: 'Buy Now',
                        icon: Icons.bolt_rounded,
                        onPressed: product.stock > 0
                            ? () {
                                state.addToCart(
                                  product,
                                  variant: _selectedVariant,
                                  quantity: _quantity,
                                  showPopup: false,
                                );
                                Navigator.of(context).push(
                                  MotionRoute.slideFade(
                                    const CartCheckoutScreen(),
                                  ),
                                );
                              }
                            : null,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Animated Add-to-Cart Liquid Glass Popup
          Positioned.fill(
            child: AddedToCartPopupOverlay(
              bottomOffset: 92,
              onViewCart: () {
                Navigator.of(context).push(
                  MotionRoute.slideFade(const CartCheckoutScreen()),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _RatingBreakdownCard extends StatelessWidget {
  const _RatingBreakdownCard({
    required this.rating,
    required this.totalReviews,
  });

  final double rating;
  final int totalReviews;

  @override
  Widget build(BuildContext context) {
    final tokens = context.storeTokens;
    const weights = [0.72, 0.18, 0.06, 0.03, 0.01];

    return ThemeSurfaceCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Column(
            children: [
              Text(
                rating.toStringAsFixed(1),
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Row(
                children: List.generate(
                  5,
                  (i) => Icon(
                    Icons.star_rounded,
                    size: 15,
                    color: tokens.ratingBadgeColor,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '$totalReviews ratings',
                style: TextStyle(fontSize: 11.5, color: tokens.textMuted),
              ),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              children: List.generate(5, (i) {
                final star = 5 - i;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    children: [
                      Text(
                        '$star★',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: weights[i]),
                          duration: Duration(milliseconds: 520 + i * 90),
                          curve: Curves.easeOutCubic,
                          builder: (_, val, _) => ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: val,
                              minHeight: 6,
                              backgroundColor: tokens.surfaceSubtle,
                              color: tokens.ratingBadgeColor,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

class _BorderedReviewPhotoTile extends StatelessWidget {
  const _BorderedReviewPhotoTile({
    required this.base64Data,
    required this.size,
    required this.tokens,
    required this.onTap,
    this.onRemove,
  });

  final String base64Data;
  final double size;
  final StoreThemeTokens tokens;
  final VoidCallback onTap;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        GestureDetector(
          onTap: onTap,
          child: Container(
            width: size,
            height: size,
            padding: const EdgeInsets.all(2.4),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(15),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  tokens.buyActionColor,
                  tokens.secondaryAccent.withValues(alpha: 0.75),
                  tokens.glassBorderColor,
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: tokens.buyActionColor.withValues(alpha: 0.22),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Container(
              padding: const EdgeInsets.all(1.5),
              decoration: BoxDecoration(
                color: tokens.surfaceCard,
                borderRadius: BorderRadius.circular(13),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(11.5),
                child: Image.memory(
                  base64Decode(base64Data),
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),
        ),
        if (onRemove != null)
          Positioned(
            top: -5,
            right: -5,
            child: GestureDetector(
              onTap: onRemove,
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: const Color(0xFFEF4444),
                  shape: BoxShape.circle,
                  border: Border.all(color: tokens.surfaceCard, width: 1.5),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x33000000),
                      blurRadius: 4,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.close_rounded,
                  size: 12,
                  color: Colors.white,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
