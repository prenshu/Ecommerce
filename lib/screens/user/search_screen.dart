import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../models/models.dart';
import '../../services/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/motion_kit.dart';
import 'product_detail_screen.dart';

enum ProductSortOption {
  relevance,
  priceLowHigh,
  priceHighLow,
  topRated,
  newest,
}

extension ProductSortOptionX on ProductSortOption {
  String get label {
    switch (this) {
      case ProductSortOption.relevance:
        return 'Relevance';
      case ProductSortOption.priceLowHigh:
        return 'Price: Low to High';
      case ProductSortOption.priceHighLow:
        return 'Price: High to Low';
      case ProductSortOption.topRated:
        return 'Top Rated';
      case ProductSortOption.newest:
        return 'Newest';
    }
  }
}

class SearchScreen extends StatefulWidget {
  const SearchScreen({
    super.key,
    this.initialVoice = false,
    this.initialImage = false,
    this.onQueryChanged,
    this.clearNonce = 0,
  });

  final bool initialVoice;
  final bool initialImage;
  final ValueChanged<bool>? onQueryChanged;
  final int clearNonce;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _searchCtrl = TextEditingController();
  final _focusNode = FocusNode();
  final _speech = SpeechToText();
  final _picker = ImagePicker();

  String _query = '';
  String _selectedCategory = 'All';
  RangeValues _priceRange = const RangeValues(0, 100000);
  double _minRating = 0;
  bool _inStockOnly = false;
  ProductSortOption _sort = ProductSortOption.relevance;
  bool _showSuggestions = false;

  // Visual search state
  Uint8List? _searchedImageBytes;
  String? _visualSearchSummary;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() {
      if (mounted) setState(() => _showSuggestions = _focusNode.hasFocus);
    });
    if (widget.initialVoice) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _openVoiceSearch());
    } else if (widget.initialImage) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _openImageSearch());
    }
  }

  @override
  void didUpdateWidget(covariant SearchScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.clearNonce != oldWidget.clearNonce) {
      _clearSearchFromBack();
    }
  }

  void _clearSearchFromBack() {
    _searchCtrl.clear();
    _focusNode.unfocus();
    setState(() {
      _query = '';
      _showSuggestions = false;
      _visualSearchSummary = null;
      _searchedImageBytes = null;
    });
    widget.onQueryChanged?.call(false);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _applyQuery(String q) {
    _searchCtrl.text = q;
    setState(() {
      _query = q;
      _showSuggestions = false;
      _searchedImageBytes = null;
      _visualSearchSummary = null;
    });
    _focusNode.unfocus();
    widget.onQueryChanged?.call(q.trim().isNotEmpty);
    if (q.trim().isNotEmpty) {
      context.read<AppState>().addRecentSearch(q);
    }
  }

  Future<void> _openVoiceSearch() async {
    bool available = false;
    try {
      available = await _speech.initialize();
    } catch (_) {
      available = false;
    }

    if (!mounted) return;
    String liveWords = '';
    bool listening = false;

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          Future<void> startMic() async {
            if (!available) return;
            setModalState(() => listening = true);
            await _speech.listen(
              onResult: (res) {
                setModalState(() => liveWords = res.recognizedWords);
                if (res.finalResult && res.recognizedWords.isNotEmpty) {
                  Navigator.pop(ctx);
                  _applyQuery(res.recognizedWords);
                }
              },
            );
          }

          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Voice Product Search',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 8),
                Text(
                  available
                      ? (listening
                          ? 'Listening... speak a product or brand'
                          : 'Tap the mic to speak, or pick a quick voice phrase')
                      : 'Live microphone is unavailable on this simulator—tap a voice phrase or type below:',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12.5),
                ),
                const SizedBox(height: 18),
                GestureDetector(
                  onTap: available ? startMic : null,
                  child: PulsingBeacon(
                    size: 98,
                    active: listening,
                    color: const Color(0xFFEF4444),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 280),
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: listening
                            ? const Color(0xFFEF4444)
                            : context.storeTokens.buyActionColor,
                      ),
                      child: Icon(
                        listening ? Icons.graphic_eq_rounded : Icons.mic_rounded,
                        size: 34,
                        color: listening
                            ? Colors.white
                            : context.storeTokens.buyActionForeground,
                      ),
                    ),
                  ),
                ),
                if (liveWords.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    '"$liveWords"',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    'Wireless headphones',
                    'Organic matcha',
                    'Running sneakers',
                    'Minimalist skincare',
                  ]
                      .map(
                        (phrase) => ActionChip(
                          avatar: const Icon(Icons.record_voice_over, size: 15),
                          label: Text(phrase),
                          onPressed: () {
                            Navigator.pop(ctx);
                            _applyQuery(phrase);
                          },
                        ),
                      )
                      .toList(),
                ),
              ],
            ),
          );
        },
      ),
    );
    await _speech.stop();
  }

  Future<void> _openImageSearch() async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Visual Image Search',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 6),
            const Text(
              'Upload a photo or snap an item to find matching products in the store.',
              style: TextStyle(fontSize: 12.5),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      Navigator.pop(ctx);
                      await _pickAndMatchImage(ImageSource.gallery);
                    },
                    icon: const Icon(Icons.photo_library_outlined),
                    label: const Text('Upload Photo'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      Navigator.pop(ctx);
                      await _pickAndMatchImage(ImageSource.camera);
                    },
                    icon: const Icon(Icons.camera_alt_outlined),
                    label: const Text('Take Photo'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const Text(
              'Or test visual matching with sample object queries:',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ('Headphones photo', 'headphones audio black'),
                ('Sneaker photo', 'sneakers running shoes'),
                ('Skincare bottle', 'serum skincare bottle'),
                ('Retro camera', 'camera polaroid'),
              ]
                  .map(
                    (sample) => ActionChip(
                      avatar: const Icon(Icons.image_search_rounded, size: 16),
                      label: Text(sample.$1),
                      onPressed: () {
                        Navigator.pop(ctx);
                        setState(() {
                          _searchedImageBytes = null;
                          _visualSearchSummary = sample.$2;
                          _query = '';
                          _searchCtrl.clear();
                        });
                      },
                    ),
                  )
                  .toList(),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickAndMatchImage(ImageSource source) async {
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 900,
        imageQuality: 85,
      );
      if (file == null || !mounted) return;
      final bytes = await file.readAsBytes();
      final hint = await _askVisualTagHint(bytes, file.name);
      if (!mounted) return;
      setState(() {
        _searchedImageBytes = bytes;
        _visualSearchSummary = hint ?? file.name;
        _query = '';
        _searchCtrl.clear();
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not access camera/gallery on this device.'),
        ),
      );
    }
  }

  Future<String?> _askVisualTagHint(Uint8List bytes, String fileName) async {
    final hintCtrl = TextEditingController(
      text: fileName
          .replaceAll(RegExp(r'\.[a-zA-Z0-9]+$'), '')
          .replaceAll(RegExp(r'[_\-]+'), ' '),
    );
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Visual Scan Ready'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: ImageScanLaserOverlay(
                child: Image.memory(bytes, height: 130, fit: BoxFit.cover),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: hintCtrl,
              decoration: const InputDecoration(
                labelText: 'Detected object / style keywords',
                hintText: 'e.g. sneakers, headphones, serum',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'featured'),
            child: const Text('Auto Match'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, hintCtrl.text),
            child: const Text('Find Similar'),
          ),
        ],
      ),
    );
  }

  void _openFilterSheet(AppState state) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Filters & Sorting',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _selectedCategory = 'All';
                        _priceRange = const RangeValues(0, 100000);
                        _minRating = 0;
                        _inStockOnly = false;
                        _sort = ProductSortOption.relevance;
                      });
                      Navigator.pop(ctx);
                    },
                    child: const Text('Reset'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Sort By',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: ProductSortOption.values
                    .map(
                      (opt) => ChoiceChip(
                        label: Text(opt.label),
                        selected: _sort == opt,
                        onSelected: (_) {
                          setModalState(() => _sort = opt);
                          setState(() {});
                        },
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 14),
              Text(
                'Price Range: ${state.formatPrice(_priceRange.start)} – ${state.formatPrice(_priceRange.end)}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              RangeSlider(
                values: RangeValues(
                  _priceRange.start.clamp(0, 100000),
                  _priceRange.end.clamp(0, 100000),
                ),
                min: 0,
                max: 100000,
                divisions: 50,
                onChanged: (v) {
                  setModalState(() => _priceRange = v);
                  setState(() {});
                },
              ),
              const SizedBox(height: 8),
              const Text(
                'Minimum Rating',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                children: [0.0, 4.0, 4.5, 4.8]
                    .map(
                      (r) => ChoiceChip(
                        label: Text(r == 0 ? 'Any' : '$r★ & up'),
                        selected: _minRating == r,
                        onSelected: (_) {
                          setModalState(() => _minRating = r);
                          setState(() {});
                        },
                      ),
                    )
                    .toList(),
              ),
              SquashSwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('In-Stock Items Only'),
                value: _inStockOnly,
                onChanged: (v) {
                  setModalState(() => _inStockOnly = v);
                  setState(() {});
                },
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: BuyPrimaryButton(
                  label: 'Apply Filters',
                  onPressed: () => Navigator.pop(ctx),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Memoized search results to avoid re-filtering/re-sorting on unrelated rebuilds
  List<Product>? _cachedResults;
  List<Product>? _lastProductsRef;
  String? _lastQuery;
  String? _lastCategory;
  RangeValues? _lastPriceRange;
  double? _lastMinRating;
  bool? _lastInStockOnly;
  ProductSortOption? _lastSort;
  String? _lastVisualSummary;

  List<Product> _filteredProducts(AppState state) {
    final products = state.products;
    final canReuse = _cachedResults != null &&
        _lastProductsRef != null &&
        _lastProductsRef!.length == products.length &&
        _lastQuery == _query &&
        _lastCategory == _selectedCategory &&
        _lastPriceRange == _priceRange &&
        _lastMinRating == _minRating &&
        _lastInStockOnly == _inStockOnly &&
        _lastSort == _sort &&
        _lastVisualSummary == _visualSearchSummary &&
        (_lastProductsRef!.isEmpty ||
            identical(_lastProductsRef!.first, products.first));
    if (canReuse) return _cachedResults!;

    List<Product> base;
    if (_visualSearchSummary != null) {
      base = state.visualImageSearchMatches(_visualSearchSummary!);
    } else {
      base = List<Product>.from(products);
    }

    final q = _query.trim().toLowerCase();
    final tokens =
        q.isEmpty ? const <String>[] : q.split(' ').where((t) => t.isNotEmpty).toList();
    final results = base.where((p) {
      if (tokens.isEmpty &&
          _selectedCategory != 'All' &&
          p.category != _selectedCategory) {
        return false;
      }
      if (p.price < _priceRange.start || p.price > _priceRange.end) {
        return false;
      }
      if (p.rating < _minRating) return false;
      if (_inStockOnly && p.stock <= 0) return false;
      if (tokens.isEmpty) return true;

      final hay =
          '${p.name} ${p.brand} ${p.category} ${p.description} ${p.tags.join(' ')}'
              .toLowerCase();
      return tokens.every(hay.contains);
    }).toList();

    switch (_sort) {
      case ProductSortOption.priceLowHigh:
        results.sort((a, b) => a.price.compareTo(b.price));
        break;
      case ProductSortOption.priceHighLow:
        results.sort((a, b) => b.price.compareTo(a.price));
        break;
      case ProductSortOption.topRated:
        results.sort((a, b) => b.rating.compareTo(a.rating));
        break;
      case ProductSortOption.newest:
        results.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        break;
      case ProductSortOption.relevance:
        break;
    }
    _cachedResults = results;
    _lastProductsRef = products;
    _lastQuery = _query;
    _lastCategory = _selectedCategory;
    _lastPriceRange = _priceRange;
    _lastMinRating = _minRating;
    _lastInStockOnly = _inStockOnly;
    _lastSort = _sort;
    _lastVisualSummary = _visualSearchSummary;
    return results;
  }

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    context.select<AppState, ({int productsLen, int recentLen})>(
      (s) => (
        productsLen: s.products.length,
        recentLen: s.recentSearches.length,
      ),
    );
    final tokens = context.storeTokens;
    final suggestions = state.autoSuggestions(_query);
    final results = _filteredProducts(state);
    final width = MediaQuery.sizeOf(context).width;
    final crossAxisCount = width > 1050 ? 4 : (width > 700 ? 3 : 2);

    return SafeArea(
      child: Column(
        children: [
          // Search Bar + Voice + Image + Filter
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchCtrl,
                    focusNode: _focusNode,
                    onChanged: (v) {
                      setState(() {
                        _query = v;
                        _showSuggestions = true;
                        if (v.isNotEmpty) {
                          _visualSearchSummary = null;
                          _searchedImageBytes = null;
                        }
                      });
                      widget.onQueryChanged?.call(
                        v.trim().isNotEmpty || _visualSearchSummary != null,
                      );
                    },
                    onSubmitted: _applyQuery,
                    decoration: InputDecoration(
                      hintText: 'Smart search products, brands...',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _query.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear_rounded, size: 18),
                              onPressed: () => _applyQuery(''),
                            )
                          : null,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                LiquidTouchSurface(
                  mode: LiquidTouchMode.icon,
                  borderRadius: 16,
                  child: IconButton.filledTonal(
                    tooltip: 'Filters & Sort',
                    onPressed: () => _openFilterSheet(state),
                    icon: const Icon(Icons.tune_rounded),
                  ),
                ),
              ],
            ),
          ),

          // Live Auto-Suggestions Dropdown
          if (_showSuggestions && suggestions.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ThemeSurfaceCard(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_query.isEmpty && state.recentSearches.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 4,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Recent Searches',
                              style: Theme.of(context).textTheme.labelMedium
                                  ?.copyWith(color: tokens.textMuted),
                            ),
                            TextButton(
                              onPressed: state.clearRecentSearches,
                              style: TextButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                ),
                              ),
                              child: const Text('Clear'),
                            ),
                          ],
                        ),
                      ),
                    ...suggestions.map(
                      (s) => ListTile(
                        dense: true,
                        leading: Icon(
                          _query.isEmpty
                              ? Icons.history_rounded
                              : Icons.north_west_rounded,
                          size: 18,
                          color: tokens.textMuted,
                        ),
                        title: Text(s),
                        onTap: () => _applyQuery(s),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // Visual Search Active Banner
          if (_visualSearchSummary != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
              child: GlassContainer(
                padding: const EdgeInsets.all(10),
                child: Row(
                  children: [
                    if (_searchedImageBytes != null)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.memory(
                          _searchedImageBytes!,
                          width: 44,
                          height: 44,
                          fit: BoxFit.cover,
                        ),
                      )
                    else
                      Icon(
                        Icons.image_search_rounded,
                        color: tokens.buyActionColor,
                      ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Visual matches for "$_visualSearchSummary"',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, size: 18),
                      onPressed: () {
                        setState(() {
                          _visualSearchSummary = null;
                          _searchedImageBytes = null;
                        });
                        widget.onQueryChanged?.call(_query.trim().isNotEmpty);
                      },
                    ),
                  ],
                ),
              ),
            ),

          // Category chips row (hidden while typing in the search box)
          if (_query.trim().isEmpty) ...[
            SizedBox(
              height: 42,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                itemCount: state.categories.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final cat = state.categories[i];
                  final active = _selectedCategory == cat;
                  return ChoiceChip(
                    label: Text(cat),
                    selected: active,
                    selectedColor: tokens.buyActionColor,
                    labelStyle: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: active
                          ? tokens.buyActionForeground
                          : tokens.textPrimary,
                    ),
                    onSelected: (_) => setState(() => _selectedCategory = cat),
                  );
                },
              ),
            ),
            const SizedBox(height: 6),
          ],

          Expanded(
            child: results.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.search_off_rounded,
                          size: 56,
                          color: tokens.textMuted,
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'No matching products found',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextButton(
                          onPressed: () {
                            setState(() {
                              _query = '';
                              _searchCtrl.clear();
                              _selectedCategory = 'All';
                              _priceRange = const RangeValues(0, 100000);
                              _minRating = 0;
                              _inStockOnly = false;
                              _visualSearchSummary = null;
                            });
                            widget.onQueryChanged?.call(false);
                          },
                          child: const Text('Clear all filters'),
                        ),
                      ],
                    ),
                  )
                : GridView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 110),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossAxisCount,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.67,
                    ),
                    itemCount: results.length,
                    itemBuilder: (_, i) {
                      final product = results[i];
                      return ScrollWaveCard(
                        index: i,
                        child: Builder(
                          builder: (cardCtx) => ProductCard(
                            product: product,
                            heroPrefix: 'search',
                            onTap: () {
                              Navigator.of(context).push(
                                MotionRoute.containerMorph(
                                  sourceContext: cardCtx,
                                  startRadius: context.storeTokens.cardRadius,
                                  page: ProductDetailScreen(
                                    product: product,
                                    heroPrefix: 'search',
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
      ),
    );
  }
}
