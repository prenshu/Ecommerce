import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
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

  Future<void> _editTracking(
    BuildContext context,
    AppState state,
    SellerOrderModel order,
  ) async {
    const stages = [
      OrderStatus.placed,
      OrderStatus.packed,
      OrderStatus.shipped,
      OrderStatus.outForDelivery,
      OrderStatus.delivered,
    ];
    final currentIdx = stages.indexOf(order.status);
    final allowedStages = currentIdx >= 0
        ? stages.sublist(currentIdx)
        : stages;
    OrderStatus selected =
        allowedStages.contains(order.status) ? order.status : allowedStages.first;
    final trackCtrl = TextEditingController(text: order.trackingNumber);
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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Update Shipping • ${order.id}',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<OrderStatus>(
                initialValue: selected,
                decoration: const InputDecoration(labelText: 'Stage'),
                items: allowedStages
                    .map(
                      (s) => DropdownMenuItem(value: s, child: Text(s.label)),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setModalState(() => selected = v);
                },
              ),
              const SizedBox(height: 8),
              TextField(
                controller: trackCtrl,
                decoration:
                    const InputDecoration(labelText: 'Tracking / AWB Number'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: etaCtrl,
                decoration: const InputDecoration(labelText: 'ETA'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: noteCtrl,
                decoration: const InputDecoration(labelText: 'Note (optional)'),
              ),
              const SizedBox(height: 12),
              BuyPrimaryButton(
                label: 'Save Tracking Update',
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
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                                Chip(
                                  label: Text(
                                    o.status.label,
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              'Gross: ${state.formatPrice(o.grossAmount)} • Fee: -${state.formatPrice(o.commissionAmount)} • You earn: ${state.formatPrice(o.sellerNetAmount)}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF059669),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Tracking: ${o.trackingNumber} • ${o.shippingAddress.formatted}',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: tokens.textMuted,
                              ),
                            ),
                            const SizedBox(height: 6),
                            ...o.items.map(
                              (it) => Text(
                                '• ${it.quantity} × ${it.product.name} (${it.selectedVariant})',
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                            const SizedBox(height: 10),
                            OutlinedButton.icon(
                              onPressed: () =>
                                  _editTracking(context, state, o),
                              icon: const Icon(
                                Icons.local_shipping_outlined,
                                size: 16,
                              ),
                              label: const Text('Update Status & Tracking'),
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

// ==================== 4. SELLER EARNINGS & PAYOUTS ====================

class _SellerEarningsTab extends StatelessWidget {
  const _SellerEarningsTab();

  Future<void> _requestPayoutModal(BuildContext context, AppState state) async {
    final user = state.currentUser;
    if (user == null) return;
    final amountCtrl = TextEditingController(
      text: user.sellerBalance > 0 ? user.sellerBalance.toStringAsFixed(0) : '',
    );
    final upiCtrl = TextEditingController(text: user.sellerUpiOrBank);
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
                  labelText: 'UPI ID / Bank Account',
                ),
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

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 110),
        children: [
          const Text(
            'Earnings & Payouts',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 12),
          ThemeSurfaceCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Available for Withdrawal',
                  style: TextStyle(fontSize: 12, color: tokens.textMuted),
                ),
                Text(
                  state.formatPrice(user?.sellerBalance ?? 0),
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF10B981),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Pending (in transit): ${state.formatPrice(user?.sellerPendingBalance ?? 0)} • Lifetime Net: ${state.formatPrice(user?.sellerTotalEarned ?? 0)}',
                  style: TextStyle(fontSize: 12, color: tokens.textMuted),
                ),
                const SizedBox(height: 12),
                BuyPrimaryButton(
                  label: 'Request Withdrawal',
                  icon: Icons.account_balance_outlined,
                  onPressed: (user?.sellerBalance ?? 0) > 0
                      ? () => _requestPayoutModal(context, state)
                      : null,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Payout Requests',
            style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 8),
          if (payouts.isEmpty)
            ThemeSurfaceCard(
              padding: const EdgeInsets.all(14),
              child: Text(
                'No payout requests yet.',
                style: TextStyle(color: tokens.textMuted),
              ),
            )
          else
            ...payouts.map(
              (r) => Padding(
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
                              '${r.id} • ${state.formatPrice(r.amount)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              '${r.upiOrBank} • ${DateFormat('MMM d, yyyy').format(r.createdAt)}',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: tokens.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Chip(
                        label: Text(
                          r.status.name.toUpperCase(),
                          style: const TextStyle(fontSize: 10.5),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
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
