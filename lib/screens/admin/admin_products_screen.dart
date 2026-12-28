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
    final variantImages = Map<String, String>.from(
      existing?.variantImages ?? const {},
    );
    final picker = ImagePicker();

    List<String> currentVariants() => variantsCtrl.text
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    Future<void> promptVariantUrl(
      BuildContext dialogParentCtx,
      String variant,
      void Function(void Function()) setModalState,
    ) async {
      final current = variantImages[variant] ?? '';
      final urlCtrl = TextEditingController(
        text: current.startsWith('http') ? current : '',
      );
      final saved = await showDialog<String>(
        context: dialogParentCtx,
        builder: (dCtx) => AlertDialog(
          title: Text('Photo URL for "$variant"'),
          content: TextField(
            controller: urlCtrl,
            keyboardType: TextInputType.url,
            decoration: const InputDecoration(
              labelText: 'Image URL (https://...)',
              hintText: 'https://images.unsplash.com/...',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dCtx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dCtx, urlCtrl.text.trim()),
              child: const Text('Save'),
            ),
          ],
        ),
      );
      urlCtrl.dispose();
      if (saved != null && saved.isNotEmpty) {
        setModalState(() => variantImages[variant] = saved);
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
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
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
                      if (localBase64 != null)
                        TextButton(
                          onPressed: () =>
                              setModalState(() => localBase64 = null),
                          child: const Text('Use URL'),
                        ),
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
                            labelText: 'Price (USD base)',
                            helperText: 'Displayed in ₹ (×84)',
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
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Delivery Speed',
                          ),
                          items: deliveryTags
                              .map(
                                (d) => DropdownMenuItem(
                                  value: d,
                                  child: Text(d, overflow: TextOverflow.ellipsis),
                                ),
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
                    onChanged: (_) => setModalState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Variants (comma-separated)',
                      helperText: 'Attach a photo for each variant below (optional)',
                    ),
                    validator: (v) => Validators.requiredField(v, 'Variants'),
                  ),
                  if (currentVariants().isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: context.storeTokens.surfaceSubtle,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: context.storeTokens.borderColor,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.collections_outlined,
                                size: 16,
                                color: context.storeTokens.buyActionColor,
                              ),
                              const SizedBox(width: 6),
                              const Expanded(
                                child: Text(
                                  'Variant Photos (Optional)',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          for (final v in currentVariants())
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: context.storeTokens.surfaceCard,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: context.storeTokens.borderColor,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: Container(
                                        width: 42,
                                        height: 42,
                                        color: context
                                            .storeTokens.productImageStage,
                                        child: (variantImages[v] ?? '')
                                                .isNotEmpty
                                            ? ProductVisual.buildImageRef(
                                                variantImages[v]!,
                                                fit: BoxFit.cover,
                                                borderRadius: 8,
                                                fallback: const Icon(
                                                  Icons.broken_image_outlined,
                                                  size: 18,
                                                ),
                                              )
                                            : Icon(
                                                Icons.add_a_photo_outlined,
                                                size: 18,
                                                color: context
                                                    .storeTokens.textMuted,
                                              ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        v,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Upload photo for $v',
                                      visualDensity: VisualDensity.compact,
                                      icon: const Icon(
                                        Icons.upload_rounded,
                                        size: 18,
                                      ),
                                      onPressed: () async {
                                        final picked = await picker.pickImage(
                                          source: ImageSource.gallery,
                                          maxWidth: 800,
                                          imageQuality: 72,
                                        );
                                        if (picked != null) {
                                          final bytes =
                                              await picked.readAsBytes();
                                          final mime = picked.path
                                                  .toLowerCase()
                                                  .endsWith('.png')
                                              ? 'image/png'
                                              : 'image/jpeg';
                                          setModalState(() {
                                            variantImages[v] =
                                                'data:$mime;base64,${base64Encode(bytes)}';
                                          });
                                        }
                                      },
                                    ),
                                    IconButton(
                                      tooltip: 'Paste URL for $v',
                                      visualDensity: VisualDensity.compact,
                                      icon: const Icon(
                                        Icons.link_rounded,
                                        size: 18,
                                      ),
                                      onPressed: () => promptVariantUrl(
                                        ctx,
                                        v,
                                        setModalState,
                                      ),
                                    ),
                                    if ((variantImages[v] ?? '').isNotEmpty)
                                      IconButton(
                                        tooltip: 'Remove photo',
                                        visualDensity: VisualDensity.compact,
                                        icon: const Icon(
                                          Icons.close_rounded,
                                          size: 18,
                                          color: Color(0xFFEF4444),
                                        ),
                                        onPressed: () => setModalState(
                                          () => variantImages.remove(v),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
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
                        labelText: 'Extra Gallery URLs (opt)',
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
                        variants: currentVariants(),
                        variantImages: {
                          for (final v in currentVariants())
                            if ((variantImages[v] ?? '').trim().isNotEmpty)
                              v: variantImages[v]!.trim(),
                        },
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
                  onSelected: (val) {
                    if (val == 'discount') {
                      _openBulkDiscountDialog();
                    } else if (val == 'cats') {
                      _openCategoriesTagsDialog();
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
                          BuyPrimaryButton(
                            label: 'Add First Item',
                            icon: Icons.add_rounded,
                            onPressed: () => _openProductEditor(),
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
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                color: tokens.textMuted,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  state.formatPrice(p.price),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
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
