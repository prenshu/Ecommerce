import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../models/models.dart';
import '../../services/app_state.dart';
import '../../services/validators.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/motion_kit.dart';

class AdminProductsScreen extends StatefulWidget {
  const AdminProductsScreen({super.key});

  @override
  State<AdminProductsScreen> createState() => _AdminProductsScreenState();
}

class _AdminProductsScreenState extends State<AdminProductsScreen> {
  String _search = '';
  bool _isBatchBusy = false;

  Future<void> _import50Items() async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _isBatchBusy = true);
    try {
      await context.read<AppState>().importCatalog50();
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(
          content: Text('50 proper products published to Firestore & Storefront!'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text('Import failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _isBatchBusy = false);
    }
  }

  Future<void> _clearAllItems() async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _isBatchBusy = true);
    try {
      await context.read<AppState>().clearAllProducts();
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(content: Text('All products cleared (0 items, 0 stock).')),
      );
    } finally {
      if (mounted) setState(() => _isBatchBusy = false);
    }
  }

  Future<void> _openBulkDiscountDialog() async {
    final state = context.read<AppState>();
    String selectedCat = 'All';
    final pctCtrl = TextEditingController(text: '20');
    final formKey = GlobalKey<FormState>();

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Bulk Category Flash Sale'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: selectedCat,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: ['All', ...state.availableCategories]
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setModalState(() => selectedCat = v);
                  },
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: pctCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Discount Percentage (%)',
                  ),
                  validator: (v) =>
                      Validators.positivePrice(v, label: 'Discount %'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                final n = await state.clearCategoryDiscount(selectedCat);
                if (!ctx.mounted) return;
                Navigator.pop(ctx);
                messenger.showSnackBar(
                  SnackBar(content: Text('Restored original prices on $n items.')),
                );
              },
              child: const Text('Clear Sale'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (!(formKey.currentState?.validate() ?? false)) return;
                final messenger = ScaffoldMessenger.of(context);
                final n = await state.applyCategoryDiscount(
                  category: selectedCat,
                  discountPercent: double.parse(pctCtrl.text.trim()),
                );
                if (!ctx.mounted) return;
                Navigator.pop(ctx);
                messenger.showSnackBar(
                  SnackBar(content: Text('Applied discount to $n item(s)!')),
                );
              },
              child: const Text('Apply Sale'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openCategoriesTagsDialog() async {
    final state = context.read<AppState>();
    final catsCtrl = TextEditingController(
      text: state.availableCategories.join(', '),
    );
    final tagsCtrl = TextEditingController(
      text: state.availableDeliveryTags.join(', '),
    );
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Categories & Delivery Speeds'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: catsCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Categories (comma-separated)',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: tagsCtrl,
              decoration: const InputDecoration(
                labelText: 'Delivery Speeds (comma-separated)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final cats = catsCtrl.text
                  .split(',')
                  .map((e) => e.trim())
                  .where((e) => e.isNotEmpty)
                  .toList();
              final tags = tagsCtrl.text
                  .split(',')
                  .map((e) => e.trim())
                  .where((e) => e.isNotEmpty)
                  .toList();
              await state.updateStoreSettings(
                storeName: state.storeName,
                taxRate: state.taxRate,
                freeShippingThreshold: state.freeShippingThreshold,
                customCategories: cats.isEmpty ? null : cats,
                customDeliveryTags: tags.isEmpty ? null : tags,
              );
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _openProductEditor({Product? existing}) async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final brandCtrl = TextEditingController(text: existing?.brand ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    final priceCtrl = TextEditingController(
      text: existing != null ? existing.price.toStringAsFixed(2) : '',
    );
    final origPriceCtrl = TextEditingController(
      text: existing?.originalPrice?.toStringAsFixed(2) ?? '',
    );
    final stockCtrl = TextEditingController(
      text: existing != null ? '${existing.stock}' : '0',
    );
    final variantsCtrl = TextEditingController(
      text: existing?.variants.join(', ') ?? 'Standard, Limited Edition',
    );
    final imageUrlCtrl = TextEditingController(
      text: existing?.imageUrl ??
          'https://images.unsplash.com/photo-1523275335684-37898b6baf30?auto=format&fit=crop&w=900&q=80',
    );
    final galleryUrlsCtrl = TextEditingController(
      text: existing?.galleryUrls.join(', ') ?? '',
    );

    final state = context.read<AppState>();
    final categories = state.availableCategories;
    final deliveryTags = state.availableDeliveryTags;

    String category = categories.contains(existing?.category)
        ? existing!.category
        : categories.first;
    String deliveryTag = deliveryTags.contains(existing?.deliveryTag)
        ? existing!.deliveryTag
        : deliveryTags.first;
    bool isFeatured = existing?.isFeatured ?? true;
    String? localBase64 = existing?.localImageBase64;
    final picker = ImagePicker();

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
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    existing == null ? 'Add New Product' : 'Edit Product',
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Optional Gallery Upload + URL
                  Row(
                    children: [
                      OutlinedButton.icon(
                        onPressed: () async {
                          final picked = await picker.pickImage(
                            source: ImageSource.gallery,
                            maxWidth: 800,
                            imageQuality: 80,
                          );
                          if (picked != null) {
                            final bytes = await picked.readAsBytes();
                            setModalState(() {
                              localBase64 = base64Encode(bytes);
                            });
                          }
                        },
                        icon: const Icon(Icons.upload_file_rounded, size: 18),
                        label: Text(
                          localBase64 == null
                              ? 'Upload Photo'
                              : 'Photo Uploaded ✓',
                        ),
                      ),
                      if (localBase64 != null) ...[
                        const SizedBox(width: 8),
                        TextButton(
                          onPressed: () =>
                              setModalState(() => localBase64 = null),
                          child: const Text('Use URL'),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 10),

                  TextFormField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Product Name'),
                    validator: (v) =>
                        Validators.requiredField(v, 'Product Name'),
                  ),
                  const SizedBox(height: 10),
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
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: category,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Category',
                          ),
                          items: categories
                              .map(
                                (c) => DropdownMenuItem(
                                  value: c,
                                  child: Text(c, overflow: TextOverflow.ellipsis),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setModalState(() => category = v);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: priceCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Price (USD)',
                          ),
                          validator: (v) =>
                              Validators.positivePrice(v, label: 'Price'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: origPriceCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Original Price (opt)',
                          ),
                          validator: Validators.optionalPrice,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: stockCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Stock'),
                          validator: (v) =>
                              Validators.nonNegativeInt(v, label: 'Stock'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: deliveryTag,
                          decoration: const InputDecoration(
                            labelText: 'Delivery Speed',
                          ),
                          items: deliveryTags
                              .map(
                                (d) =>
                                    DropdownMenuItem(value: d, child: Text(d)),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) {
                              setModalState(() => deliveryTag = v);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: variantsCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Variants (comma-separated)',
                    ),
                    validator: (v) => Validators.requiredField(v, 'Variants'),
                  ),
                  const SizedBox(height: 10),
                  if (localBase64 == null) ...[
                    TextFormField(
                      controller: imageUrlCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Product Image URL',
                      ),
                      validator: (v) =>
                          Validators.requiredField(v, 'Image URL'),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: galleryUrlsCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Extra Gallery Image URLs (comma-separated, opt)',
                        hintText: 'https://..., https://...',
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  TextFormField(
                    controller: descCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Product Description',
                    ),
                    validator: (v) {
                      final req = Validators.requiredField(v, 'Description');
                      if (req != null) return req;
                      if (v!.trim().length < 10) {
                        return 'Enter at least 10 characters';
                      }
                      return null;
                    },
                  ),
                  SquashSwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Feature in Storefront Hero Carousel'),
                    value: isFeatured,
                    onChanged: (v) => setModalState(() => isFeatured = v),
                  ),
                  const SizedBox(height: 12),
                  BuyPrimaryButton(
                    label: existing == null
                        ? 'Publish Product to Store'
                        : 'Save Changes',
                    icon: Icons.publish_rounded,
                    onPressed: () async {
                      if (!(formKey.currentState?.validate() ?? false)) return;
                      final parsedPrice = double.parse(priceCtrl.text.trim());
                      final parsedOrig = origPriceCtrl.text.trim().isEmpty
                          ? null
                          : double.tryParse(origPriceCtrl.text.trim());

                      final product = Product(
                        id: existing?.id ??
                            'prod-${const Uuid().v4().substring(0, 6)}',
                        name: nameCtrl.text.trim(),
                        brand: brandCtrl.text.trim(),
                        category: category,
                        description: descCtrl.text.trim(),
                        price: parsedPrice,
                        originalPrice: parsedOrig,
                        imageUrl: imageUrlCtrl.text.trim(),
                        galleryUrls: galleryUrlsCtrl.text
                            .split(',')
                            .map((e) => e.trim())
                            .where((e) => e.isNotEmpty)
                            .toList(),
                        localImageBase64: localBase64,
                        variants: variantsCtrl.text
                            .split(',')
                            .map((e) => e.trim())
                            .where((e) => e.isNotEmpty)
                            .toList(),
                        stock: int.parse(stockCtrl.text.trim()),
                        rating: existing?.rating ?? 4.8,
                        reviewCount: existing?.reviewCount ?? 1,
                        deliveryTag: deliveryTag,
                        tags: [
                          category.toLowerCase(),
                          brandCtrl.text.trim().toLowerCase(),
                          ...nameCtrl.text
                              .trim()
                              .toLowerCase()
                              .split(' ')
                              .where((w) => w.length >= 2),
                        ],
                        isFeatured: isFeatured,
                        createdAt: existing?.createdAt ?? DateTime.now(),
                      );

                      final messenger = ScaffoldMessenger.of(context);
                      await context.read<AppState>().upsertProduct(product);
                      if (!ctx.mounted) return;
                      Navigator.pop(ctx);
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(
                            '${product.name} is live in the shopper storefront!',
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final tokens = context.storeTokens;
    final filtered = state.products.where((p) {
      final q = _search.trim().toLowerCase();
      if (q.isEmpty) return true;
      return p.name.toLowerCase().contains(q) ||
          p.brand.toLowerCase().contains(q) ||
          p.category.toLowerCase().contains(q);
    }).toList();

    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Inventory Manager',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        '${state.products.length} products • ${state.totalStock} total stock',
                        style: TextStyle(fontSize: 12, color: tokens.textMuted),
                      ),
                    ],
                  ),
                ),
                BuyPrimaryButton(
                  label: 'Add Item',
                  icon: Icons.add_rounded,
                  compact: true,
                  onPressed: () => _openProductEditor(),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Bulk Catalog Actions',
                  enabled: !_isBatchBusy,
                  onSelected: (val) {
                    if (val == 'import50') {
                      _import50Items();
                    } else if (val == 'discount') {
                      _openBulkDiscountDialog();
                    } else if (val == 'cats') {
                      _openCategoriesTagsDialog();
                    } else if (val == 'clear') {
                      _clearAllItems();
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'discount',
                      child: ListTile(
                        dense: true,
                        leading: Icon(Icons.flash_on_rounded),
                        title: Text('Bulk Category Discount'),
                      ),
                    ),
                    PopupMenuItem(
                      value: 'cats',
                      child: ListTile(
                        dense: true,
                        leading: Icon(Icons.category_outlined),
                        title: Text('Manage Categories & Speeds'),
                      ),
                    ),
                    PopupMenuItem(
                      value: 'import50',
                      child: ListTile(
                        dense: true,
                        leading: Icon(Icons.playlist_add_check_rounded),
                        title: Text('Import 50 Proper Items'),
                      ),
                    ),
                    PopupMenuItem(
                      value: 'clear',
                      child: ListTile(
                        dense: true,
                        leading: Icon(Icons.delete_sweep_outlined),
                        title: Text('Reset Inventory to 0'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: TextField(
              onChanged: (v) => setState(() => _search = v),
              decoration: const InputDecoration(
                hintText: 'Filter inventory by name, brand, category...',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.inventory_2_outlined,
                            size: 58,
                            color: tokens.textMuted,
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            '0 products in inventory',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Stock starts at 0. Add your first item to publish it live.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: tokens.textMuted),
                          ),
                          const SizedBox(height: 14),
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            alignment: WrapAlignment.center,
                            children: [
                              BuyPrimaryButton(
                                label: 'Add First Item',
                                icon: Icons.add_rounded,
                                onPressed: () => _openProductEditor(),
                              ),
                              OutlinedButton.icon(
                                onPressed: _isBatchBusy ? null : _import50Items,
                                icon: const Icon(Icons.playlist_add_check_rounded),
                                label: Text(
                                  _isBatchBusy
                                      ? 'Publishing 50 Items...'
                                      : 'Import 50 Proper Items',
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
              itemCount: filtered.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final p = filtered[i];
                return ThemeSurfaceCard(
                  padding: const EdgeInsets.all(10),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 68,
                        height: 68,
                        child: ProductVisual(product: p, borderRadius: 10),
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
                                fontSize: 14.5,
                              ),
                            ),
                            Text(
                              '${p.brand} • ${p.category} • ${p.deliveryTag}',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: tokens.textMuted,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Text(
                                  state.formatPrice(p.price),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                InkWell(
                                  onTap: p.stock > 0
                                      ? () => state.quickAdjustStock(p.id, -1)
                                      : null,
                                  child: const Padding(
                                    padding: EdgeInsets.all(2),
                                    child: Icon(
                                      Icons.remove_circle_outline,
                                      size: 18,
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 5,
                                  ),
                                  child: Text(
                                    '${p.stock}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: p.stock <= state.lowStockThreshold
                                          ? const Color(0xFFF59E0B)
                                          : const Color(0xFF10B981),
                                    ),
                                  ),
                                ),
                                InkWell(
                                  onTap: () => state.quickAdjustStock(p.id, 1),
                                  child: const Padding(
                                    padding: EdgeInsets.all(2),
                                    child: Icon(
                                      Icons.add_circle_outline,
                                      size: 18,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Edit Product',
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () => _openProductEditor(existing: p),
                      ),
                      IconButton(
                        tooltip: 'Delete Product',
                        icon: const Icon(
                          Icons.delete_outline,
                          color: Color(0xFFEF4444),
                        ),
                        onPressed: () => state.deleteProduct(p.id),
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
