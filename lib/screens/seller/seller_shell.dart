import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../models/models.dart';
import '../../services/app_state.dart';
import '../../services/validators.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/motion_kit.dart';
import '../shared/profile_settings_screen.dart';

class SellerShell extends StatefulWidget {
  const SellerShell({super.key});

  @override
  State<SellerShell> createState() => _SellerShellState();
}

class _SellerShellState extends State<SellerShell> {
  int _tabIndex = 0;
  final List<int> _tabHistory = [];
  bool _exitDialogOpen = false;

  void _selectTab(int target) {
    if (_tabIndex == target) return;
    setState(() {
      if (target == 0) {
        _tabHistory.clear();
      } else {
        _tabHistory.remove(target);
        _tabHistory.add(_tabIndex);
      }
      _tabIndex = target;
    });
  }

  Future<void> _handleBackPress() async {
    if (_tabHistory.isNotEmpty) {
      setState(() => _tabIndex = _tabHistory.removeLast());
      return;
    }
    if (_tabIndex != 0) {
      setState(() => _tabIndex = 0);
      return;
    }
    if (_exitDialogOpen) return;
    _exitDialogOpen = true;
    await showExitAppDialog(context);
    _exitDialogOpen = false;
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _SellerDashboardTab(
        onGoToProducts: () => _selectTab(1),
        onGoToOrders: () => _selectTab(2),
        onGoToEarnings: () => _selectTab(3),
      ),
      const _SellerProductsTab(),
      const _SellerOrdersTab(),
      const _SellerEarningsTab(),
      const ProfileSettingsScreen(),
    ];

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _handleBackPress();
      },
      child: Scaffold(
        body: Stack(
          children: [
            const Positioned.fill(
              child: FloatingAmbientBackdrop(subtle: true),
            ),
            DirectionalTabStack(index: _tabIndex, children: pages),
            const Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: PushNotificationOverlay(),
            ),
            Positioned(
              left: 18,
              right: 18,
              bottom: 14,
              child: SafeArea(
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(
                      child: GlassContainer(
                        padding: EdgeInsets.zero,
                        borderRadius: 999,
                        enableBlur: true,
                        color: Theme.of(context).brightness == Brightness.dark
                            ? Colors.black.withValues(alpha: 0.36)
                            : Colors.white.withValues(alpha: 0.58),
                        child: const SizedBox.expand(),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(4),
                      child: SlidingPillNavBar(
                        selectedIndex: _tabIndex,
                        onTap: _selectTab,
                        iconSize: 22,
                        labelFontSize: 10.5,
                        items: const [
                          NavPillItem(
                            icon: Icons.storefront_outlined,
                            activeIcon: Icons.storefront_rounded,
                            label: 'Home',
                          ),
                          NavPillItem(
                            icon: Icons.inventory_2_outlined,
                            activeIcon: Icons.inventory_2_rounded,
                            label: 'Items',
                          ),
                          NavPillItem(
                            icon: Icons.local_shipping_outlined,
                            activeIcon: Icons.local_shipping_rounded,
                            label: 'Orders',
                          ),
                          NavPillItem(
                            icon: Icons.account_balance_wallet_outlined,
                            activeIcon: Icons.account_balance_wallet_rounded,
                            label: 'Earnings',
                          ),
                          NavPillItem(
                            icon: Icons.settings_outlined,
                            activeIcon: Icons.settings_rounded,
                            label: 'Settings',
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
      ),
    );
  }
}

// ==================== 1. SELLER DASHBOARD ====================

class _SellerDashboardTab extends StatelessWidget {
  const _SellerDashboardTab({
    required this.onGoToProducts,
    required this.onGoToOrders,
    required this.onGoToEarnings,
  });

  final VoidCallback onGoToProducts;
  final VoidCallback onGoToOrders;
  final VoidCallback onGoToEarnings;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final tokens = context.storeTokens;
    final user = state.currentUser;
    final myProducts = state.currentSellerProducts;
    final myOrders = state.currentSellerOrders;
    final pendingItems = myProducts
        .where((p) => p.approvalStatus == ProductApprovalStatus.pending)
        .length;
    final rejectedItems = myProducts
        .where((p) => p.approvalStatus == ProductApprovalStatus.rejected)
        .length;
    final grossSales = myOrders
        .where((o) => o.status != OrderStatus.refunded)
        .fold<double>(0, (s, o) => s + o.grossAmount);
    final commissionPaid = myOrders
        .where((o) => o.status != OrderStatus.refunded)
        .fold<double>(0, (s, o) => s + o.commissionAmount);
    final netEarnings = myOrders
        .where((o) => o.status != OrderStatus.refunded)
        .fold<double>(0, (s, o) => s + o.sellerNetAmount);

    final series = List<double>.filled(7, 0.0);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    for (final o in myOrders) {
      if (o.status == OrderStatus.refunded) continue;
      final d = DateTime(o.createdAt.year, o.createdAt.month, o.createdAt.day);
      final diff = today.difference(d).inDays;
      if (diff >= 0 && diff < 7) series[6 - diff] += o.sellerNetAmount;
    }

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
        children: [
          Row(
            children: [
              const SnapMartLogo(size: 40),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Seller Hub • ${(state.defaultCommissionRate * 100).toStringAsFixed(0)}% fee',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: tokens.secondaryAccent,
                      ),
                    ),
                    Text(
                      user?.shopName.isNotEmpty == true
                          ? user!.shopName
                          : (user?.name ?? 'My Shop'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 1.55,
            children: [
              _MiniKpi(
                label: 'Net Earnings',
                value: state.formatPrice(netEarnings),
                icon: Icons.payments_outlined,
                color: const Color(0xFF10B981),
                onTap: onGoToEarnings,
              ),
              _MiniKpi(
                label: 'Gross Sales',
                value: state.formatPrice(grossSales),
                icon: Icons.trending_up_rounded,
                color: tokens.buyActionColor,
                onTap: onGoToOrders,
              ),
              _MiniKpi(
                label: 'Admin Commission',
                value: state.formatPrice(commissionPaid),
                icon: Icons.percent_rounded,
                color: const Color(0xFFF59E0B),
                onTap: onGoToEarnings,
              ),
              _MiniKpi(
                label: 'Pending Approval',
                value: '$pendingItems item(s)',
                icon: Icons.hourglass_top_rounded,
                color: const Color(0xFF6366F1),
                onTap: onGoToProducts,
              ),
            ],
          ),
          if (rejectedItems > 0) ...[
            const SizedBox(height: 12),
            ThemeSurfaceCard(
              padding: const EdgeInsets.all(12),
              onTap: onGoToProducts,
              child: Row(
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    color: Color(0xFFEF4444),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '$rejectedItems item(s) rejected by Admin — tap to fix & resubmit.',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                        color: Color(0xFFEF4444),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          ThemeSurfaceCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '7-Day Net Earnings',
                  style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 10),
                AnimatedRevenueChart(
                  points: series,
                  labels: const ['D-6', 'D-5', 'D-4', 'D-3', 'D-2', 'Yest', 'Today'],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ==================== 2. SELLER PRODUCTS (SUBMIT FOR APPROVAL) ====================

class _SellerProductsTab extends StatefulWidget {
  const _SellerProductsTab();

  @override
  State<_SellerProductsTab> createState() => _SellerProductsTabState();
}

class _SellerProductsTabState extends State<_SellerProductsTab> {
  String _filter = 'All';

  Future<void> _openProductModal(
    BuildContext context,
    AppState state, {
    Product? existing,
  }) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final brandCtrl = TextEditingController(
      text: existing?.brand ?? state.currentUser?.shopName ?? '',
    );
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    final priceCtrl = TextEditingController(
      text: existing != null ? existing.price.toStringAsFixed(0) : '',
    );
    final origCtrl = TextEditingController(
      text: existing?.originalPrice != null
          ? existing!.originalPrice!.toStringAsFixed(0)
          : '',
    );
    final stockCtrl = TextEditingController(text: '${existing?.stock ?? 10}');
    final variantsCtrl = TextEditingController(
      text: (existing?.variants ?? ['Standard']).join(', '),
    );
    String category = existing?.category ?? state.availableCategories.first;
    final picker = ImagePicker();
    const maxPhotos = 4;
    const maxBase64Bytes = 220 * 1024;

    // Unified photo list: either a local picked Base64 string (stored with
    // `data:image/jpeg;base64,` prefix) or an existing photo ref when editing.
    final photos = <String>[
      if (existing?.localImageBase64 != null &&
          existing!.localImageBase64!.isNotEmpty)
        'data:image/jpeg;base64,${existing.localImageBase64}'
      else if (existing != null && existing.imageUrl.trim().isNotEmpty)
        existing.imageUrl.trim(),
      if (existing != null)
        ...existing.galleryUrls.where(
          (u) => u.trim().isNotEmpty && u.trim() != existing.imageUrl.trim(),
        ),
    ].take(maxPhotos).toList();
    String? photoError;
    bool pickingPhoto = false;

    final key = GlobalKey<FormState>();

    Future<void> addPickedFiles(
      List<XFile> files,
      StateSetter setModalState,
      BuildContext sheetCtx,
    ) async {
      if (files.isEmpty) return;
      final remaining = maxPhotos - photos.length;
      if (remaining <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Maximum $maxPhotos photos allowed per product.'),
          ),
        );
        return;
      }
      int skippedLarge = 0;
      for (final file in files.take(remaining)) {
        final bytes = await file.readAsBytes();
        if (bytes.length > maxBase64Bytes) {
          skippedLarge++;
          continue;
        }
        photos.add('data:image/jpeg;base64,${base64Encode(bytes)}');
      }
      if (!sheetCtx.mounted) return;
      setModalState(() {
        if (photos.isNotEmpty) photoError = null;
      });
      if (skippedLarge > 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '$skippedLarge photo(s) skipped because they exceeded size limit.',
            ),
          ),
        );
      }
    }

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
            child: Form(
              key: key,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    existing == null ? 'Submit New Product' : 'Edit & Resubmit',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    'All submitted items go to Admin for approval before appearing on SnapMart.',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: ctx.storeTokens.textMuted,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Product Name'),
                    validator: (v) => Validators.requiredField(v, 'Name'),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: brandCtrl,
                          decoration: const InputDecoration(labelText: 'Brand'),
                          validator: (v) =>
                              Validators.requiredField(v, 'Brand'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue:
                              state.availableCategories.contains(category)
                                  ? category
                                  : state.availableCategories.first,
                          decoration:
                              const InputDecoration(labelText: 'Category'),
                          items: state.availableCategories
                              .map(
                                (c) =>
                                    DropdownMenuItem(value: c, child: Text(c)),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setModalState(() => category = v);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: priceCtrl,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Price (₹)'),
                          validator: (v) =>
                              Validators.positivePrice(v, label: 'Price'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextFormField(
                          controller: origCtrl,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'MRP (₹, opt)'),
                          validator: Validators.optionalPrice,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextFormField(
                          controller: stockCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Stock'),
                          validator: (v) =>
                              Validators.nonNegativeInt(v, label: 'Stock'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // Seller Product Photos: Gallery & Camera ONLY (no URL input)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: ctx.storeTokens.surfaceSubtle,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: photoError != null
                            ? const Color(0xFFEF4444)
                            : ctx.storeTokens.borderColor,
                        width: photoError != null ? 1.4 : 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Product Photos',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            Text(
                              '${photos.length}/$maxPhotos',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: ctx.storeTokens.textMuted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        if (photos.isNotEmpty) ...[
                          SizedBox(
                            height: 84,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: photos.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(width: 8),
                              itemBuilder: (_, idx) {
                                final ref = photos[idx];
                                Widget thumb;
                                if (ref.startsWith('data:image')) {
                                  final comma = ref.indexOf(',');
                                  Uint8List? bytes;
                                  if (comma != -1) {
                                    try {
                                      bytes = base64Decode(
                                        ref.substring(comma + 1),
                                      );
                                    } catch (_) {}
                                  }
                                  thumb = bytes != null
                                      ? Image.memory(bytes, fit: BoxFit.cover)
                                      : const Icon(Icons.broken_image_outlined);
                                } else {
                                  thumb = ProductVisual.buildImageRef(
                                    ref,
                                    fit: BoxFit.cover,
                                    borderRadius: 10,
                                    fallback: const Icon(
                                      Icons.broken_image_outlined,
                                    ),
                                  );
                                }
                                return Stack(
                                  children: [
                                    Container(
                                      width: 84,
                                      height: 84,
                                      decoration: BoxDecoration(
                                        color: ctx.storeTokens.productImageStage,
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: idx == 0
                                              ? ctx.storeTokens.buyActionColor
                                              : ctx.storeTokens.borderColor,
                                          width: idx == 0 ? 1.8 : 1,
                                        ),
                                      ),
                                      clipBehavior: Clip.antiAlias,
                                      child: thumb,
                                    ),
                                    if (idx == 0)
                                      Positioned(
                                        left: 4,
                                        bottom: 4,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 5,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color:
                                                ctx.storeTokens.buyActionColor,
                                            borderRadius:
                                                BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            'Cover',
                                            style: TextStyle(
                                              fontSize: 9,
                                              fontWeight: FontWeight.w800,
                                              color: ctx.storeTokens
                                                  .buyActionForeground,
                                            ),
                                          ),
                                        ),
                                      ),
                                    Positioned(
                                      top: 2,
                                      right: 2,
                                      child: GestureDetector(
                                        onTap: () => setModalState(() {
                                          photos.removeAt(idx);
                                        }),
                                        child: Container(
                                          padding: const EdgeInsets.all(2),
                                          decoration: const BoxDecoration(
                                            color: Colors.black87,
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            Icons.close_rounded,
                                            size: 13,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: (pickingPhoto ||
                                        photos.length >= maxPhotos)
                                    ? null
                                    : () async {
                                        setModalState(
                                          () => pickingPhoto = true,
                                        );
                                        try {
                                          final picked =
                                              await picker.pickMultiImage(
                                            maxWidth: 900,
                                            maxHeight: 900,
                                            imageQuality: 65,
                                          );
                                          if (!ctx.mounted) return;
                                          await addPickedFiles(
                                            picked,
                                            setModalState,
                                            ctx,
                                          );
                                        } catch (e) {
                                          if (ctx.mounted) {
                                            ScaffoldMessenger.of(ctx)
                                                .showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                  'Could not open gallery: $e',
                                                ),
                                              ),
                                            );
                                          }
                                        } finally {
                                          if (ctx.mounted) {
                                            setModalState(
                                              () => pickingPhoto = false,
                                            );
                                          }
                                        }
                                      },
                                icon: const Icon(
                                  Icons.photo_library_outlined,
                                  size: 17,
                                ),
                                label: const Text('Gallery'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: (pickingPhoto ||
                                        photos.length >= maxPhotos)
                                    ? null
                                    : () async {
                                        setModalState(
                                          () => pickingPhoto = true,
                                        );
                                        try {
                                          final shot = await picker.pickImage(
                                            source: ImageSource.camera,
                                            maxWidth: 900,
                                            maxHeight: 900,
                                            imageQuality: 65,
                                          );
                                          if (shot != null && ctx.mounted) {
                                            await addPickedFiles(
                                              [shot],
                                              setModalState,
                                              ctx,
                                            );
                                          }
                                        } catch (e) {
                                          if (ctx.mounted) {
                                            ScaffoldMessenger.of(ctx)
                                                .showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                  'Could not open camera: $e',
                                                ),
                                              ),
                                            );
                                          }
                                        } finally {
                                          if (ctx.mounted) {
                                            setModalState(
                                              () => pickingPhoto = false,
                                            );
                                          }
                                        }
                                      },
                                icon: const Icon(
                                  Icons.photo_camera_outlined,
                                  size: 17,
                                ),
                                label: const Text('Take Photo'),
                              ),
                            ),
                          ],
                        ),
                        if (photoError != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            photoError!,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: Color(0xFFEF4444),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: variantsCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Variants (comma separated)',
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: descCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(labelText: 'Description'),
                    validator: (v) =>
                        Validators.requiredField(v, 'Description'),
                  ),
                  const SizedBox(height: 14),
                  BuyPrimaryButton(
                    label: existing == null
                        ? 'Submit for Admin Approval'
                        : 'Save & Resubmit for Approval',
                    onPressed: () async {
                      final formValid = key.currentState?.validate() ?? false;
                      if (photos.isEmpty) {
                        setModalState(
                          () => photoError =
                              'Please upload at least 1 product photo.',
                        );
                        return;
                      }
                      if (!formValid) return;

                      final messenger = ScaffoldMessenger.of(context);
                      final variants = variantsCtrl.text
                          .split(',')
                          .map((e) => e.trim())
                          .where((e) => e.isNotEmpty)
                          .toList();

                      final firstRef = photos.first;
                      String? coverBase64;
                      String coverUrl = '';
                      if (firstRef.startsWith('data:image')) {
                        final comma = firstRef.indexOf(',');
                        if (comma != -1) {
                          coverBase64 = firstRef.substring(comma + 1);
                        }
                      } else {
                        coverUrl = firstRef;
                      }
                      final extraGallery = photos.length > 1
                          ? photos.sublist(1)
                          : const <String>[];

                      final prod = Product(
                        id: existing?.id ??
                            'sp-${const Uuid().v4().substring(0, 8)}',
                        name: nameCtrl.text.trim(),
                        brand: brandCtrl.text.trim(),
                        category: category,
                        description: descCtrl.text.trim(),
                        price: double.parse(priceCtrl.text.trim()),
                        originalPrice: origCtrl.text.trim().isNotEmpty
                            ? double.parse(origCtrl.text.trim())
                            : null,
                        imageUrl: coverUrl,
                        localImageBase64: coverBase64,
                        galleryUrls: extraGallery,
                        variants:
                            variants.isEmpty ? const ['Standard'] : variants,
                        stock: int.parse(stockCtrl.text.trim()),
                        rating: existing?.rating ?? 4.6,
                        reviewCount: existing?.reviewCount ?? 0,
                        deliveryTag: existing?.deliveryTag ?? '2-Day',
                        createdAt: existing?.createdAt ?? DateTime.now(),
                      );
                      final err = await state.submitSellerProduct(prod);
                      if (!ctx.mounted) return;
                      Navigator.pop(ctx);
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(
                            err ?? 'Submitted! Waiting for Admin approval.',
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
      ),
    ).whenComplete(() {
      nameCtrl.dispose();
      brandCtrl.dispose();
      descCtrl.dispose();
      priceCtrl.dispose();
      origCtrl.dispose();
      stockCtrl.dispose();
      variantsCtrl.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final tokens = context.storeTokens;
    final items = state.currentSellerProducts.where((p) {
      return switch (_filter) {
        'Approved' => p.approvalStatus == ProductApprovalStatus.approved,
        'Pending' => p.approvalStatus == ProductApprovalStatus.pending,
        'Rejected' => p.approvalStatus == ProductApprovalStatus.rejected,
        _ => true,
      };
    }).toList();

    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'My Products',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                  ),
                ),
                BuyPrimaryButton(
                  label: 'Add Item',
                  icon: Icons.add_rounded,
                  compact: true,
                  onPressed: () => _openProductModal(context, state),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 40,
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              children: ['All', 'Approved', 'Pending', 'Rejected']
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
            child: items.isEmpty
                ? Center(
                    child: Text(
                      'No items yet. Tap "Add Item" to submit for Admin approval.',
                      style: TextStyle(color: tokens.textMuted),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                      final p = items[i];
                      final badgeColor = switch (p.approvalStatus) {
                        ProductApprovalStatus.approved =>
                          const Color(0xFF10B981),
                        ProductApprovalStatus.pending =>
                          const Color(0xFFF59E0B),
                        ProductApprovalStatus.rejected =>
                          const Color(0xFFEF4444),
                      };
                      return ThemeSurfaceCard(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                SizedBox(
                                  width: 56,
                                  height: 56,
                                  child: ProductVisual(
                                    product: p,
                                    borderRadius: 10,
                                  ),
                                ),
                                const SizedBox(width: 12),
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
                                        '${state.formatPrice(p.price)} • Stock: ${p.stock} • ${p.category}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: tokens.textMuted,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: badgeColor.withValues(
                                            alpha: 0.14,
                                          ),
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: Text(
                                          p.approvalStatus.name.toUpperCase(),
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w900,
                                            color: badgeColor,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            if (p.approvalStatus ==
                                    ProductApprovalStatus.rejected &&
                                p.rejectionReason.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(
                                'Admin note: ${p.rejectionReason}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFFEF4444),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: () => _openProductModal(
                                    context,
                                    state,
                                    existing: p,
                                  ),
                                  icon: const Icon(Icons.edit_outlined, size: 15),
                                  label: Text(
                                    p.approvalStatus ==
                                            ProductApprovalStatus.rejected
                                        ? 'Fix & Resubmit'
                                        : 'Edit',
                                  ),
                                ),
                                ActionChip(
                                  label: const Text('+5 Stock'),
                                  onPressed: () =>
                                      state.quickAdjustStock(p.id, 5),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: Color(0xFFEF4444),
                                  ),
                                  onPressed: () => state.deleteProduct(p.id),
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

// ==================== 3. SELLER ORDERS (FULFILLMENT & TRACKING) ====================

class _SellerOrdersTab extends StatelessWidget {
  const _SellerOrdersTab();

  Color _statusColor(OrderStatus s) => switch (s) {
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

  Future<void> _editTracking(
    BuildContext context,
    AppState state,
    SellerOrderModel order,
  ) async {
    const stages = [
      (OrderStatus.placed, 'Placed', Icons.receipt_long_outlined),
      (OrderStatus.packed, 'Packed', Icons.inventory_2_outlined),
      (OrderStatus.shipped, 'Shipped', Icons.local_shipping_outlined),
      (OrderStatus.outForDelivery, 'Out', Icons.delivery_dining_outlined),
      (OrderStatus.delivered, 'Delivered', Icons.check_circle_outline),
    ];
    final currentIdx = stages.indexWhere((s) => s.$1 == order.status);
    OrderStatus selected = order.status;
    if (currentIdx < 0 && order.status == OrderStatus.completed) {
      selected = OrderStatus.completed;
    }
    final trackCtrl = TextEditingController(text: order.trackingNumber);
    final etaCtrl = TextEditingController(text: order.estimatedDelivery);
    final noteCtrl = TextEditingController();
    const etaPresets = ['Today', 'Tomorrow', '2 Days', '3–5 Days'];

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final tokens = ctx.storeTokens;
          final badgeColor = _statusColor(order.status);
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
                              'Update Status & Tracking',
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Text(
                              '${order.id} • ${order.buyerName}',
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
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: badgeColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          order.status.label,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: badgeColor,
                          ),
                        ),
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
                              '${order.items.length} item(s) • ${order.isCod ? (order.codCashReceived ? 'COD Collected' : 'COD Pending') : 'Prepaid'}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              'Net: ${state.formatPrice(order.sellerNetAmount)}',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF059669),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Interactive Stage Stepper
                  const Text(
                    'Order Stage',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: List.generate(stages.length, (i) {
                      final st = stages[i];
                      final isPast = currentIdx >= 0 && i < currentIdx;
                      final isCompletedOrder =
                          order.status == OrderStatus.completed;
                      final isSelected = selected == st.$1;
                      final isDisabled = isPast || isCompletedOrder;
                      final activeColor =
                          isSelected ? tokens.buyActionColor : const Color(0xFF10B981);
                      return Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(
                            right: i < stages.length - 1 ? 6 : 0,
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: isDisabled
                                ? null
                                : () => setModalState(() => selected = st.$1),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: const EdgeInsets.symmetric(
                                vertical: 9,
                                horizontal: 2,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? activeColor.withValues(alpha: 0.14)
                                    : (isPast || isCompletedOrder
                                        ? const Color(0xFF10B981)
                                            .withValues(alpha: 0.08)
                                        : tokens.surfaceCard),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isSelected
                                      ? activeColor
                                      : (isPast || isCompletedOrder
                                          ? const Color(0xFF10B981)
                                              .withValues(alpha: 0.35)
                                          : tokens.borderColor),
                                  width: isSelected ? 1.6 : 1,
                                ),
                              ),
                              child: Column(
                                children: [
                                  Icon(
                                    (isPast || isCompletedOrder)
                                        ? Icons.check_circle_rounded
                                        : st.$3,
                                    size: 18,
                                    color: isSelected
                                        ? activeColor
                                        : (isPast || isCompletedOrder
                                            ? const Color(0xFF10B981)
                                            : tokens.textMuted),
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
                                          ? activeColor
                                          : (isDisabled
                                              ? tokens.textMuted
                                              : tokens.textPrimary),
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
                  const SizedBox(height: 16),

                  // Editable Tracking / AWB Number
                  TextField(
                    controller: trackCtrl,
                    decoration: InputDecoration(
                      labelText: 'Tracking / AWB Number',
                      helperText:
                          'Editable — update with real courier AWB when shipping',
                      prefixIcon: const Icon(Icons.qr_code_2_rounded, size: 20),
                      suffixIcon: IconButton(
                        tooltip: 'Copy tracking number',
                        icon: const Icon(Icons.copy_rounded, size: 18),
                        onPressed: () {
                          Clipboard.setData(
                            ClipboardData(text: trackCtrl.text.trim()),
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

                  // Quick ETA chips + input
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

                  // Optional Note
                  TextField(
                    controller: noteCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Update Note (optional)',
                      hintText: 'e.g. Dispatched via Delhivery Express',
                      prefixIcon: Icon(Icons.notes_rounded, size: 20),
                    ),
                  ),
                  const SizedBox(height: 16),

                  BuyPrimaryButton(
                    label: 'Save Update • ${selected.label}',
                    icon: Icons.check_rounded,
                    onPressed: () async {
                      final messenger = ScaffoldMessenger.of(context);
                      final err = await state.updateSellerOrderStatus(
                        order.id,
                        status: selected,
                        trackingNumber: trackCtrl.text,
                        estimatedDelivery: etaCtrl.text,
                        customNote: noteCtrl.text,
                      );
                      if (!ctx.mounted) return;
                      Navigator.pop(ctx);
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(
                            err ?? 'Order updated to ${selected.label}.',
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
      trackCtrl.dispose();
      etaCtrl.dispose();
      noteCtrl.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final tokens = context.storeTokens;
    final orders = state.currentSellerOrders;

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Text(
              'Seller Orders & Dispatch',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
            ),
          ),
          Expanded(
            child: orders.isEmpty
                ? Center(
                    child: Text(
                      'No orders for your shop yet.',
                      style: TextStyle(color: tokens.textMuted),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 110),
                    itemCount: orders.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                      final o = orders[i];
                      final stColor = _statusColor(o.status);
                      final quickNext = switch (o.status) {
                        OrderStatus.placed => (OrderStatus.packed, 'Accept & Pack'),
                        OrderStatus.packed => (OrderStatus.shipped, 'Mark Shipped'),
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
                                    '${o.id} • ${o.buyerName}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 14.5,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 3.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: stColor.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    o.status.label,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      color: stColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            // Order Breakdown Strip (Price, Commission, Shipping, Net)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: tokens.surfaceSubtle,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                children: [
                                  _BreakdownCell(
                                    label: 'Price',
                                    value: state.formatPrice(o.grossAmount),
                                  ),
                                  _BreakdownCell(
                                    label: 'Fee',
                                    value: '-${state.formatPrice(o.commissionAmount)}',
                                  ),
                                  _BreakdownCell(
                                    label: 'Ship',
                                    value: '-${state.formatPrice(o.shippingCharge)}',
                                  ),
                                  _BreakdownCell(
                                    label: 'Net',
                                    value: state.formatPrice(o.sellerNetAmount),
                                    highlight: true,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${o.items.length} item(s) • ${o.trackingNumber}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: tokens.textMuted,
                                    ),
                                  ),
                                ),
                                if (o.isCod)
                                  Text(
                                    o.codCashReceived
                                        ? 'COD Received'
                                        : 'COD Pending',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      color: o.codCashReceived
                                          ? const Color(0xFF10B981)
                                          : const Color(0xFFF59E0B),
                                    ),
                                  )
                                else
                                  Text(
                                    'Payout: ${o.payoutStatus.toUpperCase()}',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: tokens.secondaryAccent,
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                if (quickNext != null) ...[
                                  Expanded(
                                    child: BuyPrimaryButton(
                                      label: quickNext.$2,
                                      compact: true,
                                      onPressed: () async {
                                        final messenger =
                                            ScaffoldMessenger.of(context);
                                        final err = await state
                                            .updateSellerOrderStatus(
                                          o.id,
                                          status: quickNext.$1,
                                        );
                                        messenger.showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              err ??
                                                  '${o.id} moved to ${quickNext.$1.label}.',
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                ],
                                Expanded(
                                  child: OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      visualDensity: VisualDensity.compact,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 9,
                                      ),
                                    ),
                                    onPressed: () =>
                                        _editTracking(context, state, o),
                                    icon: const Icon(
                                      Icons.local_shipping_outlined,
                                      size: 16,
                                    ),
                                    label: const Text(
                                      'Update & Track',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 12,
                                      ),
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

class _BreakdownCell extends StatelessWidget {
  const _BreakdownCell({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final tokens = context.storeTokens;
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 10, color: tokens.textMuted),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w900,
                color: highlight ? const Color(0xFF059669) : tokens.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ==================== 4. SELLER EARNINGS & PAYOUTS ====================

class _SellerEarningsTab extends StatelessWidget {
  const _SellerEarningsTab();

  Future<void> _editBankModal(BuildContext context, AppState state) async {
    final user = state.currentUser;
    if (user == null) return;
    final holderCtrl = TextEditingController(text: user.bankHolderName);
    final acctCtrl = TextEditingController(text: user.bankAccountNumber);
    final ifscCtrl = TextEditingController(text: user.bankIfsc);
    final key = GlobalKey<FormState>();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Bank Account Details'),
        content: SingleChildScrollView(
          child: Form(
            key: key,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: holderCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Account Holder Name',
                  ),
                  validator: (v) =>
                      Validators.requiredField(v, 'Holder name'),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: acctCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Account Number',
                    helperText: 'Only last 4 digits are displayed publicly',
                  ),
                  validator: (v) => (v ?? '').trim().length < 6
                      ? 'Enter a valid account number'
                      : null,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: ifscCtrl,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(labelText: 'IFSC Code'),
                  validator: (v) => (v ?? '').trim().length < 8
                      ? 'Enter a valid IFSC code'
                      : null,
                ),
              ],
            ),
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
              final messenger = ScaffoldMessenger.of(context);
              final err = await state.updateSellerBankDetails(
                holderName: holderCtrl.text,
                accountNumber: acctCtrl.text,
                ifsc: ifscCtrl.text,
              );
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
              messenger.showSnackBar(
                SnackBar(
                  content: Text(
                    err ?? 'Bank details saved! Pending Admin verification.',
                  ),
                ),
              );
            },
            child: const Text('Save'),
          ),
        ],
      ),
    ).whenComplete(() {
      holderCtrl.dispose();
      acctCtrl.dispose();
      ifscCtrl.dispose();
    });
  }

  Future<void> _requestPayoutModal(BuildContext context, AppState state) async {
    final user = state.currentUser;
    if (user == null) return;
    final amountCtrl = TextEditingController(
      text: user.sellerBalance > 0 ? user.sellerBalance.toStringAsFixed(0) : '',
    );
    final upiCtrl = TextEditingController(
      text: user.hasBankDetails
          ? '${user.bankHolderName} • ${user.maskedBankAccount}'
          : user.sellerUpiOrBank,
    );
    final key = GlobalKey<FormState>();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Request Payout'),
        content: Form(
          key: key,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Available: ${state.formatPrice(user.sellerBalance)}',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: amountCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Amount (₹)'),
                validator: (v) => Validators.positivePrice(v, label: 'Amount'),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: upiCtrl,
                decoration: const InputDecoration(
                  labelText: 'Verified Payout Account',
                ),
                readOnly: user.hasBankDetails,
                validator: (v) => Validators.requiredField(v, 'UPI / Bank'),
              ),
            ],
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
              final messenger = ScaffoldMessenger.of(context);
              final err = await state.requestSellerPayout(
                amount: double.parse(amountCtrl.text.trim()),
                upiOrBank: upiCtrl.text,
              );
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
              messenger.showSnackBar(
                SnackBar(
                  content: Text(err ?? 'Payout request submitted!'),
                ),
              );
            },
            child: const Text('Submit'),
          ),
        ],
      ),
    ).whenComplete(() {
      amountCtrl.dispose();
      upiCtrl.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final user = state.currentUser;
    final tokens = context.storeTokens;
    final payouts = state.currentSellerPayouts;
    final totalPaid = payouts
        .where((p) => p.status == PayoutStatus.paid)
        .fold<double>(0.0, (s, p) => s + p.amount);
    final bankVerified = user?.bankVerified ?? false;
    final onHold = user?.payoutsOnHold ?? false;
    final canWithdraw =
        (user?.sellerBalance ?? 0) > 0 && bankVerified && !onHold;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 110),
        children: [
          const Text(
            'Earnings & Payouts',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 12),

          if (onHold)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFEF4444).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: const Color(0xFFEF4444).withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  'Payouts on hold: ${user!.payoutHoldReason.isNotEmpty ? user.payoutHoldReason : 'Contact Admin support.'}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFEF4444),
                  ),
                ),
              ),
            ),

          // 2x2 Earnings Summary
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 1.75,
            children: [
              _MiniKpi(
                label: 'Available Balance',
                value: state.formatPrice(user?.sellerBalance ?? 0),
                icon: Icons.account_balance_wallet_outlined,
                color: const Color(0xFF10B981),
                onTap: () {},
              ),
              _MiniKpi(
                label: 'Pending Balance',
                value: state.formatPrice(user?.sellerPendingBalance ?? 0),
                icon: Icons.hourglass_top_rounded,
                color: const Color(0xFFF59E0B),
                onTap: () {},
              ),
              _MiniKpi(
                label: 'Next Payout',
                value: DateFormat('EEE, d MMM').format(state.nextPayoutDate),
                icon: Icons.event_outlined,
                color: tokens.buyActionColor,
                onTap: () {},
              ),
              _MiniKpi(
                label: 'Total Paid',
                value: state.formatPrice(totalPaid),
                icon: Icons.check_circle_outline,
                color: const Color(0xFF6366F1),
                onTap: () {},
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Bank Details Card (masked last 4 digits)
          ThemeSurfaceCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.account_balance_outlined, size: 20),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Bank Details',
                        style: TextStyle(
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
                        color: (bankVerified
                                ? const Color(0xFF10B981)
                                : const Color(0xFFF59E0B))
                            .withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        bankVerified ? 'VERIFIED' : 'PENDING',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          color: bankVerified
                              ? const Color(0xFF10B981)
                              : const Color(0xFFD97706),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (user != null && user.hasBankDetails) ...[
                  Text(
                    user.bankHolderName,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  Text(
                    'A/C ${user.maskedBankAccount} • IFSC ${user.bankIfsc}',
                    style: TextStyle(fontSize: 12, color: tokens.textMuted),
                  ),
                ] else
                  Text(
                    'Add your bank account to receive weekly payouts.',
                    style: TextStyle(fontSize: 12, color: tokens.textMuted),
                  ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => _editBankModal(context, state),
                      icon: const Icon(Icons.edit_outlined, size: 16),
                      label: Text(
                        user?.hasBankDetails == true
                            ? 'Update Bank'
                            : 'Add Bank',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: BuyPrimaryButton(
                        label: 'Request Payout',
                        compact: true,
                        onPressed: canWithdraw
                            ? () => _requestPayoutModal(context, state)
                            : null,
                      ),
                    ),
                  ],
                ),
                if (!bankVerified)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      'Payouts are blocked until Admin verifies your bank account.',
                      style: TextStyle(fontSize: 11, color: tokens.textMuted),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          const Text(
            'Payout History',
            style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 8),
          if (payouts.isEmpty)
            ThemeSurfaceCard(
              padding: const EdgeInsets.all(14),
              child: Text(
                'No payouts yet. Earnings move to Available ${state.returnWindowDays} days after delivery.',
                style: TextStyle(color: tokens.textMuted, fontSize: 12.5),
              ),
            )
          else
            ...payouts.map(
              (r) {
                final stColor = switch (r.status) {
                  PayoutStatus.paid => const Color(0xFF10B981),
                  PayoutStatus.failed => const Color(0xFFEF4444),
                  PayoutStatus.rejected => const Color(0xFFEF4444),
                  PayoutStatus.pending => const Color(0xFFF59E0B),
                };
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: ThemeSurfaceCard(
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
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: stColor.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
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
                        const SizedBox(height: 4),
                        Text(
                          '${DateFormat('MMM d, yyyy').format(r.createdAt)} • ${r.orderIds.isEmpty ? 'Balance withdrawal' : '${r.orderIds.length} order(s)'}',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: tokens.textMuted,
                          ),
                        ),
                        if (r.bankReference.isNotEmpty)
                          Text(
                            'Ref: ${r.bankReference}',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF10B981),
                            ),
                          ),
                        if (r.failureReason.isNotEmpty)
                          Text(
                            'Reason: ${r.failureReason}',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFFEF4444),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _MiniKpi extends StatelessWidget {
  const _MiniKpi({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ThemeSurfaceCard(
      padding: const EdgeInsets.all(12),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: color, size: 22),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  maxLines: 1,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  color: context.storeTokens.textMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
