import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../firebase_options.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import 'catalog_50.dart';
import 'push_service.dart';

class AppState extends ChangeNotifier {
  AppState({this.enableFirebase = true}) {
    _init();
  }

  /// Default bootstrap invite code used only if `app_config/admin` document
  /// in Cloud Firestore has not been created yet.
  static const String defaultAdminInviteCode = 'SNAP-ADMIN-2026';

  /// Public web download hub used for app/product sharing & App Links.
  static const String webStoreBaseUrl = 'https://ecommerce69-5a7ad.web.app';

  String get appShareUrl => '$webStoreBaseUrl/';

  String productShareUrl(String productId) =>
      '$webStoreBaseUrl/product/${Uri.encodeComponent(productId)}';

  final bool enableFirebase;
  final _uuid = const Uuid();
  SharedPreferences? _prefs;
  bool _firebaseReady = false;
  bool _googleSignInInitialized = false;
  bool _isBootstrapping = true;
  bool _isLoadingProducts = false;
  bool _isPlacingOrder = false;
  int? _requestedUserTab;

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _productsSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _ordersSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _reviewsSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _promosSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _bannersSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _ticketsSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _chatsSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _usersSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _selfUserSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sellerOrdersSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _payoutsSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _storeConfigSub;

  // Theme & Store settings
  StoreThemeStyle _themeStyle = StoreThemeStyle.softMinimalistClay;
  bool _isDarkMode = false;
  GlassLevel _glassLevel = GlassLevel.liquid;
  String _storeName = 'SnapMart';
  double _freeShippingThreshold = 999.0;
  int _lowStockThreshold = 10;
  int _returnWindowDays = 7;
  int _payoutWeekday = DateTime.monday;
  double _sellerShippingCharge = 50.0;
  bool _isNativeInrMigrated = false;
  double _defaultCommissionRate = 0.10;
  Map<String, double> _categoryCommissionRates = {};
  String _androidDownloadUrl = '';
  String _adminInviteCode = defaultAdminInviteCode;
  List<String> _customCategories = const [
    'Tech & Gaming',
    'Fashion',
    'Beauty & Care',
    'Organic & Grocery',
    'Home & Living',
    'Indie & Gifts',
  ];
  List<String> _customDeliveryTags = const [
    '15 mins',
    'Same Day',
    'Express 1-Day',
    '2-Day',
  ];

  // Authenticated User
  AppUser? _currentUser;
  List<AppUser> _allUsers = [];

  // Catalog, Cart, Wishlist, Reviews, Orders, Promos, Banners
  List<Product> _products = [];
  List<ProductReview> _reviews = [];
  List<CartItem> _cart = [];
  final Set<String> _wishlistIds = {};
  List<OrderModel> _orders = [];
  List<SellerOrderModel> _sellerOrders = [];
  List<PayoutRequestModel> _payoutRequests = [];
  List<PromoCodeModel> _promos = [];
  List<HeroBannerModel> _banners = [];
  List<String> _recentSearches = [];

  // Notifications & Push Banner
  final List<PushNotificationItem> _notifications = [];
  PushNotificationItem? _activePushBanner;
  Timer? _bannerTimer;
  AddedToCartPopupData? _activeCartPopup;
  Timer? _cartPopupTimer;
  String? _pendingDeepLinkProductId;
  final Map<String, Timer> _liveTrackingTimers = {};

  static const String defaultEmailOtpWebhookUrl =
      'https://script.google.com/macros/s/AKfycbymzcQSTHeRjxEjDIXk9ofLhGPOmS5r0AFoSriBK97SQRVFmCdq0cakSPPk8d2jR3Kl/exec';

  // Two-Factor Email OTP challenge & transport settings
  String? _twoFactorCode;
  DateTime? _twoFactorExpiry;
  int _twoFactorAttemptsLeft = 0;
  String _emailOtpWebhookUrl = defaultEmailOtpWebhookUrl;
  String _emailJsServiceId = '';
  String _emailJsTemplateId = '';
  String _emailJsPublicKey = '';
  String _pushWorkerUrl = '';
  String _pushSharedSecret = '';

  static const String appsScriptOtpTemplate = '''
function doPost(e) {
  var data = JSON.parse(e.postData.contents);
  MailApp.sendEmail({
    to: data.to,
    subject: data.subject || "SnapMart Verification Code",
    htmlBody: data.html || ("Your verification code is: <b>" + data.code + "</b>")
  });
  return ContentService.createTextOutput(JSON.stringify({ ok: true }))
    .setMimeType(ContentService.MimeType.JSON);
}''';

  // Support
  final List<SupportMessage> _supportMessages = [];
  List<SupportMessage> _remoteSupportChats = [];
  List<SupportTicket> _supportTickets = [];
  bool _liveAgentJoined = false;
  final List<String> _compareIds = [];

  static const double standardShippingFee = 49.0;
  static const double expressShippingFee = 99.0;
  static const double rewardPointValueInr = 1.0; // 1 pt = ₹1
  static final NumberFormat _inrFormat = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  );

  // Getters
  bool get isBootstrapping => _isBootstrapping;
  bool get isLoadingProducts => _isLoadingProducts;
  bool get firebaseReady => _firebaseReady;
  StoreThemeStyle get themeStyle => _themeStyle;
  bool get isDarkMode => _isDarkMode;
  GlassLevel get glassLevel => _glassLevel;
  String get storeName => _storeName;
  double get taxRate => 0.0;
  double get freeShippingThreshold => _freeShippingThreshold;
  int get lowStockThreshold => _lowStockThreshold;
  int get returnWindowDays => _returnWindowDays;
  int get payoutWeekday => _payoutWeekday;
  double get sellerShippingCharge => _sellerShippingCharge;
  DateTime get nextPayoutDate {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    var delta = (_payoutWeekday - today.weekday) % 7;
    if (delta == 0) delta = 7;
    return today.add(Duration(days: delta));
  }
  String get payoutDayName {
    const names = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    return names[(_payoutWeekday - 1).clamp(0, 6)];
  }
  double get totalMarketplaceRefunds => _sellerOrders
      .where((o) => o.payoutStatus == 'reversed' || o.status == OrderStatus.refunded)
      .fold<double>(0.0, (s, o) => s + o.grossAmount);
  double get totalOwedToSellers => _allUsers
      .where((u) => u.isSeller)
      .fold<double>(0.0, (s, u) => s + u.sellerBalance + u.sellerPendingBalance);
  bool get isNativeInrMigrated => _isNativeInrMigrated;
  double get defaultCommissionRate => _defaultCommissionRate;
  Map<String, double> get categoryCommissionRates =>
      Map.unmodifiable(_categoryCommissionRates);
  String get androidDownloadUrl => _androidDownloadUrl;
  String get adminInviteCode => _adminInviteCode;
  AppUser? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;
  bool get isAdmin => _currentUser?.isAdmin ?? false;
  bool get isSeller => _currentUser?.isSeller ?? false;
  bool get isApprovedSeller => _currentUser?.isApprovedSeller ?? false;
  bool get isPendingSeller =>
      isSeller && _currentUser?.sellerStatus == SellerApprovalStatus.pending;
  bool get isRejectedSeller =>
      isSeller && _currentUser?.sellerStatus == SellerApprovalStatus.rejected;

  double commissionRateForCategory(String category) {
    final override = _categoryCommissionRates[category];
    if (override != null && override >= 0 && override <= 0.60) {
      return override;
    }
    return _defaultCommissionRate;
  }

  List<AppUser> get allUsers => List.unmodifiable(_allUsers);
  List<AppUser> get allSellers =>
      _allUsers.where((u) => u.isSeller).toList();
  List<AppUser> get pendingSellers => _allUsers
      .where(
        (u) => u.isSeller && u.sellerStatus == SellerApprovalStatus.pending,
      )
      .toList();

  /// Storefront products visible to shoppers (ONLY Admin-approved items).
  List<Product> get products => List.unmodifiable(
    _products.where((p) => p.approvalStatus == ProductApprovalStatus.approved),
  );

  /// All products across all approval statuses (used by Admin Moderation & Seller inventory).
  List<Product> get allProducts => List.unmodifiable(_products);

  List<Product> get pendingApprovalProducts => _products
      .where((p) => p.approvalStatus == ProductApprovalStatus.pending)
      .toList()
    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  List<Product> get currentSellerProducts {
    final uid = _currentUser?.uid;
    if (uid == null) return const [];
    return _products.where((p) => p.sellerId == uid).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  List<SellerOrderModel> get sellerOrders => List.unmodifiable(_sellerOrders);

  List<SellerOrderModel> get currentSellerOrders {
    final uid = _currentUser?.uid;
    if (uid == null) return const [];
    return _sellerOrders.where((o) => o.sellerId == uid).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  List<PayoutRequestModel> get payoutRequests =>
      List.unmodifiable(_payoutRequests);

  List<PayoutRequestModel> get currentSellerPayouts {
    final uid = _currentUser?.uid;
    if (uid == null) return const [];
    return _payoutRequests.where((p) => p.sellerId == uid).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  double get totalPlatformCommission => _sellerOrders
      .where((o) => o.payoutStatus != 'reversed' && o.status != OrderStatus.refunded)
      .fold<double>(0.0, (acc, o) => acc + o.commissionAmount);

  double get totalMarketplaceGmv => _sellerOrders
      .where((o) => o.payoutStatus != 'reversed' && o.status != OrderStatus.refunded)
      .fold<double>(0.0, (acc, o) => acc + o.grossAmount);
  List<ProductReview> get reviews => List.unmodifiable(_reviews);
  List<CartItem> get cart => List.unmodifiable(_cart);
  Set<String> get wishlistIds => Set.unmodifiable(_wishlistIds);
  List<OrderModel> get orders => List.unmodifiable(_orders);
  List<PromoCodeModel> get promos => List.unmodifiable(_promos);
  List<PromoCodeModel> get activePromos =>
      _promos.where((p) => p.isCurrentlyValid).toList();
  PromoCodeModel? get activeFlashPromo {
    final valid = activePromos;
    if (valid.isEmpty) return null;
    return valid.firstWhere(
      (p) => p.isFlashBanner,
      orElse: () => valid.first,
    );
  }

  List<HeroBannerModel> get banners => List.unmodifiable(_banners);
  List<HeroBannerModel> get activeBanners =>
      _banners.where((b) => b.isActive).toList()
        ..sort((a, b) => a.orderIndex.compareTo(b.orderIndex));

  List<String> get availableCategories {
    final set = <String>{..._customCategories};
    for (final p in _products) {
      if (p.category.trim().isNotEmpty) set.add(p.category.trim());
    }
    return set.toList();
  }

  List<String> get availableDeliveryTags =>
      List.unmodifiable(_customDeliveryTags);

  List<String> get recentSearches => List.unmodifiable(_recentSearches);
  List<PushNotificationItem> get notifications =>
      List.unmodifiable(_notifications);
  PushNotificationItem? get activePushBanner => _activePushBanner;
  AddedToCartPopupData? get activeCartPopup => _activeCartPopup;
  String? get pendingDeepLinkProductId => _pendingDeepLinkProductId;

  void setPendingDeepLinkProduct(String productId) {
    final trimmed = productId.trim();
    if (trimmed.isEmpty) return;
    _pendingDeepLinkProductId = trimmed;
    notifyListeners();
  }

  String? consumePendingDeepLinkProduct() {
    final id = _pendingDeepLinkProductId;
    _pendingDeepLinkProductId = null;
    return id;
  }

  void dismissCartPopup() {
    _cartPopupTimer?.cancel();
    if (_activeCartPopup == null) return;
    _activeCartPopup = null;
    notifyListeners();
  }
  List<SupportMessage> get supportMessages {
    if (_remoteSupportChats.isEmpty) {
      return List.unmodifiable(_supportMessages);
    }
    final uid = _currentUser?.uid;
    final userChats = _remoteSupportChats
        .where((m) => uid == null || m.userId == uid)
        .toList();
    if (userChats.isEmpty) return List.unmodifiable(_supportMessages);
    return [..._supportMessages, ...userChats]
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
  }

  Map<String, List<SupportMessage>> get supportChatThreads {
    final map = <String, List<SupportMessage>>{};
    for (final m in _remoteSupportChats) {
      if (m.userId.isEmpty) continue;
      map.putIfAbsent(m.userId, () => []).add(m);
    }
    for (final list in map.values) {
      list.sort((a, b) => a.timestamp.compareTo(b.timestamp));
    }
    return map;
  }

  List<SupportTicket> get supportTickets => List.unmodifiable(_supportTickets);
  bool get liveAgentJoined => _liveAgentJoined;
  String get emailOtpWebhookUrl => _emailOtpWebhookUrl;
  String get emailJsServiceId => _emailJsServiceId;
  String get emailJsTemplateId => _emailJsTemplateId;
  String get emailJsPublicKey => _emailJsPublicKey;
  String get pushWorkerUrl => _pushWorkerUrl;
  String get pushSharedSecret => _pushSharedSecret;
  bool get isPushWorkerConfigured => _pushWorkerUrl.trim().isNotEmpty;
  bool get isEmailOtpConfigured =>
      _emailOtpWebhookUrl.trim().isNotEmpty ||
      (_emailJsServiceId.trim().isNotEmpty &&
          _emailJsTemplateId.trim().isNotEmpty &&
          _emailJsPublicKey.trim().isNotEmpty);

  int? get requestedUserTab => _requestedUserTab;

  void requestUserTab(int tabIndex) {
    _requestedUserTab = tabIndex;
    notifyListeners();
  }

  int? consumeRequestedUserTab() {
    final tab = _requestedUserTab;
    _requestedUserTab = null;
    return tab;
  }

  final Map<String, Product> _productsById = {};

  void _rebuildProductIndex() {
    _productsById
      ..clear()
      ..addEntries(_products.map((p) => MapEntry(p.id, p)));
  }

  Product liveProductFor(Product fallback) {
    final indexed = _productsById[fallback.id];
    if (indexed != null) return indexed;
    if (_productsById.isEmpty && _products.isNotEmpty) {
      _rebuildProductIndex();
      return _productsById[fallback.id] ?? fallback;
    }
    return fallback;
  }

  int get cartCount => _cart.fold<int>(0, (acc, i) => acc + i.quantity);
  int get totalStock => _products.fold<int>(0, (acc, p) => acc + p.stock);
  int get wishlistCount => _wishlistIds.length;
  int get unreadNotificationCount =>
      _notifications.where((n) => !n.isRead).length;

  double get cartSubtotal => _cart.fold<double>(
    0,
    (acc, item) => acc + liveProductFor(item.product).price * item.quantity,
  );

  List<Product> get wishlistProducts =>
      _products.where((p) => _wishlistIds.contains(p.id)).toList();

  List<Product> get comparedProducts {
    if (_compareIds.isEmpty) return const [];
    if (_productsById.isEmpty && _products.isNotEmpty) {
      _rebuildProductIndex();
    }
    return _compareIds
        .map((id) => _productsById[id])
        .whereType<Product>()
        .toList();
  }

  bool isCompared(String productId) => _compareIds.contains(productId);

  String? toggleCompare(Product product) {
    if (_compareIds.contains(product.id)) {
      _compareIds.remove(product.id);
      notifyListeners();
      return null;
    }
    if (_compareIds.length >= 2) {
      return 'You can compare up to 2 items at a time. Clear one to switch.';
    }
    _compareIds.add(product.id);
    notifyListeners();
    return null;
  }

  void clearCompare() {
    if (_compareIds.isEmpty) return;
    _compareIds.clear();
    notifyListeners();
  }

  int get userRewardPoints => _currentUser?.rewardPoints ?? 0;

  double get userWalletBalance => _currentUser?.walletBalance ?? 0.0;

  List<WalletTransaction> get userWalletTransactions =>
      List.unmodifiable(_currentUser?.walletTransactions ?? const []);

  double previewWalletUsage(double orderTotal) {
    final bal = userWalletBalance;
    if (bal <= 0 || orderTotal <= 0) return 0.0;
    final used = bal < orderTotal ? bal : orderTotal;
    return double.parse(used.toStringAsFixed(4));
  }

  Future<void> _adjustUserWallet({
    required String userId,
    required double delta,
    required String title,
    String? orderId,
  }) async {
    if (delta == 0) return;
    final tx = WalletTransaction(
      id: 'wtx-${_uuid.v4().substring(0, 8)}',
      type: delta > 0 ? WalletTxType.credit : WalletTxType.debit,
      amount: delta.abs(),
      title: title,
      createdAt: DateTime.now(),
      orderId: orderId,
    );

    if (_currentUser?.uid == userId) {
      final current = _currentUser!;
      final nextBal = double.parse(
        (current.walletBalance + delta).clamp(0.0, 9999999.0).toStringAsFixed(4),
      );
      final nextTx = [tx, ...current.walletTransactions].take(50).toList();
      await updateUserProfile(
        current.copyWith(
          walletBalance: nextBal,
          walletTransactions: nextTx,
        ),
      );
      return;
    }

    final uIdx = _allUsers.indexWhere((u) => u.uid == userId);
    if (uIdx >= 0) {
      final u = _allUsers[uIdx];
      final nextBal = double.parse(
        (u.walletBalance + delta).clamp(0.0, 9999999.0).toStringAsFixed(4),
      );
      final nextTx = [tx, ...u.walletTransactions].take(50).toList();
      _allUsers[uIdx] = u.copyWith(
        walletBalance: nextBal,
        walletTransactions: nextTx,
      );
    }

    if (_firebaseReady) {
      unawaited(
        FirebaseFirestore.instance
            .collection('users')
            .doc(userId)
            .set({
              'walletBalance': FieldValue.increment(delta),
              'walletTransactions': FieldValue.arrayUnion([tx.toMap()]),
            }, SetOptions(merge: true))
            .catchError((Object e) => _handleFirestoreError('wallet update', e)),
      );
    }
    notifyListeners();
  }

  ({int pointsToUse, double discountUsd}) previewPointsRedemption(
    double subtotalAfterPromo,
  ) {
    final pts = userRewardPoints;
    if (pts <= 0 || subtotalAfterPromo <= 0) {
      return (pointsToUse: 0, discountUsd: 0.0);
    }
    final maxDiscount = subtotalAfterPromo * 0.50;
    final maxPointsByCap = (maxDiscount / rewardPointValueInr).floor();
    final used = pts < maxPointsByCap ? pts : maxPointsByCap;
    final discount = double.parse((used * rewardPointValueInr).toStringAsFixed(2));
    return (pointsToUse: used, discountUsd: discount);
  }

  bool hasRestockAlert(String productId) =>
      _currentUser?.restockAlertIds.contains(productId) ?? false;

  Future<void> toggleRestockAlert(String productId) async {
    final user = _currentUser;
    if (user == null) return;
    final next = List<String>.from(user.restockAlertIds);
    if (next.contains(productId)) {
      next.remove(productId);
    } else {
      next.add(productId);
    }
    await updateUserProfile(user.copyWith(restockAlertIds: next));
  }

  List<String> get categories {
    final cats = <String>{'All', ...availableCategories};
    return cats.toList();
  }

  List<OrderModel> get currentUserOrders {
    if (_currentUser == null) return const [];
    return _orders
        .where((o) => o.userId == _currentUser!.uid)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  String formatPrice(double inrAmount) {
    return _inrFormat.format(inrAmount.round());
  }

  Future<void> _init() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      _loadLocalPreferences();
      if (enableFirebase) {
        await _initFirebase();
        await _restoreFirebaseSession();
      }
      await _loadCatalogAndReviews();
      _initSupportGreeting();
    } catch (_) {
      _products = [];
      _reviews = [];
    } finally {
      _isBootstrapping = false;
      notifyListeners();
    }
  }

  Future<void> _initFirebase() async {
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        ).timeout(const Duration(seconds: 8));
      }
      _firebaseReady = true;
    } catch (_) {
      _firebaseReady = false;
    }
  }

  Future<void> _restoreFirebaseSession() async {
    if (!_firebaseReady) return;
    User? fbUser = FirebaseAuth.instance.currentUser;
    if (kIsWeb && fbUser == null) {
      try {
        final redirect = await FirebaseAuth.instance
            .getRedirectResult()
            .timeout(const Duration(seconds: 6));
        fbUser = redirect.user ?? FirebaseAuth.instance.currentUser;
      } catch (_) {}
    }
    if (fbUser == null) {
      _currentUser = null;
      return;
    }
    await _loadOrCreateFirestoreProfile(
      fbUser,
      isGoogleAccount: fbUser.providerData.any(
        (p) => p.providerId == 'google.com',
      ),
    );
    _subscribeToFirestoreCollections();
  }

  void _loadLocalPreferences() {
    final themeIndex = _prefs?.getInt('theme_style');
    if (themeIndex != null &&
        themeIndex >= 0 &&
        themeIndex < StoreThemeStyle.values.length) {
      _themeStyle = StoreThemeStyle.values[themeIndex];
    }
    _isDarkMode = _prefs?.getBool('is_dark_mode') ?? false;
    final glassIndex = _prefs?.getInt('glass_level');
    if (glassIndex != null &&
        glassIndex >= 0 &&
        glassIndex < GlassLevel.values.length) {
      _glassLevel = GlassLevel.values[glassIndex];
    }
    final savedStore = _prefs?.getString('store_name');
    if (savedStore == null || savedStore.trim().isEmpty || savedStore == 'AuraMart') {
      _storeName = 'SnapMart';
    } else {
      _storeName = savedStore;
    }
    _freeShippingThreshold = _prefs?.getDouble('free_shipping') ?? 999.0;
    _returnWindowDays = (_prefs?.getInt('return_window_days') ?? 7).clamp(1, 30);
    _payoutWeekday = (_prefs?.getInt('payout_weekday') ?? DateTime.monday).clamp(1, 7);
    _sellerShippingCharge = (_prefs?.getDouble('seller_shipping_charge') ?? 50.0).clamp(0.0, 500.0);
    _androidDownloadUrl = _prefs?.getString('android_download_url') ?? '';
    final hasSavedWebhook = _prefs?.containsKey('email_otp_webhook') ?? false;
    final savedWebhook = _prefs?.getString('email_otp_webhook') ?? '';
    _emailJsServiceId = _prefs?.getString('emailjs_service_id') ?? '';
    _emailJsTemplateId = _prefs?.getString('emailjs_template_id') ?? '';
    _emailJsPublicKey = _prefs?.getString('emailjs_public_key') ?? '';
    _pushWorkerUrl = _prefs?.getString('push_worker_url') ?? '';
    _pushSharedSecret = _prefs?.getString('push_shared_secret') ?? '';
    if (hasSavedWebhook) {
      _emailOtpWebhookUrl = _normalizeAppsScriptUrl(savedWebhook);
    } else if (_emailJsServiceId.isNotEmpty) {
      _emailOtpWebhookUrl = '';
    } else {
      _emailOtpWebhookUrl = defaultEmailOtpWebhookUrl;
    }

    final recent = _prefs?.getStringList('recent_searches');
    if (recent != null && recent.isNotEmpty) {
      _recentSearches = recent;
    }

    // Cart and wishlist are scoped per signed-in user UID so items never
    // leak across accounts. Do not load global legacy keys on bootstrap.
  }

  String _cartKeyFor(String uid) => 'cart_items_$uid';
  String _wishlistKeyFor(String uid) => 'wishlist_ids_$uid';

  void _loadUserLocalCollections(String uid) {
    _wishlistIds.clear();
    _cart = [];
    _compareIds.clear();

    final wishlistRaw = _prefs?.getStringList(_wishlistKeyFor(uid));
    if (wishlistRaw != null) {
      _wishlistIds.addAll(wishlistRaw);
    }

    final cartRaw = _prefs?.getString(_cartKeyFor(uid));
    if (cartRaw != null) {
      try {
        final list = jsonDecode(cartRaw) as List<dynamic>;
        _cart = list
            .whereType<Map>()
            .map((e) => CartItem.fromMap(Map<String, dynamic>.from(e)))
            .toList();
      } catch (_) {}
    }
  }

  Future<void> _loadCatalogAndReviews() async {
    if (_firebaseReady) {
      _subscribeToProducts();
      _subscribeToReviews();
      _subscribeToPublicCmsAndConfig();
    }
  }

  void _subscribeToPublicCmsAndConfig() {
    _promosSub?.cancel();
    _promosSub = FirebaseFirestore.instance
        .collection('promos')
        .snapshots()
        .listen(
          (snap) {
            _promos = snap.docs
                .map((d) => PromoCodeModel.fromMap({...d.data(), 'id': d.id}))
                .toList()
              ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
            notifyListeners();
          },
          onError: (Object e) => _handleFirestoreListenerError('promos', e),
        );

    _bannersSub?.cancel();
    _bannersSub = FirebaseFirestore.instance
        .collection('banners')
        .snapshots()
        .listen(
          (snap) {
            _banners = snap.docs
                .map((d) => HeroBannerModel.fromMap({...d.data(), 'id': d.id}))
                .toList()
              ..sort((a, b) => a.orderIndex.compareTo(b.orderIndex));
            notifyListeners();
          },
          onError: (Object e) => _handleFirestoreListenerError('banners', e),
        );

    _storeConfigSub?.cancel();
    _storeConfigSub = FirebaseFirestore.instance
        .collection('app_config')
        .doc('store')
        .snapshots()
        .listen(
          (doc) {
            if (!doc.exists || doc.data() == null) return;
            final data = doc.data()!;
            final incomingName = (data['storeName'] ?? _storeName).toString();
            _storeName =
                (incomingName.trim().isEmpty || incomingName == 'AuraMart')
                    ? 'SnapMart'
                    : incomingName;
            _freeShippingThreshold =
                (data['freeShippingThreshold'] as num?)?.toDouble() ??
                _freeShippingThreshold;
            _lowStockThreshold =
                (data['lowStockThreshold'] as num?)?.toInt() ??
                _lowStockThreshold;
            _returnWindowDays =
                ((data['returnWindowDays'] as num?)?.toInt() ?? _returnWindowDays)
                    .clamp(1, 30);
            _payoutWeekday =
                ((data['payoutWeekday'] as num?)?.toInt() ?? _payoutWeekday)
                    .clamp(1, 7);
            _sellerShippingCharge =
                ((data['sellerShippingCharge'] as num?)?.toDouble() ??
                        _sellerShippingCharge)
                    .clamp(0.0, 500.0);
            _isNativeInrMigrated = data['currencyUnit'] == 'INR';
            _defaultCommissionRate =
                ((data['defaultCommissionRate'] as num?)?.toDouble() ??
                        _defaultCommissionRate)
                    .clamp(0.0, 0.60);
            if (data['categoryCommissionRates'] is Map) {
              final next = <String, double>{};
              (data['categoryCommissionRates'] as Map).forEach((k, v) {
                final rate = (v as num?)?.toDouble();
                if (rate != null && rate >= 0 && rate <= 0.60) {
                  next[k.toString()] = rate;
                }
              });
              _categoryCommissionRates = next;
            }
            if (data.containsKey('androidDownloadUrl')) {
              _androidDownloadUrl = (data['androidDownloadUrl'] ?? '')
                  .toString()
                  .trim();
              _prefs?.setString('android_download_url', _androidDownloadUrl);
            }
            if (data['customCategories'] is List) {
              _customCategories = (data['customCategories'] as List)
                  .map((e) => e.toString())
                  .where((e) => e.isNotEmpty)
                  .toList();
            }
            if (data['customDeliveryTags'] is List) {
              _customDeliveryTags = (data['customDeliveryTags'] as List)
                  .map((e) => e.toString())
                  .where((e) => e.isNotEmpty)
                  .toList();
            }
            if (data.containsKey('emailJsServiceId')) {
              _emailJsServiceId = (data['emailJsServiceId'] ?? '').toString().trim();
              _prefs?.setString('emailjs_service_id', _emailJsServiceId);
            }
            if (data.containsKey('emailJsTemplateId')) {
              _emailJsTemplateId = (data['emailJsTemplateId'] ?? '').toString().trim();
              _prefs?.setString('emailjs_template_id', _emailJsTemplateId);
            }
            if (data.containsKey('emailJsPublicKey')) {
              _emailJsPublicKey = (data['emailJsPublicKey'] ?? '').toString().trim();
              _prefs?.setString('emailjs_public_key', _emailJsPublicKey);
            }
            if (data.containsKey('emailOtpWebhookUrl')) {
              final remoteWebhook = _normalizeAppsScriptUrl(
                (data['emailOtpWebhookUrl'] ?? '').toString(),
              );
              if (remoteWebhook.isNotEmpty) {
                _emailOtpWebhookUrl = remoteWebhook;
                _prefs?.setString('email_otp_webhook', _emailOtpWebhookUrl);
              } else if (_emailJsServiceId.isNotEmpty) {
                _emailOtpWebhookUrl = '';
              }
            }
            if (data.containsKey('pushWorkerUrl')) {
              _pushWorkerUrl = (data['pushWorkerUrl'] ?? '').toString().trim();
              _prefs?.setString('push_worker_url', _pushWorkerUrl);
            }
            if (data.containsKey('pushSharedSecret')) {
              _pushSharedSecret =
                  (data['pushSharedSecret'] ?? '').toString().trim();
              _prefs?.setString('push_shared_secret', _pushSharedSecret);
            }
            notifyListeners();
          },
          onError: (Object e) => _handleFirestoreListenerError('store config', e),
        );
  }

  void _subscribeToProducts() {
    _productsSub?.cancel();
    if (_products.isEmpty) {
      _isLoadingProducts = true;
      notifyListeners();
    }
    _productsSub = FirebaseFirestore.instance
        .collection('products')
        .snapshots()
        .listen(
          (snap) {
            _isLoadingProducts = false;
            _products = snap.docs
                .map((d) => Product.fromMap({...d.data(), 'id': d.id}))
                .toList()
              ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
            _rebuildProductIndex();
            notifyListeners();
          },
          onError: (_) {
            _isLoadingProducts = false;
            notifyListeners();
          },
        );
  }

  void _subscribeToReviews() {
    _reviewsSub?.cancel();
    _reviewsSub = FirebaseFirestore.instance
        .collection('reviews')
        .snapshots()
        .listen(
          (snap) {
            _reviews = snap.docs
                .map((d) => ProductReview.fromMap({...d.data(), 'id': d.id}))
                .toList()
              ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
            notifyListeners();
          },
          onError: (Object e) => _handleFirestoreListenerError('reviews', e),
        );
  }

  void _subscribeToFirestoreCollections() {
    if (!_firebaseReady || _currentUser == null) return;
    unawaited(
      PushNotificationService.instance.initialize(
        onTapPayload: (data) {
          final orderId = (data['orderId'] ?? '').toString();
          if (orderId.isNotEmpty && _currentUser != null && !_currentUser!.isAdmin && !_currentUser!.isSeller) {
            requestUserTab(2); // Orders tab
          }
          final productId = (data['productId'] ?? '').toString();
          if (productId.isNotEmpty) {
            setPendingDeepLinkProduct(productId);
          }
        },
        onForegroundMessage: (title, body, data) {
          emitPushNotification(
            title: title,
            body: body,
            orderId: data['orderId']?.toString(),
            isPromo: data['type'] == 'promo',
          );
        },
      ).then((_) {
        final u = _currentUser;
        if (u != null) {
          return PushNotificationService.instance.syncUser(
            u,
            firebaseReady: _firebaseReady,
          );
        }
        return null;
      }),
    );
    _subscribeToProducts();
    _subscribeToPublicCmsAndConfig();
    _attachRoleScopedListeners();

    _selfUserSub?.cancel();
    final selfUid = _currentUser!.uid;
    _selfUserSub = FirebaseFirestore.instance
        .collection('users')
        .doc(selfUid)
        .snapshots()
        .listen(
          (doc) {
            final data = doc.data();
            if (data == null || _currentUser?.uid != selfUid) return;
            final updated = AppUser.fromMap({...data, 'uid': doc.id});
            if (updated.isDisabled) {
              unawaited(signOut());
              return;
            }
            final prev = _currentUser;
            _currentUser = updated;
            final roleChanged = prev != null &&
                (prev.role != updated.role ||
                    prev.sellerStatus != updated.sellerStatus);
            if (roleChanged) {
              _attachRoleScopedListeners();
            }
            if (roleChanged ||
                (prev != null && prev.promoAlerts != updated.promoAlerts)) {
              unawaited(
                PushNotificationService.instance.syncUser(
                  updated,
                  firebaseReady: _firebaseReady,
                ),
              );
            }
            notifyListeners();
          },
          onError: (Object e) => _handleFirestoreListenerError('current user', e),
        );
  }

  void _attachRoleScopedListeners() {
    final user = _currentUser;
    if (user == null || !_firebaseReady) return;

    _ordersSub?.cancel();
    final ordersRef = FirebaseFirestore.instance.collection('orders');
    final query = user.isAdmin
        ? ordersRef
        : ordersRef.where('userId', isEqualTo: user.uid);

    _ordersSub = query.snapshots().listen(
      (snap) {
        _orders = snap.docs
            .map((d) => OrderModel.fromMap({...d.data(), 'id': d.id}))
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        notifyListeners();
      },
      onError: (Object e) => _handleFirestoreListenerError('orders', e),
    );

    _ticketsSub?.cancel();
    final ticketsRef = FirebaseFirestore.instance.collection('support_tickets');
    final ticketsQuery = user.isAdmin
        ? ticketsRef
        : ticketsRef.where('userId', isEqualTo: user.uid);
    _ticketsSub = ticketsQuery.snapshots().listen(
      (snap) {
        _supportTickets = snap.docs
            .map((d) => SupportTicket.fromMap({...d.data(), 'id': d.id}))
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        notifyListeners();
      },
      onError: (Object e) => _handleFirestoreListenerError('support tickets', e),
    );

    _chatsSub?.cancel();
    final chatsRef = FirebaseFirestore.instance.collection('support_chats');
    final chatsQuery = user.isAdmin
        ? chatsRef
        : chatsRef.where('userId', isEqualTo: user.uid);
    _chatsSub = chatsQuery.snapshots().listen(
      (snap) {
        _remoteSupportChats = snap.docs
            .map((d) => SupportMessage.fromMap({...d.data(), 'id': d.id}))
            .toList()
          ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
        notifyListeners();
      },
      onError: (Object e) => _handleFirestoreListenerError('support chats', e),
    );

    _usersSub?.cancel();
    if (user.isAdmin) {
      _usersSub = FirebaseFirestore.instance
          .collection('users')
          .snapshots()
          .listen(
            (snap) {
              _allUsers = snap.docs
                  .map((d) => AppUser.fromMap({...d.data(), 'uid': d.id}))
                  .toList();
              notifyListeners();
            },
            onError: (Object e) => _handleFirestoreListenerError('users', e),
          );
      unawaited(_loadAdminInviteCode());
    } else {
      _usersSub = null;
      _allUsers = [];
    }

    _sellerOrdersSub?.cancel();
    if (user.isAdmin || user.isSeller) {
      final soRef = FirebaseFirestore.instance.collection('seller_orders');
      final soQuery = user.isAdmin
          ? soRef
          : soRef.where('sellerId', isEqualTo: user.uid);
      _sellerOrdersSub = soQuery.snapshots().listen(
        (snap) {
          _sellerOrders = snap.docs
              .map((d) => SellerOrderModel.fromMap({...d.data(), 'id': d.id}))
              .toList()
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
          notifyListeners();
        },
        onError: (Object e) => _handleFirestoreListenerError('seller orders', e),
      );
    } else {
      _sellerOrdersSub = null;
      _sellerOrders = [];
    }

    _payoutsSub?.cancel();
    if (user.isAdmin || user.isSeller) {
      final payRef = FirebaseFirestore.instance.collection('payout_requests');
      final payQuery = user.isAdmin
          ? payRef
          : payRef.where('sellerId', isEqualTo: user.uid);
      _payoutsSub = payQuery.snapshots().listen(
        (snap) {
          _payoutRequests = snap.docs
              .map((d) => PayoutRequestModel.fromMap({...d.data(), 'id': d.id}))
              .toList()
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
          notifyListeners();
        },
        onError: (Object e) => _handleFirestoreListenerError('payout requests', e),
      );
    } else {
      _payoutsSub = null;
      _payoutRequests = [];
    }
  }

  Future<void> _loadAdminInviteCode() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('app_config')
          .doc('admin')
          .get();
      if (doc.exists && doc.data() != null) {
        final code = (doc.data()!['inviteCode'] ?? '').toString().trim();
        if (code.isNotEmpty) {
          _adminInviteCode = code;
          notifyListeners();
        }
      }
    } catch (_) {}
  }

  void _initSupportGreeting() {
    if (_supportMessages.isNotEmpty) return;
    _supportMessages.add(
      SupportMessage(
        id: _uuid.v4(),
        isUser: false,
        senderLabel: 'SnapMart AI Assistant',
        text:
            'Hi! I’m your 24/7 shopping & order assistant. Ask me about live order tracking, returns & refunds, promo codes, or product recommendations.',
        timestamp: DateTime.now(),
        quickReplies: const [
          'Track my latest order',
          'Any promo codes?',
          'How do returns work?',
          'Recommend tech gear',
        ],
      ),
    );
  }

  // ==================== THEME & STORE SETTINGS ====================

  Future<void> setThemeStyle(StoreThemeStyle style, {bool? darkOverride}) async {
    _themeStyle = style;
    // Preserve the user's chosen Light/Dark mode when switching theme colors.
    if (darkOverride != null) {
      _isDarkMode = darkOverride;
      await _prefs?.setBool('is_dark_mode', _isDarkMode);
    }
    await _prefs?.setInt('theme_style', style.index);
    notifyListeners();
  }

  Future<void> toggleDarkMode([bool? value]) async {
    final next = value ?? !_isDarkMode;
    if (_isDarkMode == next) return;
    _isDarkMode = next;
    notifyListeners();
    unawaited(_prefs?.setBool('is_dark_mode', _isDarkMode) ?? Future.value());
  }

  Future<void> setGlassLevel(GlassLevel level) async {
    if (_glassLevel == level) return;
    _glassLevel = level;
    await _prefs?.setInt('glass_level', level.index);
    notifyListeners();
  }

  Future<void> updateStoreSettings({
    required String storeName,
    double taxRate = 0.0,
    required double freeShippingThreshold,
    int? lowStockThreshold,
    int? returnWindowDays,
    int? payoutWeekday,
    double? sellerShippingCharge,
    String? androidDownloadUrl,
    List<String>? customCategories,
    List<String>? customDeliveryTags,
  }) async {
    _storeName = storeName.trim();
    _freeShippingThreshold = freeShippingThreshold.clamp(0.0, 50000.0);
    if (lowStockThreshold != null) {
      _lowStockThreshold = lowStockThreshold.clamp(1, 200);
    }
    if (returnWindowDays != null) {
      _returnWindowDays = returnWindowDays.clamp(1, 30);
      await _prefs?.setInt('return_window_days', _returnWindowDays);
    }
    if (payoutWeekday != null) {
      _payoutWeekday = payoutWeekday.clamp(1, 7);
      await _prefs?.setInt('payout_weekday', _payoutWeekday);
    }
    if (sellerShippingCharge != null) {
      _sellerShippingCharge = sellerShippingCharge.clamp(0.0, 500.0);
      await _prefs?.setDouble('seller_shipping_charge', _sellerShippingCharge);
    }
    if (androidDownloadUrl != null) {
      _androidDownloadUrl = androidDownloadUrl.trim();
    }
    if (customCategories != null && customCategories.isNotEmpty) {
      _customCategories = customCategories;
    }
    if (customDeliveryTags != null && customDeliveryTags.isNotEmpty) {
      _customDeliveryTags = customDeliveryTags;
    }
    await _prefs?.setString('store_name', _storeName);
    await _prefs?.setDouble('tax_rate', 0.0);
    await _prefs?.setDouble('free_shipping', _freeShippingThreshold);
    await _prefs?.setString('android_download_url', _androidDownloadUrl);
    if (_firebaseReady) {
      await FirebaseFirestore.instance
          .collection('app_config')
          .doc('store')
          .set({
            'storeName': _storeName,
            'taxRate': 0.0,
            'freeShippingThreshold': _freeShippingThreshold,
            'lowStockThreshold': _lowStockThreshold,
            'returnWindowDays': _returnWindowDays,
            'payoutWeekday': _payoutWeekday,
            'sellerShippingCharge': _sellerShippingCharge,
            'currencyUnit': 'INR',
            'androidDownloadUrl': _androidDownloadUrl,
            'customCategories': _customCategories,
            'customDeliveryTags': _customDeliveryTags,
          }, SetOptions(merge: true))
          .catchError((Object e) => _handleFirestoreError('store settings', e));
    }
    notifyListeners();
  }

  String _normalizeAppsScriptUrl(String raw) {
    final trimmed = raw.trim().replaceFirst(
      RegExp(r'/macros/u/\d+/s/'),
      '/macros/s/',
    );
    if (trimmed.isEmpty) return '';
    // Automatically recover if a valid Apps Script URL was accidentally pasted
    // inside an existing URL string.
    final matches = RegExp(
      r'https://script\.google\.com/macros/s/[A-Za-z0-9_-]+/exec',
    ).allMatches(trimmed).toList();
    if (matches.isNotEmpty) return matches.last.group(0)!;
    return trimmed;
  }

  Future<String?> updateEmailOtpSettings({
    required String webhookUrl,
    required String emailJsServiceId,
    required String emailJsTemplateId,
    required String emailJsPublicKey,
  }) async {
    _emailOtpWebhookUrl = _normalizeAppsScriptUrl(webhookUrl);
    _emailJsServiceId = emailJsServiceId.trim();
    _emailJsTemplateId = emailJsTemplateId.trim();
    _emailJsPublicKey = emailJsPublicKey.trim();

    await _prefs?.setString('email_otp_webhook', _emailOtpWebhookUrl);
    await _prefs?.setString('emailjs_service_id', _emailJsServiceId);
    await _prefs?.setString('emailjs_template_id', _emailJsTemplateId);
    await _prefs?.setString('emailjs_public_key', _emailJsPublicKey);

    String? syncError;
    if (_firebaseReady) {
      try {
        await FirebaseFirestore.instance
            .collection('app_config')
            .doc('store')
            .set({
              'emailOtpWebhookUrl': _emailOtpWebhookUrl,
              'emailJsServiceId': _emailJsServiceId,
              'emailJsTemplateId': _emailJsTemplateId,
              'emailJsPublicKey': _emailJsPublicKey,
            }, SetOptions(merge: true))
            .timeout(const Duration(seconds: 6));
      } catch (e) {
        syncError = 'Saved locally on this device, but Firestore sync failed: $e';
      }
    }
    notifyListeners();
    return syncError;
  }

  Future<String?> updatePushWorkerSettings({
    required String workerUrl,
    required String sharedSecret,
  }) async {
    _pushWorkerUrl = workerUrl.trim();
    _pushSharedSecret = sharedSecret.trim();
    await _prefs?.setString('push_worker_url', _pushWorkerUrl);
    await _prefs?.setString('push_shared_secret', _pushSharedSecret);

    String? syncError;
    if (_firebaseReady) {
      try {
        await FirebaseFirestore.instance
            .collection('app_config')
            .doc('store')
            .set({
              'pushWorkerUrl': _pushWorkerUrl,
              'pushSharedSecret': _pushSharedSecret,
            }, SetOptions(merge: true))
            .timeout(const Duration(seconds: 6));
      } catch (e) {
        syncError = 'Saved locally on this device, but Firestore sync failed: $e';
      }
    }
    notifyListeners();
    return syncError;
  }

  Future<String?> sendTestPushNotification() async {
    final user = _currentUser;
    final topic = (user?.isAdmin == true)
        ? PushNotificationService.topicAdmin
        : (user != null
            ? PushNotificationService.userTopic(user.uid)
            : PushNotificationService.topicAll);
    return PushNotificationService.instance.sendViaWorker(
      workerUrl: _pushWorkerUrl,
      sharedSecret: _pushSharedSecret,
      topic: topic,
      title: 'SnapMart Test Notification',
      body: 'Real background push notifications are working on your device!',
      data: const {'type': 'test'},
    );
  }

  void _sendRemotePush({
    required String topic,
    required String title,
    required String body,
    Map<String, String>? data,
  }) {
    if (!_firebaseReady || _pushWorkerUrl.trim().isEmpty) return;
    unawaited(
      PushNotificationService.instance.sendViaWorker(
        workerUrl: _pushWorkerUrl,
        sharedSecret: _pushSharedSecret,
        topic: topic,
        title: title,
        body: body,
        data: data,
      ),
    );
  }

  Future<String?> migrateLegacyUsdToInr({double factor = 84.0}) async {
    if (_currentUser?.isAdmin != true) {
      return 'Only admins can run currency migration.';
    }
    if (_isNativeInrMigrated) {
      return 'Store is already migrated to native INR.';
    }
    double r(double v) => (v * factor).roundToDouble();

    // Update local products
    for (int i = 0; i < _products.length; i++) {
      final p = _products[i];
      final updated = p.copyWith(
        price: r(p.price),
        originalPrice: p.originalPrice != null ? r(p.originalPrice!) : null,
      );
      _products[i] = updated;
      _productsById[updated.id] = updated;
    }
    // Update local promos
    for (int i = 0; i < _promos.length; i++) {
      final promo = _promos[i];
      _promos[i] = promo.copyWith(
        value: promo.discountType == PromoDiscountType.fixed
            ? r(promo.value)
            : promo.value,
        minOrderAmount: r(promo.minOrderAmount),
      );
    }
    // Update store threshold
    _freeShippingThreshold = r(_freeShippingThreshold);
    _isNativeInrMigrated = true;

    if (_firebaseReady) {
      try {
        final db = FirebaseFirestore.instance;
        final batch = db.batch();
        for (final p in _products) {
          batch.set(db.collection('products').doc(p.id), {
            'price': p.price,
            if (p.originalPrice != null) 'originalPrice': p.originalPrice,
          }, SetOptions(merge: true));
        }
        for (final promo in _promos) {
          batch.set(db.collection('promos').doc(promo.id), {
            'value': promo.value,
            'minOrderAmount': promo.minOrderAmount,
          }, SetOptions(merge: true));
        }
        final ordersSnap = await db.collection('orders').get();
        for (final doc in ordersSnap.docs) {
          final o = OrderModel.fromMap({...doc.data(), 'id': doc.id});
          final newItems = o.items
              .map(
                (it) => CartItem(
                  product: it.product.copyWith(
                    price: r(it.product.price),
                    originalPrice: it.product.originalPrice != null
                        ? r(it.product.originalPrice!)
                        : null,
                  ),
                  quantity: it.quantity,
                  selectedVariant: it.selectedVariant,
                ),
              )
              .toList();
          batch.set(doc.reference, {
            'items': newItems.map((e) => e.toMap()).toList(),
            'subtotal': r(o.subtotal),
            'discount': r(o.discount),
            'shippingFee': r(o.shippingFee),
            'tax': r(o.tax),
            'total': r(o.total),
            'pointsDiscount': r(o.pointsDiscount),
            'walletUsed': r(o.walletUsed),
            if (o.returnRequest != null)
              'returnRequest': {
                ...o.returnRequest!.toMap(),
                'refundAmount': r(o.returnRequest!.refundAmount),
              },
          }, SetOptions(merge: true));
        }
        final usersSnap = await db.collection('users').get();
        for (final doc in usersSnap.docs) {
          final u = AppUser.fromMap({...doc.data(), 'uid': doc.id});
          if (u.walletBalance <= 0 && u.walletTransactions.isEmpty) continue;
          final migratedTx = u.walletTransactions
              .map(
                (t) => WalletTransaction(
                  id: t.id,
                  type: t.type,
                  amount: r(t.amount),
                  title: t.title,
                  createdAt: t.createdAt,
                  orderId: t.orderId,
                ).toMap(),
              )
              .toList();
          batch.set(doc.reference, {
            'walletBalance': r(u.walletBalance),
            'walletTransactions': migratedTx,
          }, SetOptions(merge: true));
        }
        batch.set(db.collection('app_config').doc('store'), {
          'freeShippingThreshold': _freeShippingThreshold,
          'currencyUnit': 'INR',
        }, SetOptions(merge: true));
        await batch.commit();
      } catch (e) {
        return 'Migration failed: $e';
      }
    }
    await _prefs?.setDouble('free_shipping', _freeShippingThreshold);
    notifyListeners();
    return null;
  }

  Future<void> updateAdminInviteCode(String newCode) async {
    final trimmed = newCode.trim();
    if (trimmed.length < 6) return;
    _adminInviteCode = trimmed;
    if (_firebaseReady) {
      await FirebaseFirestore.instance
          .collection('app_config')
          .doc('admin')
          .set({'inviteCode': trimmed}, SetOptions(merge: true));
    }
    notifyListeners();
  }

  // ==================== STRICT FIREBASE AUTHENTICATION ====================

  Future<String?> registerWithEmail({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    if (!_firebaseReady) {
      return 'Firebase is not initialized. Check your network and Firebase configuration.';
    }

    final normalizedEmail = email.trim().toLowerCase();

    try {
      final cred = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
            email: normalizedEmail,
            password: password,
          )
          .timeout(const Duration(seconds: 12));

      final fbUser = cred.user;
      if (fbUser == null) {
        return 'Registration failed. Please try again.';
      }

      try {
        await fbUser.updateDisplayName(name.trim());
      } catch (_) {}

      final newUser = AppUser(
        uid: fbUser.uid,
        name: name.trim(),
        email: normalizedEmail,
        phone: phone.trim(),
        role: AppRole.user,
        addresses: const [],
      );

      await FirebaseFirestore.instance
          .collection('users')
          .doc(fbUser.uid)
          .set({
            ...newUser.toMap(),
            'createdAt': FieldValue.serverTimestamp(),
          });

      _currentUser = newUser;
      _subscribeToFirestoreCollections();

      emitPushNotification(
        title: 'Welcome to $_storeName!',
        body: 'Account created! Start exploring products and fast delivery.',
      );
      notifyListeners();
      return null;
    } on FirebaseAuthException catch (e) {
      return _mapFirebaseAuthError(e);
    } on FirebaseException catch (e) {
      return e.message ?? 'Could not save user profile in Firestore.';
    } catch (e) {
      return 'Registration failed: $e';
    }
  }

  Future<String?> registerSellerWithEmail({
    required String name,
    required String shopName,
    required String email,
    required String phone,
    required String password,
    required String pickupAddress,
    required String upiOrBank,
    String gstNumber = '',
  }) async {
    if (!_firebaseReady) {
      return 'Firebase is not initialized. Check your network and Firebase configuration.';
    }

    final normalizedEmail = email.trim().toLowerCase();
    try {
      final cred = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
            email: normalizedEmail,
            password: password,
          )
          .timeout(const Duration(seconds: 12));

      final fbUser = cred.user;
      if (fbUser == null) {
        return 'Seller registration failed. Please try again.';
      }
      try {
        await fbUser.updateDisplayName(name.trim());
      } catch (_) {}

      final newSeller = AppUser(
        uid: fbUser.uid,
        name: name.trim(),
        email: normalizedEmail,
        phone: phone.trim(),
        role: AppRole.seller,
        shopName: shopName.trim(),
        sellerStatus: SellerApprovalStatus.pending,
        sellerPickupAddress: pickupAddress.trim(),
        sellerUpiOrBank: upiOrBank.trim(),
        sellerGst: gstNumber.trim().toUpperCase(),
      );

      await FirebaseFirestore.instance
          .collection('users')
          .doc(fbUser.uid)
          .set({
            ...newSeller.toMap(),
            'createdAt': FieldValue.serverTimestamp(),
          });

      _currentUser = newSeller;
      _loadUserLocalCollections(fbUser.uid);
      _subscribeToFirestoreCollections();
      _sendRemotePush(
        topic: PushNotificationService.topicAdmin,
        title: 'New Seller Application',
        body: '${newSeller.shopName} (${newSeller.name}) is awaiting review.',
        data: {'type': 'seller_application', 'sellerId': newSeller.uid},
      );
      notifyListeners();
      return null;
    } on FirebaseAuthException catch (e) {
      return _mapFirebaseAuthError(e);
    } on FirebaseException catch (e) {
      return e.message ?? 'Could not save seller profile in Firestore.';
    } catch (e) {
      return 'Seller registration failed: $e';
    }
  }

  Future<String?> signInWithEmail({
    required String email,
    required String password,
  }) async {
    if (!_firebaseReady) {
      return 'Firebase is not initialized. Check your network and Firebase configuration.';
    }

    final normalizedEmail = email.trim().toLowerCase();

    try {
      final cred = await FirebaseAuth.instance
          .signInWithEmailAndPassword(
            email: normalizedEmail,
            password: password,
          )
          .timeout(const Duration(seconds: 12));

      final fbUser = cred.user;
      if (fbUser == null) {
        return 'Sign-in failed. Please try again.';
      }

      await _loadOrCreateFirestoreProfile(fbUser);
      _subscribeToFirestoreCollections();
      notifyListeners();
      return null;
    } on FirebaseAuthException catch (e) {
      return _mapFirebaseAuthError(e);
    } on FirebaseException catch (e) {
      return e.message ?? 'Could not fetch account profile from Firestore.';
    } catch (e) {
      return 'Sign-in failed: $e';
    }
  }

  Future<String?> signInWithGoogle() async {
    if (!_firebaseReady) {
      return 'Firebase is not initialized. Check your network and Firebase configuration.';
    }

    try {
      UserCredential? cred;
      if (kIsWeb) {
        final provider = GoogleAuthProvider();
        provider.addScope('email');
        provider.addScope('profile');
        provider.setCustomParameters({'prompt': 'select_account'});
        try {
          cred = await FirebaseAuth.instance
              .signInWithPopup(provider)
              .timeout(const Duration(seconds: 30));
        } on FirebaseAuthException catch (e) {
          if (e.code == 'popup-blocked') {
            await FirebaseAuth.instance.signInWithRedirect(provider);
            return null;
          }
          rethrow;
        }
      } else {
        if (!_googleSignInInitialized) {
          await GoogleSignIn.instance.initialize();
          _googleSignInInitialized = true;
        }
        if (!GoogleSignIn.instance.supportsAuthenticate()) {
          return 'Google Sign-In is not supported on this desktop platform. Use Chrome Web, Android, or iOS.';
        }
        final account = await GoogleSignIn.instance.authenticate();
        final idToken = account.authentication.idToken;
        if (idToken == null || idToken.isEmpty) {
          return 'Google Sign-In did not return an ID token. Verify your Firebase Google OAuth configuration.';
        }
        final authz = await account.authorizationClient.authorizationForScopes(
          const ['email', 'profile'],
        );
        final credential = GoogleAuthProvider.credential(
          idToken: idToken,
          accessToken: authz?.accessToken,
        );
        cred = await FirebaseAuth.instance.signInWithCredential(credential);
      }

      final fbUser = cred.user;
      if (fbUser == null) {
        return 'Google authentication failed. Please try again.';
      }

      await _loadOrCreateFirestoreProfile(
        fbUser,
        requestedRoleForNewUser: AppRole.user,
        isGoogleAccount: true,
      );
      _subscribeToFirestoreCollections();
      notifyListeners();
      return null;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled ||
          e.code == GoogleSignInExceptionCode.interrupted) {
        return 'Google sign-in was cancelled.';
      }
      return 'Google Sign-In configuration error (${e.code.name}): ${e.description ?? 'Verify Google provider & OAuth client in Firebase Console.'}';
    } on FirebaseAuthException catch (e) {
      return _mapFirebaseAuthError(e);
    } on FirebaseException catch (e) {
      return e.message ?? 'Could not save Google profile in Firestore.';
    } catch (e) {
      return 'Google Sign-In failed: $e';
    }
  }

  Future<void> _loadOrCreateFirestoreProfile(
    User fbUser, {
    AppRole requestedRoleForNewUser = AppRole.user,
    bool isGoogleAccount = false,
  }) async {
    final docRef = FirebaseFirestore.instance.collection('users').doc(fbUser.uid);
    final doc = await docRef.get().timeout(const Duration(seconds: 6));

    if (doc.exists && doc.data() != null) {
      var existing = AppUser.fromMap({...doc.data()!, 'uid': fbUser.uid});
      if (existing.isDisabled) {
        await FirebaseAuth.instance.signOut();
        throw FirebaseAuthException(
          code: 'user-disabled',
          message: 'This account has been disabled by an administrator.',
        );
      }
      if (requestedRoleForNewUser == AppRole.admin && !existing.isAdmin) {
        existing = existing.copyWith(role: AppRole.admin);
        await docRef.set({'role': 'admin'}, SetOptions(merge: true));
      }
      _currentUser = existing;
      _loadUserLocalCollections(fbUser.uid);
      return;
    }

    final email = (fbUser.email ?? '').trim().toLowerCase();
    final created = AppUser(
      uid: fbUser.uid,
      name: (fbUser.displayName ?? '').trim().isNotEmpty
          ? fbUser.displayName!.trim()
          : email.split('@').first,
      email: email,
      role: requestedRoleForNewUser,
      photoUrl: fbUser.photoURL ?? '',
      isGoogleAccount: isGoogleAccount ||
          fbUser.providerData.any((p) => p.providerId == 'google.com'),
    );

    await docRef.set({
      ...created.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
    });
    _currentUser = created;
    _loadUserLocalCollections(fbUser.uid);
  }

  String _mapFirebaseAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'user-not-found':
        return 'No account found with this email. Please create an account first.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password.';
      case 'email-already-in-use':
        return 'An account already exists with this email address.';
      case 'weak-password':
        return 'Password is too weak. Please choose a stronger password.';
      case 'operation-not-allowed':
        return 'This sign-in method is not enabled in Firebase Authentication Console.';
      case 'popup-closed-by-user':
        return 'Google sign-in popup was closed before completing.';
      case 'popup-blocked':
        return 'Browser blocked the Google sign-in popup. Please allow popups and try again.';
      case 'unauthorized-domain':
        return 'This domain is not authorized for Google Sign-In. Add it in Firebase Console → Authentication → Settings → Authorized domains.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'network-request-failed':
        return 'Network error. Please check your internet connection.';
      default:
        return e.message ?? 'Authentication error (${e.code}).';
    }
  }

  Future<String?> sendPasswordReset(String email) async {
    if (!_firebaseReady) {
      return 'Firebase is not initialized.';
    }
    final normalized = email.trim().toLowerCase();
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: normalized);
      return null;
    } on FirebaseAuthException catch (e) {
      return _mapFirebaseAuthError(e);
    } catch (e) {
      return 'Could not send reset email: $e';
    }
  }

  Future<void> signOut() async {
    final signingOutUser = _currentUser;
    unawaited(
      PushNotificationService.instance.detachUser(
        signingOutUser,
        firebaseReady: _firebaseReady,
      ),
    );
    await _ordersSub?.cancel();
    await _ticketsSub?.cancel();
    await _chatsSub?.cancel();
    await _usersSub?.cancel();
    await _selfUserSub?.cancel();
    await _sellerOrdersSub?.cancel();
    await _payoutsSub?.cancel();
    _ordersSub = null;
    _ticketsSub = null;
    _chatsSub = null;
    _usersSub = null;
    _selfUserSub = null;
    _sellerOrdersSub = null;
    _payoutsSub = null;
    try {
      if (_firebaseReady) {
        await FirebaseAuth.instance.signOut();
      }
      if (!kIsWeb && _googleSignInInitialized) {
        await GoogleSignIn.instance.signOut();
      }
    } catch (_) {}
    for (final timer in _liveTrackingTimers.values) {
      timer.cancel();
    }
    _liveTrackingTimers.clear();
    _currentUser = null;
    _cart = [];
    _wishlistIds.clear();
    _compareIds.clear();
    _notifications.clear();
    _activePushBanner = null;
    _bannerTimer?.cancel();
    _activeCartPopup = null;
    _cartPopupTimer?.cancel();
    _orders = [];
    _sellerOrders = [];
    _payoutRequests = [];
    _allUsers = [];
    _remoteSupportChats = [];
    _supportTickets = [];
    notifyListeners();
  }

  // ==================== PROFILE & WORKING SETTINGS ====================

  Future<void> updateUserProfile(AppUser updated) async {
    final prevName = _currentUser?.name;
    final prevPromo = _currentUser?.promoAlerts;
    _currentUser = updated;
    notifyListeners();
    if (prevPromo != null && prevPromo != updated.promoAlerts) {
      unawaited(
        PushNotificationService.instance.syncUser(
          updated,
          firebaseReady: _firebaseReady,
        ),
      );
    }
    if (_firebaseReady) {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(updated.uid)
          .set(updated.toMap(), SetOptions(merge: true))
          .timeout(const Duration(seconds: 8));
      if (prevName != updated.name) {
        unawaited(
          FirebaseAuth.instance.currentUser
              ?.updateDisplayName(updated.name)
              .catchError((Object e) => _handleFirestoreError('display name', e)),
        );
      }
    }
  }

  Future<String?> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _currentUser;
    final fbUser = _firebaseReady ? FirebaseAuth.instance.currentUser : null;
    if (user == null || fbUser == null) return 'Not signed in.';

    try {
      if (!user.isGoogleAccount) {
        final cred = EmailAuthProvider.credential(
          email: user.email,
          password: currentPassword,
        );
        await fbUser.reauthenticateWithCredential(cred);
      }
      await fbUser.updatePassword(newPassword);
      return null;
    } on FirebaseAuthException catch (e) {
      return _mapFirebaseAuthError(e);
    } catch (e) {
      return 'Could not update password: $e';
    }
  }

  Future<void> addAddress(ShippingAddress address) async {
    if (_currentUser == null) return;
    var list = List<ShippingAddress>.from(_currentUser!.addresses);
    if (address.isDefault || list.isEmpty) {
      list = list.map((a) => a.copyWith(isDefault: false)).toList();
      list.add(address.copyWith(isDefault: true));
    } else {
      list.add(address);
    }
    await updateUserProfile(_currentUser!.copyWith(addresses: list));
  }

  Future<void> updateAddress(ShippingAddress updated) async {
    if (_currentUser == null) return;
    var list = _currentUser!.addresses.map((a) {
      if (a.id == updated.id) return updated;
      return updated.isDefault ? a.copyWith(isDefault: false) : a;
    }).toList();
    if (list.isNotEmpty && !list.any((a) => a.isDefault)) {
      list[0] = list[0].copyWith(isDefault: true);
    }
    await updateUserProfile(_currentUser!.copyWith(addresses: list));
  }

  Future<void> setDefaultAddress(String addressId) async {
    if (_currentUser == null) return;
    final list = _currentUser!.addresses
        .map((a) => a.copyWith(isDefault: a.id == addressId))
        .toList();
    await updateUserProfile(_currentUser!.copyWith(addresses: list));
  }

  Future<void> removeAddress(String addressId) async {
    if (_currentUser == null) return;
    var list = _currentUser!.addresses
        .where((a) => a.id != addressId)
        .toList();
    if (list.isNotEmpty && !list.any((a) => a.isDefault)) {
      list[0] = list[0].copyWith(isDefault: true);
    }
    await updateUserProfile(_currentUser!.copyWith(addresses: list));
  }

  // ==================== SEARCH, CART & WISHLIST ====================

  void addRecentSearch(String query) {
    final q = query.trim();
    if (q.isEmpty) return;
    _recentSearches.removeWhere((e) => e.toLowerCase() == q.toLowerCase());
    _recentSearches.insert(0, q);
    if (_recentSearches.length > 8) {
      _recentSearches = _recentSearches.sublist(0, 8);
    }
    _prefs?.setStringList('recent_searches', _recentSearches);
    notifyListeners();
  }

  void clearRecentSearches() {
    _recentSearches.clear();
    _prefs?.remove('recent_searches');
    notifyListeners();
  }

  List<String> autoSuggestions(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return _recentSearches;
    final suggestions = <String>{};
    for (final p in _products) {
      if (p.name.toLowerCase().contains(q)) suggestions.add(p.name);
      if (suggestions.length >= 6) break;
      if (p.brand.toLowerCase().contains(q)) suggestions.add(p.brand);
      if (suggestions.length >= 6) break;
      if (p.category.toLowerCase().contains(q)) suggestions.add(p.category);
      if (suggestions.length >= 6) break;
      for (final t in p.tags) {
        if (t.toLowerCase().contains(q)) {
          suggestions.add(t);
          if (suggestions.length >= 6) break;
        }
      }
      if (suggestions.length >= 6) break;
    }
    return suggestions.take(6).toList();
  }

  List<Product> visualImageSearchMatches(String hint) {
    final tokens = hint
        .toLowerCase()
        .split(RegExp(r'[\s,_\-\.]+'))
        .where((e) => e.length >= 2)
        .toList();
    if (tokens.isEmpty) return _products.take(4).toList();

    final scored = <MapEntry<Product, int>>[];
    for (final p in _products) {
      int score = 0;
      final haystack =
          '${p.name} ${p.brand} ${p.category} ${p.description} ${p.tags.join(' ')}'
              .toLowerCase();
      for (final tok in tokens) {
        if (haystack.contains(tok)) score += 3;
      }
      if (p.isFeatured) score += 1;
      if (score > 0) scored.add(MapEntry(p, score));
    }
    scored.sort((a, b) => b.value.compareTo(a.value));
    if (scored.isEmpty) return _products.take(4).toList();
    return scored.map((e) => e.key).toList();
  }

  void toggleWishlist(String productId) {
    if (_wishlistIds.contains(productId)) {
      _wishlistIds.remove(productId);
    } else {
      _wishlistIds.add(productId);
    }
    _persistWishlist();
    notifyListeners();
  }

  void _persistWishlist() {
    final uid = _currentUser?.uid;
    if (uid == null || uid.isEmpty) return;
    _prefs?.setStringList(_wishlistKeyFor(uid), _wishlistIds.toList());
  }

  bool isWishlisted(String productId) => _wishlistIds.contains(productId);

  void addToCart(
    Product product, {
    String? variant,
    int quantity = 1,
    bool showPopup = true,
  }) {
    final live = liveProductFor(product);
    if (live.stock <= 0) return;
    final chosenVariant = variant ??
        (live.variants.isNotEmpty ? live.variants.first : 'Standard');
    final idx = _cart.indexWhere(
      (c) => c.product.id == live.id && c.selectedVariant == chosenVariant,
    );
    if (idx >= 0) {
      final nextQty = (_cart[idx].quantity + quantity).clamp(1, live.stock);
      _cart[idx] = CartItem(
        product: live,
        quantity: nextQty,
        selectedVariant: chosenVariant,
      );
    } else {
      _cart.add(
        CartItem(
          product: live,
          quantity: quantity.clamp(1, live.stock),
          selectedVariant: chosenVariant,
        ),
      );
    }
    _persistCart();
    if (showPopup) {
      _cartPopupTimer?.cancel();
      _activeCartPopup = AddedToCartPopupData(
        id: _uuid.v4(),
        product: live,
        variant: chosenVariant,
        quantity: quantity.clamp(1, live.stock),
        totalCartCount: cartCount,
      );
      _cartPopupTimer = Timer(const Duration(milliseconds: 3200), () {
        _activeCartPopup = null;
        notifyListeners();
      });
    }
    notifyListeners();
  }

  void updateCartQuantity(CartItem item, int newQty) {
    final idx = _cart.indexWhere(
      (c) =>
          c.product.id == item.product.id &&
          c.selectedVariant == item.selectedVariant,
    );
    if (idx < 0) return;
    if (newQty <= 0) {
      _cart.removeAt(idx);
    } else {
      final live = liveProductFor(item.product);
      if (live.stock <= 0) {
        _cart.removeAt(idx);
      } else {
        _cart[idx] = CartItem(
          product: live,
          quantity: newQty.clamp(1, live.stock),
          selectedVariant: item.selectedVariant,
        );
      }
    }
    _persistCart();
    notifyListeners();
  }

  void removeFromCart(CartItem item) {
    _cart.removeWhere(
      (c) =>
          c.product.id == item.product.id &&
          c.selectedVariant == item.selectedVariant,
    );
    _persistCart();
    notifyListeners();
  }

  void clearCart() {
    _cart.clear();
    _persistCart();
    notifyListeners();
  }

  // ==================== CHECKOUT, LIVE TRACKING & RETURNS ====================

  ({PromoCodeModel? promo, double discount, String? error}) validatePromo(
    String rawCode,
    double subtotal,
  ) {
    final code = rawCode.trim().toUpperCase();
    if (code.isEmpty) {
      return (promo: null, discount: 0.0, error: 'Enter a promo code');
    }
    final match = _promos.where((p) => p.code.toUpperCase() == code).toList();
    if (match.isEmpty) {
      return (
        promo: null,
        discount: 0.0,
        error: 'Promo code "$code" not found or inactive.',
      );
    }
    final promo = match.first;
    if (!promo.isActive) {
      return (promo: null, discount: 0.0, error: 'Promo "$code" is paused.');
    }
    if (promo.isExpired) {
      return (promo: null, discount: 0.0, error: 'Promo "$code" has expired.');
    }
    if (subtotal < promo.minOrderAmount) {
      return (
        promo: null,
        discount: 0.0,
        error: 'Minimum order ${formatPrice(promo.minOrderAmount)} required.',
      );
    }
    return (promo: promo, discount: promo.computeDiscount(subtotal), error: null);
  }

  Future<({OrderModel? order, String? error})> placeOrder({
    required ShippingAddress address,
    required String paymentMethod,
    required bool expressDelivery,
    String? promoCode,
    bool redeemPoints = false,
    bool useWallet = false,
  }) async {
    if (_isPlacingOrder) {
      return (order: null, error: 'Order is already being placed. Please wait.');
    }
    _isPlacingOrder = true;
    try {
      final user = _currentUser;
      if (user == null) {
        return (order: null, error: 'Please sign in to place an order.');
      }
      if (_cart.isEmpty) {
        return (order: null, error: 'Your shopping bag is empty.');
      }

    // Validate live stock & refresh live product snapshots
    final items = <CartItem>[];
    for (final cartItem in _cart) {
      final live = liveProductFor(cartItem.product);
      if (live.stock < cartItem.quantity) {
        return (
          order: null,
          error: live.stock <= 0
              ? '${live.name} is now out of stock. Remove it from your bag to continue.'
              : 'Only ${live.stock} left for ${live.name}. Adjust quantity in your bag.',
        );
      }
      // Keep order doc lightweight for Firestore (<1MB) if a huge base64 image was uploaded
      final compactProd = (live.localImageBase64 != null &&
              live.localImageBase64!.length > 150000)
          ? live.copyWith(localImageBase64: null)
          : live;
      items.add(
        CartItem(
          product: compactProd,
          quantity: cartItem.quantity,
          selectedVariant: cartItem.selectedVariant,
        ),
      );
    }

    final subtotal = items.fold<double>(0, (acc, i) => acc + i.lineTotal);

    double discount = 0;
    String? appliedCode;
    if (promoCode != null && promoCode.trim().isNotEmpty) {
      final res = validatePromo(promoCode, subtotal);
      if (res.promo != null && res.discount > 0) {
        discount = res.discount;
        appliedCode = res.promo!.code;
        final updatedPromo = res.promo!.copyWith(
          usageCount: res.promo!.usageCount + 1,
        );
        final pIdx = _promos.indexWhere((p) => p.id == updatedPromo.id);
        if (pIdx >= 0) _promos[pIdx] = updatedPromo;
        if (_firebaseReady) {
          unawaited(
            FirebaseFirestore.instance
                .collection('promos')
                .doc(updatedPromo.id)
                .set({'usageCount': updatedPromo.usageCount}, SetOptions(merge: true))
                .catchError((Object e) => _handleFirestoreError('promo usage', e)),
          );
        }
      }
    }

    final baseShipping =
        subtotal >= _freeShippingThreshold ? 0.0 : standardShippingFee;
    final shipping = expressDelivery ? expressShippingFee : baseShipping;
    final afterPromo = (subtotal - discount).clamp(0.0, double.infinity);

    int pointsUsed = 0;
    double pointsDisc = 0.0;
    if (redeemPoints && user.rewardPoints > 0 && afterPromo > 0) {
      final preview = previewPointsRedemption(afterPromo);
      pointsUsed = preview.pointsToUse;
      pointsDisc = preview.discountUsd;
    }

    final taxable = (afterPromo - pointsDisc).clamp(0.0, double.infinity);
    const tax = 0.0;
    final total = taxable + shipping;
    final walletApplied = useWallet ? previewWalletUsage(total) : 0.0;
    final finalPayLabel = (total - walletApplied) <= 0.005
        ? 'SnapMart Wallet'
        : paymentMethod;

    final now = DateTime.now();
    final suffix = _uuid.v4().substring(0, 4).toUpperCase();
    final orderId = 'ORD-${1000 + (now.millisecondsSinceEpoch % 8999)}-$suffix';
    final order = OrderModel(
      id: orderId,
      userId: user.uid,
      userName: user.name,
      userEmail: user.email,
      items: items,
      subtotal: subtotal,
      discount: discount,
      shippingFee: shipping,
      tax: tax,
      total: total,
      promoCode: appliedCode,
      pointsRedeemed: pointsUsed,
      pointsDiscount: pointsDisc,
      walletUsed: walletApplied,
      shippingAddress: address,
      paymentMethod: finalPayLabel,
      status: OrderStatus.placed,
      trackingNumber: 'SNP-${now.millisecondsSinceEpoch.toString().substring(6)}',
      estimatedDelivery: expressDelivery
          ? 'Express • Arriving in 25 mins'
          : 'Standard • Arriving Tomorrow',
      createdAt: now,
      history: [
        OrderStatusEvent(
          status: OrderStatus.placed,
          timestamp: now,
          note: walletApplied > 0
              ? 'Order placed (${formatPrice(walletApplied)} paid via SnapMart Wallet, $finalPayLabel)'
              : 'Order placed & payment authorized ($finalPayLabel)',
        ),
      ],
    );

    if (_firebaseReady) {
      try {
        await FirebaseFirestore.instance
            .collection('orders')
            .doc(order.id)
            .set(order.toMap())
            .timeout(const Duration(seconds: 10));
      } catch (e) {
        return (
          order: null,
          error: 'Could not save order to Firestore: $e',
        );
      }
    }

    if (pointsUsed > 0) {
      final latestUser = _currentUser ?? user;
      final nextPoints = (latestUser.rewardPoints - pointsUsed).clamp(0, 999999);
      await updateUserProfile(latestUser.copyWith(rewardPoints: nextPoints));
    }

    if (walletApplied > 0) {
      await _adjustUserWallet(
        userId: user.uid,
        delta: -walletApplied,
        title: 'Paid for order ${order.id}',
        orderId: order.id,
      );
    }

    // Decrement product stock after order write succeeds
    for (final item in items) {
      final pIdx = _products.indexWhere((p) => p.id == item.product.id);
      if (pIdx >= 0) {
        final p = _products[pIdx];
        final updatedProd = p.copyWith(
          stock: (p.stock - item.quantity).clamp(0, 99999),
        );
        _products[pIdx] = updatedProd;
        _productsById[updatedProd.id] = updatedProd;
        if (_firebaseReady) {
          unawaited(
            FirebaseFirestore.instance
                .collection('products')
                .doc(updatedProd.id)
                .set({'stock': FieldValue.increment(-item.quantity)}, SetOptions(merge: true))
                .catchError((Object e) => _handleFirestoreError('product stock', e)),
          );
        }
      }
    }

    _orders.insert(0, order);

    // Split multi-seller cart into independent seller_orders sub-orders.
    // Platform absorbs promos, points & wallet — seller always receives
    // (item gross − category/default commission %).
    final bySeller = <String, List<CartItem>>{};
    for (final item in items) {
      final sid = item.product.sellerId.trim().isNotEmpty
          ? item.product.sellerId.trim()
          : 'snapmart-official';
      bySeller.putIfAbsent(sid, () => []).add(item);
    }
    var sellerSplitIndex = 0;
    final isCodOrder = finalPayLabel.toLowerCase().contains('cash on delivery') ||
        finalPayLabel.toLowerCase().contains('cod');
    for (final entry in bySeller.entries) {
      sellerSplitIndex += 1;
      final sellerItems = entry.value;
      // Whole-number paise math (no floating-point drift).
      final grossPaise = sellerItems.fold<int>(
        0,
        (s, i) => s + (i.lineTotal * 100).round(),
      );
      var commissionPaise = 0;
      for (final i in sellerItems) {
        commissionPaise +=
            (i.lineTotal * commissionRateForCategory(i.product.category) * 100)
                .round();
      }
      final rawShipPaise = (_sellerShippingCharge * 100).round();
      final maxShipPaise = (grossPaise - commissionPaise).clamp(0, grossPaise);
      final shipPaise = rawShipPaise.clamp(0, maxShipPaise);
      final netPaise = (grossPaise - commissionPaise - shipPaise)
          .clamp(0, grossPaise);

      final gross = grossPaise / 100.0;
      final commission = commissionPaise / 100.0;
      final shipCharge = shipPaise / 100.0;
      final net = netPaise / 100.0;
      final effectiveRate = grossPaise > 0
          ? double.parse((commissionPaise / grossPaise).toStringAsFixed(4))
          : _defaultCommissionRate;
      final sName = sellerItems.first.product.sellerName.trim().isNotEmpty
          ? sellerItems.first.product.sellerName.trim()
          : 'SnapMart Official';
      final cleanSeller = entry.key
          .replaceAll(RegExp(r'[^a-zA-Z0-9]+'), '')
          .toUpperCase();
      final sellerTag = cleanSeller.length > 8
          ? cleanSeller.substring(cleanSeller.length - 8)
          : cleanSeller;
      final soId =
          'SO-${order.id.replaceFirst('ORD-', '')}-$sellerSplitIndex-$sellerTag';
      final sellerOrder = SellerOrderModel(
        id: soId,
        parentOrderId: order.id,
        sellerId: entry.key,
        sellerName: sName,
        buyerId: user.uid,
        buyerName: user.name,
        buyerEmail: user.email,
        shippingAddress: address,
        items: sellerItems,
        grossAmount: gross,
        commissionRate: effectiveRate,
        commissionAmount: commission,
        shippingCharge: shipCharge,
        sellerNetAmount: net,
        grossPaise: grossPaise,
        commissionPaise: commissionPaise,
        shippingChargePaise: shipPaise,
        sellerNetPaise: netPaise,
        isCod: isCodOrder,
        codCashReceived: false,
        returnWindowDays: _returnWindowDays,
        status: OrderStatus.placed,
        trackingNumber: order.trackingNumber,
        estimatedDelivery: order.estimatedDelivery,
        history: [
          OrderStatusEvent(
            status: OrderStatus.placed,
            timestamp: now,
            note: 'New order received for $sName',
          ),
        ],
        payoutStatus: 'held',
        createdAt: now,
      );
      _sellerOrders.insert(0, sellerOrder);
      if (_firebaseReady) {
        unawaited(
          FirebaseFirestore.instance
              .collection('seller_orders')
              .doc(sellerOrder.id)
              .set(sellerOrder.toMap())
              .catchError((Object e) => _handleFirestoreError('seller order', e)),
        );
        unawaited(
          FirebaseFirestore.instance
              .collection('users')
              .doc(entry.key)
              .set({
                'sellerPendingBalance': FieldValue.increment(net),
              }, SetOptions(merge: true))
              .catchError((Object e) => _handleFirestoreError('seller pending balance', e)),
        );
      }
      final sIdx = _allUsers.indexWhere((u) => u.uid == entry.key);
      if (sIdx >= 0) {
        _allUsers[sIdx] = _allUsers[sIdx].copyWith(
          sellerPendingBalance: _allUsers[sIdx].sellerPendingBalance + net,
        );
      }
      if (entry.key != 'snapmart-official') {
        _sendRemotePush(
          topic: PushNotificationService.userTopic(entry.key),
          title: 'New Order • ${order.id}',
          body:
              '${sellerItems.length} item(s) from ${user.name} • Net payout ${formatPrice(net)}',
          data: {
            'type': 'seller_new_order',
            'orderId': order.id,
            'sellerOrderId': sellerOrder.id,
          },
        );
      }
    }

    clearCart();

    emitPushNotification(
      title: 'Order ${order.id} Confirmed!',
      body: 'We’ve received your order. Track updates from your Orders tab.',
      orderId: order.id,
    );
    _sendRemotePush(
      topic: PushNotificationService.userTopic(user.uid),
      title: 'Order ${order.id} Confirmed!',
      body: 'Total ${formatPrice(order.total)} • ETA ${order.estimatedDelivery}',
      data: {'type': 'order_placed', 'orderId': order.id},
    );

    notifyListeners();
    return (order: order, error: null);
    } finally {
      _isPlacingOrder = false;
    }
  }

  Future<void> advanceOrderStatus(
    String orderId, [
    OrderStatus? targetStatus,
  ]) async {
    // Only Admins may advance order fulfillment stages.
    if (_currentUser?.isAdmin != true) return;

    final idx = _orders.indexWhere((o) => o.id == orderId);
    if (idx < 0) return;
    final current = _orders[idx];

    final next = targetStatus ?? _nextStatus(current.status);
    if (next == null || next == current.status) return;

    final note = switch (next) {
      OrderStatus.placed => 'Order confirmed',
      OrderStatus.packed => 'Quality verified & packed at fulfillment center',
      OrderStatus.shipped => 'Handed off to courier (${current.trackingNumber})',
      OrderStatus.outForDelivery => 'Courier is 1.2 miles away with your package',
      OrderStatus.delivered => 'Delivered safely to ${current.shippingAddress.label}',
      OrderStatus.completed => 'Order completed • return window ended',
      OrderStatus.returnRequested => 'Return pickup scheduled',
      OrderStatus.returned => 'Item received & inspected at hub',
      OrderStatus.refunded => 'Refund credited to original payment method',
    };

    int earnedPoints = current.pointsEarned;
    if (next == OrderStatus.delivered && current.pointsEarned == 0) {
      earnedPoints = (current.total / 100).floor().clamp(0, 100000);
    }

    final updated = current.copyWith(
      status: next,
      pointsEarned: earnedPoints,
      estimatedDelivery: next == OrderStatus.delivered
          ? 'Delivered just now'
          : current.estimatedDelivery,
      history: [
        ...current.history,
        OrderStatusEvent(
          status: next,
          timestamp: DateTime.now(),
          note: note,
        ),
      ],
    );

    _orders[idx] = updated;

    if (_firebaseReady) {
      await FirebaseFirestore.instance
          .collection('orders')
          .doc(updated.id)
          .set(updated.toMap(), SetOptions(merge: true))
          .catchError((Object e) => _handleFirestoreError('order status', e));
    }

    // Credit Loyalty Points once when delivered
    if (next == OrderStatus.delivered &&
        current.pointsEarned == 0 &&
        earnedPoints > 0) {
      if (_currentUser?.uid == updated.userId) {
        await updateUserProfile(
          _currentUser!.copyWith(
            rewardPoints: _currentUser!.rewardPoints + earnedPoints,
          ),
        );
      } else if (_firebaseReady) {
        unawaited(
          FirebaseFirestore.instance
              .collection('users')
              .doc(updated.userId)
              .set({
                'rewardPoints': FieldValue.increment(earnedPoints),
              }, SetOptions(merge: true))
              .catchError((Object e) => _handleFirestoreError('reward points', e)),
        );
      }
    }

    await _syncSellerOrdersFromParent(
      updated,
      status: next,
      note: note,
    );

    emitPushNotification(
      title: '${updated.id}: ${next.label}',
      body: (next == OrderStatus.delivered &&
              current.pointsEarned == 0 &&
              earnedPoints > 0)
          ? '$note • +$earnedPoints SnapMart Reward Points earned!'
          : note,
      orderId: updated.id,
    );
    notifyListeners();
  }

  OrderStatus? _nextStatus(OrderStatus status) {
    switch (status) {
      case OrderStatus.placed:
        return OrderStatus.packed;
      case OrderStatus.packed:
        return OrderStatus.shipped;
      case OrderStatus.shipped:
        return OrderStatus.outForDelivery;
      case OrderStatus.outForDelivery:
        return OrderStatus.delivered;
      default:
        return null;
    }
  }

  Future<void> requestOrderReturn({
    required String orderId,
    required ReturnType type,
    required String reason,
    required String details,
    bool refundToWallet = true,
  }) async {
    final idx = _orders.indexWhere((o) => o.id == orderId);
    if (idx < 0) return;
    final order = _orders[idx];
    final req = ReturnRequest(
      id: 'RET-${100 + (DateTime.now().millisecondsSinceEpoch % 899)}',
      type: type,
      reason: reason,
      details: details,
      status: refundToWallet
          ? 'Pending Wallet Refund'
          : (type == ReturnType.refund
              ? 'Refund Requested'
              : 'Pickup Scheduled'),
      refundAmount: order.total,
      createdAt: DateTime.now(),
      refundToWallet: refundToWallet,
    );

    final updated = order.copyWith(
      status: OrderStatus.returnRequested,
      returnRequest: req,
      history: [
        ...order.history,
        OrderStatusEvent(
          status: OrderStatus.returnRequested,
          timestamp: DateTime.now(),
          note:
              '${type.label}: $reason (${refundToWallet ? 'Refund to SnapMart Wallet' : 'Original payment method'})',
        ),
      ],
    );
    _orders[idx] = updated;

    if (_firebaseReady) {
      await FirebaseFirestore.instance
          .collection('orders')
          .doc(updated.id)
          .set(updated.toMap(), SetOptions(merge: true))
          .catchError((Object e) => _handleFirestoreError('return request', e));
    }

    emitPushNotification(
      title: '${req.id} • ${type.label}',
      body: refundToWallet
          ? '${formatPrice(order.total)} will be added to your SnapMart Wallet once approved.'
          : '${formatPrice(order.total)} will be refunded to ${order.paymentMethod} once approved.',
      orderId: order.id,
    );
    _sendRemotePush(
      topic: PushNotificationService.topicAdmin,
      title: 'Return Request • ${order.id}',
      body: '${type.label}: $reason (${formatPrice(order.total)})',
      data: {'type': 'return_requested', 'orderId': order.id},
    );
    final notifiedSellers = <String>{};
    for (final item in order.items) {
      final sid = item.product.sellerId;
      if (sid.isNotEmpty && sid != 'snapmart-official' && notifiedSellers.add(sid)) {
        _sendRemotePush(
          topic: PushNotificationService.userTopic(sid),
          title: 'Return Requested • ${order.id}',
          body: '${type.label}: $reason',
          data: {'type': 'seller_return', 'orderId': order.id},
        );
      }
    }
    notifyListeners();
  }

  Future<void> approveAndRefundReturn(String orderId) async {
    final idx = _orders.indexWhere((o) => o.id == orderId);
    if (idx < 0) return;
    final order = _orders[idx];
    // Prevent double-refunding the same order
    if (order.status == OrderStatus.refunded) return;

    final toWallet = order.returnRequest?.refundToWallet ?? true;
    final updatedReturn = order.returnRequest?.copyWith(
      status: toWallet ? 'Credited to SnapMart Wallet' : 'Refunded',
    );
    final refundNote = toWallet
        ? 'Admin approved & credited ${formatPrice(order.total)} to SnapMart Wallet'
        : (order.walletUsed > 0
            ? 'Admin approved refund: ${formatPrice(order.walletUsed)} to SnapMart Wallet, ${formatPrice(order.amountDue)} to ${order.paymentMethod}'
            : 'Admin approved & issued full refund (${formatPrice(order.total)})');

    final updated = order.copyWith(
      status: OrderStatus.refunded,
      returnRequest: updatedReturn,
      history: [
        ...order.history,
        OrderStatusEvent(
          status: OrderStatus.refunded,
          timestamp: DateTime.now(),
          note: refundNote,
        ),
      ],
    );
    _orders[idx] = updated;

    if (_firebaseReady) {
      await FirebaseFirestore.instance
          .collection('orders')
          .doc(updated.id)
          .set(updated.toMap(), SetOptions(merge: true))
          .catchError((Object e) => _handleFirestoreError('return refund', e));
    }

    // Credit wallet: full order total if wallet chosen, or return any wallet amount spent
    final walletCredit = toWallet ? order.total : order.walletUsed;
    if (walletCredit > 0) {
      await _adjustUserWallet(
        userId: order.userId,
        delta: walletCredit,
        title: toWallet
            ? 'Return refund • ${order.id}'
            : 'Wallet portion refunded • ${order.id}',
        orderId: order.id,
      );
    }

    // Reverse or add negative adjustment to matching seller orders
    await _reverseSellerOrdersForParent(order.id);

    emitPushNotification(
      title: toWallet
          ? 'Wallet Credited • ${order.id}'
          : 'Refund Issued • ${order.id}',
      body: toWallet
          ? '${formatPrice(order.total)} added to your SnapMart Wallet.'
          : '${formatPrice(order.total)} refund processed (${order.walletUsed > 0 ? '${formatPrice(order.walletUsed)} to Wallet' : order.paymentMethod}).',
      orderId: order.id,
    );
    _sendRemotePush(
      topic: PushNotificationService.userTopic(order.userId),
      title: toWallet
          ? 'Wallet Credited • ${order.id}'
          : 'Refund Issued • ${order.id}',
      body: toWallet
          ? '${formatPrice(order.total)} added to your SnapMart Wallet.'
          : '${formatPrice(order.total)} refund has been processed.',
      data: {'type': 'order_refunded', 'orderId': order.id},
    );
    notifyListeners();
  }

  Future<void> cancelOrder(
    String orderId, {
    bool refundToWallet = true,
  }) async {
    final user = _currentUser;
    final idx = _orders.indexWhere((o) => o.id == orderId);
    if (idx < 0) return;
    final order = _orders[idx];
    if (user == null || (!user.isAdmin && user.uid != order.userId)) {
      return;
    }
    if (order.status != OrderStatus.placed &&
        order.status != OrderStatus.packed) {
      return;
    }

    _liveTrackingTimers[orderId]?.cancel();
    _liveTrackingTimers.remove(orderId);

    // Restore stock for cancelled order items
    for (final item in order.items) {
      final pIdx = _products.indexWhere((p) => p.id == item.product.id);
      if (pIdx >= 0) {
        final p = _products[pIdx];
        final restored = p.copyWith(stock: p.stock + item.quantity);
        _products[pIdx] = restored;
        _productsById[restored.id] = restored;
        if (_firebaseReady) {
          unawaited(
            FirebaseFirestore.instance
                .collection('products')
                .doc(restored.id)
                .set({'stock': FieldValue.increment(item.quantity)}, SetOptions(merge: true))
                .catchError((Object e) => _handleFirestoreError('restored stock', e)),
          );
        }
      }
    }

    final cancelNote = refundToWallet
        ? 'Cancelled before shipment — ${formatPrice(order.total)} credited to SnapMart Wallet'
        : 'Cancelled before shipment — full refund initiated';

    final updated = order.copyWith(
      status: OrderStatus.refunded,
      estimatedDelivery: 'Cancelled & Refunded',
      history: [
        ...order.history,
        OrderStatusEvent(
          status: OrderStatus.refunded,
          timestamp: DateTime.now(),
          note: cancelNote,
        ),
      ],
    );
    _orders[idx] = updated;

    if (_firebaseReady) {
      await FirebaseFirestore.instance
          .collection('orders')
          .doc(updated.id)
          .set(updated.toMap(), SetOptions(merge: true))
          .catchError((Object e) => _handleFirestoreError('order cancellation', e));
    }

    // Refund any redeemed loyalty points when order is cancelled before shipment
    if (order.pointsRedeemed > 0) {
      if (_currentUser?.uid == order.userId) {
        await updateUserProfile(
          _currentUser!.copyWith(
            rewardPoints: _currentUser!.rewardPoints + order.pointsRedeemed,
          ),
        );
      } else {
        final uIdx = _allUsers.indexWhere((u) => u.uid == order.userId);
        if (uIdx >= 0) {
          _allUsers[uIdx] = _allUsers[uIdx].copyWith(
            rewardPoints: _allUsers[uIdx].rewardPoints + order.pointsRedeemed,
          );
        }
        if (_firebaseReady) {
          unawaited(
            FirebaseFirestore.instance
                .collection('users')
                .doc(order.userId)
                .set({
                  'rewardPoints': FieldValue.increment(order.pointsRedeemed),
                }, SetOptions(merge: true))
                .catchError((Object e) => _handleFirestoreError('refunded reward points', e)),
          );
        }
      }
    }

    final walletCredit = refundToWallet ? order.total : order.walletUsed;
    if (walletCredit > 0) {
      await _adjustUserWallet(
        userId: order.userId,
        delta: walletCredit,
        title: refundToWallet
            ? 'Cancelled order refund • ${order.id}'
            : 'Wallet portion refunded • ${order.id}',
        orderId: order.id,
      );
    }
    await _reverseSellerOrdersForParent(order.id);

    emitPushNotification(
      title: 'Order ${order.id} Cancelled',
      body: refundToWallet
          ? '${formatPrice(order.total)} added instantly to your SnapMart Wallet.'
          : '${formatPrice(order.total)} will be refunded to ${order.paymentMethod}.',
      orderId: order.id,
    );
    final cancelSellers = <String>{};
    for (final item in order.items) {
      final sid = item.product.sellerId;
      if (sid.isNotEmpty && sid != 'snapmart-official' && cancelSellers.add(sid)) {
        _sendRemotePush(
          topic: PushNotificationService.userTopic(sid),
          title: 'Order Cancelled • ${order.id}',
          body: 'Buyer cancelled before shipment. Stock has been restored.',
          data: {'type': 'seller_order_cancelled', 'orderId': order.id},
        );
      }
    }
    notifyListeners();
  }

  int reorderItems(OrderModel order) {
    int added = 0;
    for (final item in order.items) {
      final live = liveProductFor(item.product);
      if (live.stock > 0) {
        addToCart(
          live,
          variant: item.selectedVariant,
          quantity: item.quantity.clamp(1, live.stock),
          showPopup: false,
        );
        added++;
      }
    }
    return added;
  }

  // ==================== REVIEWS ====================

  List<ProductReview> reviewsForProduct(String productId) => _reviews
      .where((r) => r.productId == productId)
      .toList()
    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  Future<void> addProductReview({
    required String productId,
    required int rating,
    required String comment,
    String? photoBase64,
    List<String> photosBase64 = const [],
  }) async {
    final user = _currentUser;
    if (user == null) return;
    final merged = <String>{
      ...photosBase64.where((e) => e.trim().isNotEmpty),
      if (photoBase64 != null && photoBase64.trim().isNotEmpty)
        photoBase64.trim(),
    }.toList();
    final review = ProductReview(
      id: 'rev-${_uuid.v4().substring(0, 8)}',
      productId: productId,
      userId: user.uid,
      userName: user.name,
      rating: rating,
      comment: comment.trim(),
      createdAt: DateTime.now(),
      photoBase64: merged.isNotEmpty ? merged.first : null,
      photosBase64: merged,
    );
    _reviews.insert(0, review);
    if (_firebaseReady) {
      unawaited(
        FirebaseFirestore.instance
            .collection('reviews')
            .doc(review.id)
            .set(review.toMap())
            .catchError((Object e) => _handleFirestoreError('review', e)),
      );
    }

    _recomputeProductRating(productId, countDelta: 1);
    notifyListeners();
  }

  bool canModifyReview(ProductReview review) {
    final user = _currentUser;
    if (user == null) return false;
    return review.userId == user.uid && review.isWithinEditWindow;
  }

  Future<String?> updateProductReview({
    required String reviewId,
    required int rating,
    required String comment,
    required List<String> photosBase64,
  }) async {
    final user = _currentUser;
    if (user == null) return 'Please sign in to edit your review.';
    final idx = _reviews.indexWhere((r) => r.id == reviewId);
    if (idx < 0) return 'Review not found.';
    final existing = _reviews[idx];
    if (existing.userId != user.uid) {
      return 'You can only edit your own review.';
    }
    if (!existing.isWithinEditWindow) {
      return 'Reviews can only be edited within 24 hours of posting.';
    }

    final cleanedPhotos = photosBase64
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toSet()
        .toList();

    final updated = ProductReview(
      id: existing.id,
      productId: existing.productId,
      userId: existing.userId,
      userName: existing.userName,
      rating: rating,
      comment: comment.trim(),
      createdAt: existing.createdAt,
      updatedAt: DateTime.now(),
      verifiedPurchase: existing.verifiedPurchase,
      helpfulCount: existing.helpfulCount,
      photoBase64: cleanedPhotos.isNotEmpty ? cleanedPhotos.first : null,
      photosBase64: cleanedPhotos,
    );
    _reviews[idx] = updated;

    if (_firebaseReady) {
      await FirebaseFirestore.instance
          .collection('reviews')
          .doc(updated.id)
          .set(updated.toMap())
          .catchError((Object e) => _handleFirestoreError('review update', e));
    }
    _recomputeProductRating(updated.productId, countDelta: 0);
    notifyListeners();
    return null;
  }

  Future<String?> deleteProductReview(String reviewId) async {
    final user = _currentUser;
    if (user == null) return 'Please sign in to delete your review.';
    final idx = _reviews.indexWhere((r) => r.id == reviewId);
    if (idx < 0) return 'Review not found.';
    final existing = _reviews[idx];
    if (existing.userId != user.uid) {
      return 'You can only delete your own review.';
    }
    if (!existing.isWithinEditWindow) {
      return 'Reviews can only be deleted within 24 hours of posting.';
    }

    _reviews.removeAt(idx);
    if (_firebaseReady) {
      await FirebaseFirestore.instance
          .collection('reviews')
          .doc(existing.id)
          .delete()
          .catchError((Object e) => _handleFirestoreError('review deletion', e));
    }
    _recomputeProductRating(existing.productId, countDelta: -1);
    notifyListeners();
    return null;
  }

  void _recomputeProductRating(String productId, {required int countDelta}) {
    final pIdx = _products.indexWhere((p) => p.id == productId);
    if (pIdx < 0) return;
    final p = _products[pIdx];
    final prodReviews = reviewsForProduct(productId);
    final avg = prodReviews.isEmpty
        ? (countDelta < 0 ? 0.0 : p.rating)
        : prodReviews.map((r) => r.rating).reduce((a, b) => a + b) /
            prodReviews.length;
    final nextRating = double.parse(avg.toStringAsFixed(1));
    final nextCount = (p.reviewCount + countDelta).clamp(0, 999999);
    final updatedProd = p.copyWith(
      rating: nextRating,
      reviewCount: nextCount,
    );
    _products[pIdx] = updatedProd;
    _productsById[updatedProd.id] = updatedProd;
    if (_firebaseReady) {
      unawaited(
        FirebaseFirestore.instance
            .collection('products')
            .doc(updatedProd.id)
            .set({
              'rating': nextRating,
              'reviewCount': nextCount,
            }, SetOptions(merge: true))
            .catchError((Object e) => _handleFirestoreError('product rating', e)),
      );
    }
  }

  void incrementHelpfulReview(String reviewId) {
    final idx = _reviews.indexWhere((r) => r.id == reviewId);
    if (idx < 0) return;
    final nextCount = _reviews[idx].helpfulCount + 1;
    _reviews[idx] = _reviews[idx].copyWith(helpfulCount: nextCount);
    if (_firebaseReady) {
      unawaited(
        FirebaseFirestore.instance
            .collection('reviews')
            .doc(reviewId)
            .set({'helpfulCount': nextCount}, SetOptions(merge: true))
            .catchError((Object e) => _handleFirestoreError('review helpful count', e)),
      );
    }
    notifyListeners();
  }

  // ==================== ADMIN PRODUCT CRUD ====================

  Future<void> _notifyRestockIfNeeded(int previousStock, Product product) async {
    if (previousStock > 0 || product.stock <= 0) return;
    final user = _currentUser;
    if (user != null && user.restockAlertIds.contains(product.id)) {
      final updatedAlerts =
          user.restockAlertIds.where((id) => id != product.id).toList();
      await updateUserProfile(user.copyWith(restockAlertIds: updatedAlerts));
      emitPushNotification(
        title: 'Back in Stock: ${product.name}',
        body: '${product.stock} units just arrived — grab yours now!',
      );
      _sendRemotePush(
        topic: PushNotificationService.userTopic(user.uid),
        title: 'Back in Stock: ${product.name}',
        body: '${product.stock} units just arrived — grab yours now!',
        data: {'type': 'restock', 'productId': product.id},
      );
    }
  }

  Future<void> upsertProduct(Product product) async {
    final idx = _products.indexWhere((p) => p.id == product.id);
    final prevStock = idx >= 0 ? _products[idx].stock : 0;
    if (idx >= 0) {
      _products[idx] = product;
    } else {
      _products.insert(0, product);
    }
    _productsById[product.id] = product;

    if (_firebaseReady) {
      await FirebaseFirestore.instance
          .collection('products')
          .doc(product.id)
          .set(product.toMap())
          .catchError((Object e) => _handleFirestoreError('product', e));
    }
    await _notifyRestockIfNeeded(prevStock, product);
    notifyListeners();
  }

  Future<void> importCatalog50() async {
    final batchItems = Catalog50.buildAll();
    if (_firebaseReady) {
      final batch = FirebaseFirestore.instance.batch();
      final col = FirebaseFirestore.instance.collection('products');
      for (final p in batchItems) {
        batch.set(col.doc(p.id), p.toMap());
      }
      await batch.commit();
    }
    _products = List<Product>.from(batchItems);
    _rebuildProductIndex();
    notifyListeners();
  }

  Future<void> clearAllProducts() async {
    if (_firebaseReady) {
      final col = FirebaseFirestore.instance.collection('products');
      final snap = await col.get();
      if (snap.docs.isNotEmpty) {
        final batch = FirebaseFirestore.instance.batch();
        for (final doc in snap.docs) {
          batch.delete(doc.reference);
        }
        await batch.commit();
      }
    }
    _products = [];
    _productsById.clear();
    _cart.clear();
    _wishlistIds.clear();
    _persistCart();
    _persistWishlist();
    notifyListeners();
  }

  Future<void> deleteProduct(String productId) async {
    final user = _currentUser;
    final targetIdx = _products.indexWhere((p) => p.id == productId);
    if (targetIdx >= 0 &&
        user != null &&
        user.isSeller &&
        !user.isAdmin &&
        _products[targetIdx].sellerId != user.uid) {
      return;
    }
    _products.removeWhere((p) => p.id == productId);
    _productsById.remove(productId);
    _cart.removeWhere((c) => c.product.id == productId);
    _wishlistIds.remove(productId);
    _persistCart();
    _persistWishlist();

    if (_firebaseReady) {
      await FirebaseFirestore.instance
          .collection('products')
          .doc(productId)
          .delete()
          .catchError((Object e) => _handleFirestoreError('product deletion', e));
    }
    notifyListeners();
  }

  Future<void> quickAdjustStock(String productId, int delta) async {
    final idx = _products.indexWhere((p) => p.id == productId);
    if (idx < 0) return;
    final p = _products[idx];
    final user = _currentUser;
    // Only the owning seller may restock or adjust item quantities (not admin).
    if (user != null &&
        (user.isAdmin || (user.isSeller && p.sellerId != user.uid))) {
      return;
    }
    final prevStock = p.stock;
    final nextStock = (p.stock + delta).clamp(0, 99999);
    final updated = p.copyWith(stock: nextStock);
    _products[idx] = updated;
    _productsById[updated.id] = updated;
    if (_firebaseReady) {
      await FirebaseFirestore.instance
          .collection('products')
          .doc(updated.id)
          .set({'stock': nextStock}, SetOptions(merge: true))
          .catchError((Object e) => _handleFirestoreError('stock adjustment', e));
    }
    await _notifyRestockIfNeeded(prevStock, updated);
    notifyListeners();
  }

  Future<int> applyCategoryDiscount({
    required String category,
    required double discountPercent,
  }) async {
    final pct = discountPercent.clamp(1.0, 80.0);
    int count = 0;
    final batch = _firebaseReady ? FirebaseFirestore.instance.batch() : null;
    final col = _firebaseReady
        ? FirebaseFirestore.instance.collection('products')
        : null;

    for (int i = 0; i < _products.length; i++) {
      final p = _products[i];
      if (category != 'All' && p.category != category) continue;
      final base = p.originalPrice ?? p.price;
      final discounted = double.parse((base * (1 - pct / 100)).toStringAsFixed(2));
      final updated = p.copyWith(originalPrice: base, price: discounted);
      _products[i] = updated;
      _productsById[updated.id] = updated;
      batch?.set(col!.doc(updated.id), updated.toMap());
      count++;
    }
    if (count > 0 && batch != null) {
      await batch.commit().catchError((Object e) => _handleFirestoreError('product batch update', e));
    }
    notifyListeners();
    return count;
  }

  Future<int> clearCategoryDiscount(String category) async {
    int count = 0;
    final batch = _firebaseReady ? FirebaseFirestore.instance.batch() : null;
    final col = _firebaseReady
        ? FirebaseFirestore.instance.collection('products')
        : null;

    for (int i = 0; i < _products.length; i++) {
      final p = _products[i];
      if (category != 'All' && p.category != category) continue;
      if (p.originalPrice != null && p.originalPrice! > p.price) {
        final restored = Product(
          id: p.id,
          name: p.name,
          brand: p.brand,
          category: p.category,
          description: p.description,
          price: p.originalPrice!,
          originalPrice: null,
          imageUrl: p.imageUrl,
          localImageBase64: p.localImageBase64,
          variants: p.variants,
          stock: p.stock,
          rating: p.rating,
          reviewCount: p.reviewCount,
          deliveryTag: p.deliveryTag,
          tags: p.tags,
          isFeatured: p.isFeatured,
          createdAt: p.createdAt,
        );
        _products[i] = restored;
        _productsById[restored.id] = restored;
        batch?.set(col!.doc(restored.id), restored.toMap());
        count++;
      }
    }
    if (count > 0 && batch != null) {
      await batch.commit().catchError((Object e) => _handleFirestoreError('product batch update', e));
    }
    notifyListeners();
    return count;
  }

  // ==================== ADMIN PROMOS, BANNERS, USERS & FULFILLMENT ====================

  Future<void> upsertPromo(PromoCodeModel promo) async {
    final normalized = promo.discountType == PromoDiscountType.percent
        ? promo.copyWith(value: promo.value.clamp(0.0, 100.0))
        : promo;
    final idx = _promos.indexWhere((p) => p.id == normalized.id);
    if (idx >= 0) {
      _promos[idx] = normalized;
    } else {
      _promos.insert(0, normalized);
    }
    if (_firebaseReady) {
      await FirebaseFirestore.instance
          .collection('promos')
          .doc(normalized.id)
          .set(normalized.toMap())
          .catchError((Object e) => _handleFirestoreError('promo code', e));
    }
    if (normalized.isActive && normalized.isFlashBanner) {
      final offer = normalized.discountType == PromoDiscountType.percent
          ? '${normalized.value.toStringAsFixed(0)}% OFF'
          : '${formatPrice(normalized.value)} OFF';
      _sendRemotePush(
        topic: PushNotificationService.topicPromos,
        title: '${normalized.title} • $offer',
        body: 'Use code ${normalized.code} at checkout before it ends!',
        data: {'type': 'promo', 'code': normalized.code},
      );
    }
    notifyListeners();
  }

  Future<void> togglePromoActive(String promoId, bool active) async {
    final idx = _promos.indexWhere((p) => p.id == promoId);
    if (idx < 0) return;
    _promos[idx] = _promos[idx].copyWith(isActive: active);
    if (_firebaseReady) {
      await FirebaseFirestore.instance
          .collection('promos')
          .doc(promoId)
          .set({'isActive': active}, SetOptions(merge: true))
          .catchError((Object e) => _handleFirestoreError('promo status', e));
    }
    notifyListeners();
  }

  Future<void> deletePromo(String promoId) async {
    _promos.removeWhere((p) => p.id == promoId);
    if (_firebaseReady) {
      await FirebaseFirestore.instance
          .collection('promos')
          .doc(promoId)
          .delete()
          .catchError((Object e) => _handleFirestoreError('promo deletion', e));
    }
    notifyListeners();
  }

  Future<void> upsertBanner(HeroBannerModel banner) async {
    final idx = _banners.indexWhere((b) => b.id == banner.id);
    if (idx >= 0) {
      _banners[idx] = banner;
    } else {
      _banners.add(banner);
    }
    _banners.sort((a, b) => a.orderIndex.compareTo(b.orderIndex));
    if (_firebaseReady) {
      await FirebaseFirestore.instance
          .collection('banners')
          .doc(banner.id)
          .set(banner.toMap())
          .catchError((Object e) => _handleFirestoreError('banner', e));
    }
    notifyListeners();
  }

  Future<void> deleteBanner(String bannerId) async {
    _banners.removeWhere((b) => b.id == bannerId);
    if (_firebaseReady) {
      await FirebaseFirestore.instance
          .collection('banners')
          .doc(bannerId)
          .delete()
          .catchError((Object e) => _handleFirestoreError('banner deletion', e));
    }
    notifyListeners();
  }

  Future<void> moveBannerOrder(String bannerId, int delta) async {
    _banners.sort((a, b) => a.orderIndex.compareTo(b.orderIndex));
    final idx = _banners.indexWhere((b) => b.id == bannerId);
    if (idx < 0) return;
    final target = (idx + delta).clamp(0, _banners.length - 1);
    if (target == idx) return;
    final moved = _banners.removeAt(idx);
    _banners.insert(target, moved);

    final batch = _firebaseReady ? FirebaseFirestore.instance.batch() : null;
    final col = _firebaseReady
        ? FirebaseFirestore.instance.collection('banners')
        : null;
    for (int i = 0; i < _banners.length; i++) {
      _banners[i] = _banners[i].copyWith(orderIndex: i);
      batch?.set(col!.doc(_banners[i].id), {'orderIndex': i}, SetOptions(merge: true));
    }
    await batch?.commit().catchError((Object e) => _handleFirestoreError('banner order', e));
    notifyListeners();
  }

  Future<void> updateOrderAdmin(
    String orderId, {
    required OrderStatus status,
    String? trackingNumber,
    String? estimatedDelivery,
    String? customNote,
  }) async {
    if (_currentUser?.isAdmin != true) return;

    final idx = _orders.indexWhere((o) => o.id == orderId);
    if (idx < 0) return;
    final current = _orders[idx];
    final note = (customNote != null && customNote.trim().isNotEmpty)
        ? customNote.trim()
        : 'Updated by Admin to ${status.label}';

    final updatedReturn = switch (status) {
      OrderStatus.returned =>
        current.returnRequest?.copyWith(status: 'Item Received'),
      OrderStatus.refunded =>
        current.returnRequest?.copyWith(status: 'Refunded'),
      OrderStatus.returnRequested =>
        current.returnRequest?.copyWith(status: 'Approved'),
      _ => current.returnRequest,
    };

    int earnedPoints = current.pointsEarned;
    if (status == OrderStatus.delivered && current.pointsEarned == 0) {
      earnedPoints = (current.total / 100).floor().clamp(0, 100000);
    }

    final updated = current.copyWith(
      status: status,
      pointsEarned: earnedPoints,
      returnRequest: updatedReturn,
      trackingNumber: (trackingNumber != null && trackingNumber.trim().isNotEmpty)
          ? trackingNumber.trim()
          : current.trackingNumber,
      estimatedDelivery:
          (estimatedDelivery != null && estimatedDelivery.trim().isNotEmpty)
              ? estimatedDelivery.trim()
              : (status == OrderStatus.delivered
                  ? 'Delivered'
                  : current.estimatedDelivery),
      history: [
        ...current.history,
        OrderStatusEvent(
          status: status,
          timestamp: DateTime.now(),
          note: note,
        ),
      ],
    );
    _orders[idx] = updated;
    if (_firebaseReady) {
      await FirebaseFirestore.instance
          .collection('orders')
          .doc(updated.id)
          .set(updated.toMap(), SetOptions(merge: true))
          .catchError((Object e) => _handleFirestoreError('order update', e));
    }
    if (status == OrderStatus.delivered &&
        current.pointsEarned == 0 &&
        earnedPoints > 0) {
      if (_currentUser?.uid == updated.userId) {
        await updateUserProfile(
          _currentUser!.copyWith(
            rewardPoints: _currentUser!.rewardPoints + earnedPoints,
          ),
        );
      } else if (_firebaseReady) {
        unawaited(
          FirebaseFirestore.instance
              .collection('users')
              .doc(updated.userId)
              .set({
                'rewardPoints': FieldValue.increment(earnedPoints),
              }, SetOptions(merge: true))
              .catchError((Object e) => _handleFirestoreError('reward points', e)),
        );
      }
    }
    await _syncSellerOrdersFromParent(
      updated,
      status: status,
      trackingNumber: trackingNumber,
      estimatedDelivery: estimatedDelivery,
      note: note,
    );
    emitPushNotification(
      title: '${updated.id}: ${status.label}',
      body: note,
      orderId: updated.id,
    );
    _sendRemotePush(
      topic: PushNotificationService.userTopic(updated.userId),
      title: '${updated.id}: ${status.label}',
      body: note,
      data: {'type': 'order_status', 'orderId': updated.id},
    );
    notifyListeners();
  }

  Future<void> setUserDisabled(String uid, bool disabled) async {
    final idx = _allUsers.indexWhere((u) => u.uid == uid);
    if (idx >= 0) {
      _allUsers[idx] = _allUsers[idx].copyWith(isDisabled: disabled);
    }
    if (_firebaseReady) {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .set({'isDisabled': disabled}, SetOptions(merge: true))
          .catchError((Object e) => _handleFirestoreError('user status', e));
    }
    notifyListeners();
  }

  Future<void> setUserRole(String uid, AppRole role) async {
    final idx = _allUsers.indexWhere((u) => u.uid == uid);
    final promotingToSeller = role == AppRole.seller;
    final updates = <String, dynamic>{'role': role.name};
    if (idx >= 0) {
      final existing = _allUsers[idx];
      final nextShop = promotingToSeller && existing.shopName.trim().isEmpty
          ? existing.name
          : existing.shopName;
      final nextStatus = promotingToSeller
          ? SellerApprovalStatus.approved
          : existing.sellerStatus;
      _allUsers[idx] = existing.copyWith(
        role: role,
        sellerStatus: nextStatus,
        shopName: nextShop,
      );
      if (promotingToSeller) {
        updates['sellerStatus'] = SellerApprovalStatus.approved.name;
        updates['shopName'] = nextShop;
      }
    } else if (promotingToSeller) {
      updates['sellerStatus'] = SellerApprovalStatus.approved.name;
    }
    if (_firebaseReady) {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .set(updates, SetOptions(merge: true))
          .catchError((Object e) => _handleFirestoreError('user profile', e));
    }
    notifyListeners();
  }

  String generateOrdersCsv() {
    final buf = StringBuffer(
      'OrderID,Customer,Email,Status,Subtotal,Discount,Shipping,Tax,Total,Tracking,CreatedAt\n',
    );
    for (final o in _orders) {
      buf.writeln(
        '"${o.id}","${o.userName}","${o.userEmail}","${o.status.label}",'
        '${o.subtotal.toStringAsFixed(2)},${o.discount.toStringAsFixed(2)},'
        '${o.shippingFee.toStringAsFixed(2)},${o.tax.toStringAsFixed(2)},'
        '${o.total.toStringAsFixed(2)},"${o.trackingNumber}","${o.createdAt.toIso8601String()}"',
      );
    }
    return buf.toString();
  }

  String generateInventoryCsv() {
    final buf = StringBuffer(
      'ProductID,Name,Brand,Category,Price,OriginalPrice,Stock,DeliveryTag,Rating\n',
    );
    for (final p in _products) {
      buf.writeln(
        '"${p.id}","${p.name.replaceAll('"', '""')}","${p.brand}","${p.category}",'
        '${p.price.toStringAsFixed(2)},${p.originalPrice?.toStringAsFixed(2) ?? ''},'
        '${p.stock},"${p.deliveryTag}",${p.rating}',
      );
    }
    return buf.toString();
  }

  // ==================== NOTIFICATIONS ====================

  String? _lastSyncError;
  DateTime? _lastSyncErrorAt;

  /// Most recent Firestore write error message, or null when synced cleanly.
  String? get lastSyncError => _lastSyncError;

  void clearLastSyncError() {
    if (_lastSyncError == null) return;
    _lastSyncError = null;
    notifyListeners();
  }

  void _handleFirestoreError(String action, Object error) {
    final msg =
        'Could not save $action. Please check your connection and try again.';
    _lastSyncError = msg;
    debugPrint('Firestore sync failed ($action): $error');
    final now = DateTime.now();
    if (_lastSyncErrorAt == null ||
        now.difference(_lastSyncErrorAt!) >= const Duration(seconds: 5)) {
      _lastSyncErrorAt = now;
      final item = PushNotificationItem(
        id: _uuid.v4(),
        title: 'Sync Failed',
        body: msg,
        timestamp: now,
      );
      _activePushBanner = item;
      _bannerTimer?.cancel();
      _bannerTimer = Timer(const Duration(seconds: 4), () {
        _activePushBanner = null;
        notifyListeners();
      });
    }
    notifyListeners();
  }

  void _handleFirestoreListenerError(String stream, Object error) {
    debugPrint('Firestore listener error ($stream): $error');
  }

  void emitPushNotification({
    required String title,
    required String body,
    String? orderId,
    bool isPromo = false,
  }) {
    if (_currentUser != null) {
      if (isPromo && !_currentUser!.promoAlerts) return;
      if (!isPromo && !_currentUser!.pushOrderUpdates) return;
    }
    final item = PushNotificationItem(
      id: _uuid.v4(),
      title: title,
      body: body,
      timestamp: DateTime.now(),
      orderId: orderId,
    );
    _notifications.insert(0, item);
    _activePushBanner = item;
    _bannerTimer?.cancel();
    _bannerTimer = Timer(const Duration(seconds: 4), () {
      _activePushBanner = null;
      notifyListeners();
    });
    notifyListeners();
  }

  // ==================== TWO-FACTOR EMAIL OTP ====================

  /// Sends a 6-digit OTP email through Google Apps Script Webhook (free),
  /// EmailJS REST API (free tier), or falls back cleanly with an exact setup error.
  Future<({bool emailQueued, String? error})> requestTwoFactorEmailOtp() async {
    final user = _currentUser;
    if (user == null || user.email.trim().isEmpty) {
      return (
        emailQueued: false,
        error: 'No verified email found for your account.',
      );
    }

    final rng = Random.secure();
    final code = (100000 + rng.nextInt(900000)).toString();
    _twoFactorCode = code;
    _twoFactorExpiry = DateTime.now().add(const Duration(minutes: 5));
    _twoFactorAttemptsLeft = 3;

    return _dispatchOtpEmail(
      toEmail: user.email.trim(),
      toName: user.name.trim(),
      code: code,
    );
  }

  /// Admin helper to test real OTP email delivery right from Settings.
  Future<({bool sent, String? error})> sendTestEmailOtp(String toEmail) async {
    final rng = Random.secure();
    final code = (100000 + rng.nextInt(900000)).toString();
    final res = await _dispatchOtpEmail(
      toEmail: toEmail.trim(),
      toName: _currentUser?.name ?? 'Admin',
      code: code,
    );
    return (sent: res.emailQueued, error: res.error);
  }

  Future<({bool emailQueued, String? error})> _dispatchOtpEmail({
    required String toEmail,
    required String toName,
    required String code,
  }) async {
    final subject = '$_storeName Checkout Verification Code: $code';
    final plainText =
        'Your $_storeName 2-step checkout verification code is $code. '
        'It expires in 5 minutes. Do not share this code with anyone.';
    final htmlBody =
        '<div style="font-family:sans-serif;padding:16px">'
        '<h2>$_storeName 2-Step Verification</h2>'
        '<p>Hi $toName,</p>'
        '<p>Use the verification code below to authorize your checkout:</p>'
        '<p style="font-size:28px;font-weight:bold;letter-spacing:6px">$code</p>'
        '<p style="color:#666">This code expires in 5 minutes.</p>'
        '</div>';

    if (toEmail.trim().isEmpty || !toEmail.contains('@')) {
      return (
        emailQueued: false,
        error: 'Invalid recipient email address for 2FA verification.',
      );
    }

    // 1) Free Google Apps Script Web App Webhook (uses text/plain to avoid Web CORS preflight)
    if (_emailOtpWebhookUrl.trim().isNotEmpty) {
      final cleanUrl = _normalizeAppsScriptUrl(_emailOtpWebhookUrl);
      final validAppsScript = RegExp(
        r'^https://script\.google\.com/macros/s/[A-Za-z0-9_-]+/exec$',
      ).hasMatch(cleanUrl);
      if (!validAppsScript) {
        return (
          emailQueued: false,
          error:
              'Invalid Apps Script URL (looks corrupted or pasted twice). It must match https://script.google.com/macros/s/<ID>/exec.',
        );
      }
      try {
        final uri = Uri.parse(cleanUrl);
        var resp = await http
            .post(
              uri,
              headers: const {'Content-Type': 'text/plain; charset=utf-8'},
              body: jsonEncode({
                'to': toEmail,
                'name': toName,
                'code': code,
                'storeName': _storeName,
                'subject': subject,
                'text': plainText,
                'html': htmlBody,
              }),
            )
            .timeout(const Duration(seconds: 20));

        // Google Apps Script returns 302 -> script.googleusercontent.com/macros/echo
        // when returning ContentService JSON; dart:http does not auto-follow POST redirects.
        int redirects = 0;
        while (!kIsWeb &&
            redirects < 3 &&
            (resp.statusCode == 301 ||
                resp.statusCode == 302 ||
                resp.statusCode == 303 ||
                resp.statusCode == 307 ||
                resp.statusCode == 308)) {
          final location = resp.headers['location'];
          if (location == null || location.isEmpty) break;
          resp = await http
              .get(Uri.parse(location))
              .timeout(const Duration(seconds: 20));
          redirects++;
        }

        if (resp.statusCode >= 200 && resp.statusCode < 400) {
          final rawBody = resp.body.trim();
          final bodyLower = rawBody.toLowerCase();

          // Check structured JSON response from Apps Script when available
          if (rawBody.startsWith('{')) {
            try {
              final decoded = jsonDecode(rawBody);
              if (decoded is Map) {
                if (decoded['ok'] == false || decoded['error'] != null) {
                  return (
                    emailQueued: false,
                    error:
                        'Apps Script error: ${decoded['error'] ?? 'Email was not sent.'}',
                  );
                }
                return (emailQueued: true, error: null);
              }
            } catch (_) {}
          }

          if (bodyLower.contains('<!doctype html') ||
              bodyLower.contains('<html')) {
            // Extract real runtime exception from Apps Script HTML error page
            // (e.g. quota exceeded, invalid recipient, MailApp permission error).
            final match = RegExp(
              r'<div[^>]*monospace[^>]*>([\s\S]*?)</div>',
              caseSensitive: false,
            ).firstMatch(rawBody);
            if (match != null) {
              final msg = match
                  .group(1)!
                  .replaceAll(RegExp(r'<[^>]+>'), '')
                  .replaceAll('&quot;', '"')
                  .replaceAll('&#39;', "'")
                  .replaceAll('&lt;', '<')
                  .replaceAll('&gt;', '>')
                  .replaceAll('&amp;', '&')
                  .trim();
              return (
                emailQueued: false,
                error: 'Google Apps Script error: $msg',
              );
            }
            if (bodyLower.contains('accounts.google.com') ||
                bodyLower.contains('sorry, unable to open the file')) {
              return (
                emailQueued: false,
                error:
                    'Google Apps Script returned a login/permission page. Redeploy with "Execute as: Me" and "Who has access: Anyone".',
              );
            }
            return (
              emailQueued: false,
              error:
                  'Google Apps Script returned an unexpected HTML page instead of JSON confirmation.',
            );
          }
          return (emailQueued: true, error: null);
        }
        return (
          emailQueued: false,
          error:
              'Apps Script email failed (HTTP ${resp.statusCode}). Check deployment permissions ("Anyone").',
        );
      } catch (e) {
        return (
          emailQueued: false,
          error:
              'Could not reach Google Apps Script URL ($e). Ensure "Who has access" is set to "Anyone" (personal @gmail.com account).',
        );
      }
    }

    // 2) Free EmailJS REST API
    if (_emailJsServiceId.trim().isNotEmpty &&
        _emailJsTemplateId.trim().isNotEmpty &&
        _emailJsPublicKey.trim().isNotEmpty) {
      try {
        final resp = await http
            .post(
              Uri.parse('https://api.emailjs.com/api/v1.0/email/send'),
              headers: const {'Content-Type': 'application/json'},
              body: jsonEncode({
                'service_id': _emailJsServiceId.trim(),
                'template_id': _emailJsTemplateId.trim(),
                'user_id': _emailJsPublicKey.trim(),
                'template_params': {
                  'to_email': toEmail,
                  'email': toEmail,
                  'to_name': toName,
                  'otp_code': code,
                  'passcode': code,
                  'code': code,
                  'store_name': _storeName,
                },
              }),
            )
            .timeout(const Duration(seconds: 12));
        if (resp.statusCode >= 200 && resp.statusCode < 300) {
          return (emailQueued: true, error: null);
        }
        return (
          emailQueued: false,
          error: 'EmailJS failed (HTTP ${resp.statusCode}): ${resp.body}',
        );
      } catch (e) {
        return (
          emailQueued: false,
          error: 'Could not reach EmailJS API: $e',
        );
      }
    }

    // 3) Fallback queue to Firestore `mail` collection + explicit setup message
    if (_firebaseReady) {
      unawaited(
        FirebaseFirestore.instance
            .collection('mail')
            .add({
              'to': [toEmail],
              'message': {
                'subject': subject,
                'text': plainText,
                'html': htmlBody,
              },
              'createdAt': FieldValue.serverTimestamp(),
            })
            .then((_) {})
            .catchError((Object e) => _handleFirestoreError('email OTP', e)),
      );
    }
    return (
      emailQueued: false,
      error:
          'Email sender not connected yet. Admin must set a Google Apps Script URL or EmailJS key in Profile > Admin Store Operations.',
    );
  }

  /// Strictly validates the entered 6-digit code against the active issued challenge.
  /// Returns null on exact match; returns an error message otherwise.
  String? verifyTwoFactorEmailOtp(String enteredCode) {
    final trimmed = enteredCode.trim();
    if (!RegExp(r'^\d{6}$').hasMatch(trimmed)) {
      return 'Enter a valid 6-digit verification code';
    }
    if (_twoFactorCode == null || _twoFactorExpiry == null) {
      return 'No active verification code. Tap Resend Code to get a new code.';
    }
    if (DateTime.now().isAfter(_twoFactorExpiry!)) {
      _twoFactorCode = null;
      _twoFactorExpiry = null;
      _twoFactorAttemptsLeft = 0;
      return 'Verification code expired. Please request a new code.';
    }
    if (trimmed != _twoFactorCode) {
      _twoFactorAttemptsLeft--;
      if (_twoFactorAttemptsLeft <= 0) {
        _twoFactorCode = null;
        _twoFactorExpiry = null;
        return 'Too many incorrect attempts. Request a new code to continue.';
      }
      return 'Incorrect verification code. $_twoFactorAttemptsLeft attempt(s) remaining.';
    }

    // Consume single-use OTP on match
    _twoFactorCode = null;
    _twoFactorExpiry = null;
    _twoFactorAttemptsLeft = 0;
    return null;
  }

  void dismissPushBanner() {
    _bannerTimer?.cancel();
    _activePushBanner = null;
    notifyListeners();
  }

  void markAllNotificationsRead() {
    for (int i = 0; i < _notifications.length; i++) {
      _notifications[i] = _notifications[i].copyWith(isRead: true);
    }
    notifyListeners();
  }

  // ==================== 24/7 CUSTOMER SUPPORT ====================

  Future<void> sendSupportMessage(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    final user = _currentUser;
    final userMsg = SupportMessage(
      id: _uuid.v4(),
      isUser: true,
      senderLabel: user?.name ?? 'You',
      userId: user?.uid ?? '',
      userName: user?.name ?? 'Shopper',
      text: trimmed,
      timestamp: DateTime.now(),
    );
    if (_firebaseReady && user != null) {
      await FirebaseFirestore.instance
          .collection('support_chats')
          .doc(userMsg.id)
          .set(userMsg.toMap())
          .catchError((Object e) => _handleFirestoreError('support message', e));
    } else {
      _supportMessages.add(userMsg);
      notifyListeners();
    }

    if (!_liveAgentJoined) {
      Future.delayed(const Duration(milliseconds: 550), () async {
        final reply = _generateContextualSupportReply(trimmed);
        if (_firebaseReady && user != null) {
          await FirebaseFirestore.instance
              .collection('support_chats')
              .doc(reply.id)
              .set(reply.toMap())
              .catchError((Object e) => _handleFirestoreError('support reply', e));
        } else {
          _supportMessages.add(reply);
          notifyListeners();
        }
      });
    }
  }

  Future<void> adminReplySupportChat({
    required String userId,
    required String userName,
    required String text,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    final msg = SupportMessage(
      id: _uuid.v4(),
      isUser: false,
      isAdminAgent: true,
      senderLabel: '${_currentUser?.name ?? 'Admin'} • Live Specialist',
      userId: userId,
      userName: userName,
      text: trimmed,
      timestamp: DateTime.now(),
    );
    if (_firebaseReady) {
      await FirebaseFirestore.instance
          .collection('support_chats')
          .doc(msg.id)
          .set(msg.toMap())
          .catchError((Object e) => _handleFirestoreError('support message', e));
    } else {
      _remoteSupportChats.add(msg);
    }
    notifyListeners();
  }

  void connectLiveAgent() {
    _liveAgentJoined = true;
    final msg = SupportMessage(
      id: _uuid.v4(),
      isUser: false,
      isAdminAgent: true,
      senderLabel: 'Live Support Queue',
      userId: _currentUser?.uid ?? '',
      userName: _currentUser?.name ?? 'Shopper',
      text:
          'Hi ${_currentUser?.name.split(' ').first ?? 'there'}! Your live chat thread is now visible in our Admin Support Desk. Send your message and a specialist will reply right here.',
      timestamp: DateTime.now(),
      quickReplies: const [
        'Speed up my delivery',
        'Help with a return',
      ],
    );
    if (_firebaseReady && _currentUser != null) {
      unawaited(
        FirebaseFirestore.instance
            .collection('support_chats')
            .doc(msg.id)
            .set(msg.toMap())
            .catchError((Object e) => _handleFirestoreError('support message', e)),
      );
    } else {
      _supportMessages.add(msg);
    }
    notifyListeners();
  }

  Future<void> submitSupportTicket({
    required String channel,
    required String subject,
    required String message,
  }) async {
    final ticket = SupportTicket(
      id: 'TCK-${1000 + (DateTime.now().millisecondsSinceEpoch % 8999)}',
      channel: channel,
      subject: subject.trim(),
      message: message.trim(),
      status: 'Open',
      createdAt: DateTime.now(),
      userId: _currentUser?.uid ?? '',
      userName: _currentUser?.name ?? 'Shopper',
      userEmail: _currentUser?.email ?? '',
    );
    _supportTickets.insert(0, ticket);
    if (_firebaseReady) {
      await FirebaseFirestore.instance
          .collection('support_tickets')
          .doc(ticket.id)
          .set(ticket.toMap())
          .catchError((Object e) => _handleFirestoreError('support ticket', e));
    }
    notifyListeners();
  }

  Future<void> replyToTicket({
    required String ticketId,
    required String status,
    required String reply,
  }) async {
    final idx = _supportTickets.indexWhere((t) => t.id == ticketId);
    if (idx < 0) return;
    final updated = _supportTickets[idx].copyWith(
      status: status,
      adminReply: reply.trim(),
    );
    _supportTickets[idx] = updated;
    if (_firebaseReady) {
      await FirebaseFirestore.instance
          .collection('support_tickets')
          .doc(ticketId)
          .set(updated.toMap(), SetOptions(merge: true))
          .catchError((Object e) => _handleFirestoreError('support ticket update', e));
    }
    notifyListeners();
  }

  SupportMessage _generateContextualSupportReply(String input) {
    final lower = input.toLowerCase();
    final sender = _liveAgentJoined ? 'Maya • Live Specialist' : 'SnapMart AI Assistant';
    final uid = _currentUser?.uid ?? '';
    final uName = _currentUser?.name ?? 'Shopper';

    if (lower.contains('track') || lower.contains('order') || lower.contains('where')) {
      final userOrders = currentUserOrders;
      if (userOrders.isEmpty) {
        return SupportMessage(
          id: _uuid.v4(),
          isUser: false,
          userId: uid,
          userName: uName,
          senderLabel: sender,
          text:
              'You have no active orders yet. Add any item to your bag and check out to unlock real-time tracking & push alerts!',
          timestamp: DateTime.now(),
          quickReplies: const ['Any promo codes?', 'Recommend tech gear'],
        );
      }
      final latest = userOrders.first;
      return SupportMessage(
        id: _uuid.v4(),
        isUser: false,
        userId: uid,
        userName: uName,
        senderLabel: sender,
        text:
            'Your latest order ${latest.id} is currently "${latest.status.label}".\nTracking: ${latest.trackingNumber}\nETA: ${latest.estimatedDelivery}',
        timestamp: DateTime.now(),
        quickReplies: const ['How do returns work?', 'Connect live agent'],
      );
    }

    if (lower.contains('promo') || lower.contains('discount') || lower.contains('code')) {
      final promosText = activePromos.isEmpty
          ? 'No active promo codes right now. Check back soon!'
          : activePromos
              .map((p) =>
                  '• ${p.code} — ${p.discountType == PromoDiscountType.percent ? '${p.value.toStringAsFixed(0)}% off' : '${formatPrice(p.value)} off'} (${p.title})')
              .join('\n');
      return SupportMessage(
        id: _uuid.v4(),
        isUser: false,
        userId: uid,
        userName: uName,
        senderLabel: sender,
        text:
            'Active promo codes:\n$promosText\nPlus free shipping on orders over ${formatPrice(_freeShippingThreshold)}!',
        timestamp: DateTime.now(),
      );
    }

    if (lower.contains('return') || lower.contains('refund') || lower.contains('exchange')) {
      return SupportMessage(
        id: _uuid.v4(),
        isUser: false,
        userId: uid,
        userName: uName,
        senderLabel: sender,
        text:
            'Returns & exchanges take 30 seconds! Open Orders -> select a delivered order -> tap "Return / Exchange / Refund" for free doorstep pickup and instant refund.',
        timestamp: DateTime.now(),
      );
    }

    if (lower.contains('recommend') || lower.contains('tech') || lower.contains('suggest')) {
      final top = _products.take(2).map((p) => '• ${p.name} (${formatPrice(p.price)})').join('\n');
      return SupportMessage(
        id: _uuid.v4(),
        isUser: false,
        userId: uid,
        userName: uName,
        senderLabel: sender,
        text: 'Top customer favorites right now:\n$top',
        timestamp: DateTime.now(),
      );
    }

    if (lower.contains('agent') || lower.contains('human') || lower.contains('live')) {
      _liveAgentJoined = true;
      return SupportMessage(
        id: _uuid.v4(),
        isUser: false,
        isAdminAgent: true,
        userId: uid,
        userName: uName,
        senderLabel: 'Live Support Queue',
        text:
            'You’re connected to live support! Tell us your order ID or question and an Admin specialist will reply here.',
        timestamp: DateTime.now(),
      );
    }

    return SupportMessage(
      id: _uuid.v4(),
      isUser: false,
      userId: uid,
      userName: uName,
      senderLabel: sender,
      text:
          'Got it! I’ve noted your message: "$input". Would you like me to check your latest order, share promo codes, or connect a live specialist?',
      timestamp: DateTime.now(),
      quickReplies: const [
        'Track my latest order',
        'Any promo codes?',
        'Connect live agent',
      ],
    );
  }

  // ==================== MULTI-VENDOR SELLER, APPROVAL & COMMISSION ====================

  Future<void> updateCommissionSettings({
    required double defaultRate,
    Map<String, double>? categoryRates,
  }) async {
    _defaultCommissionRate = defaultRate.clamp(0.0, 0.60);
    if (categoryRates != null) {
      _categoryCommissionRates = Map<String, double>.from(categoryRates)
        ..removeWhere((_, v) => v < 0 || v > 0.60);
    }
    if (_firebaseReady) {
      await FirebaseFirestore.instance
          .collection('app_config')
          .doc('store')
          .set({
            'defaultCommissionRate': _defaultCommissionRate,
            'categoryCommissionRates': _categoryCommissionRates,
          }, SetOptions(merge: true))
          .catchError((Object e) => _handleFirestoreError('commission settings', e));
    }
    notifyListeners();
  }

  Future<void> approveSeller(String uid) async {
    final idx = _allUsers.indexWhere((u) => u.uid == uid);
    if (idx >= 0) {
      _allUsers[idx] = _allUsers[idx].copyWith(
        sellerStatus: SellerApprovalStatus.approved,
        sellerRejectionReason: '',
        isDisabled: false,
      );
    }
    if (_firebaseReady) {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .set({
            'sellerStatus': SellerApprovalStatus.approved.name,
            'sellerRejectionReason': '',
            'isDisabled': false,
          }, SetOptions(merge: true))
          .catchError((Object e) => _handleFirestoreError('seller approval', e));
    }
    _sendRemotePush(
      topic: PushNotificationService.userTopic(uid),
      title: 'Seller Account Approved!',
      body: 'Welcome to SnapMart Seller Hub — you can now list products.',
      data: {'type': 'seller_approved'},
    );
    notifyListeners();
  }

  Future<void> rejectSeller(String uid, String reason) async {
    final clean = reason.trim();
    final idx = _allUsers.indexWhere((u) => u.uid == uid);
    if (idx >= 0) {
      _allUsers[idx] = _allUsers[idx].copyWith(
        sellerStatus: SellerApprovalStatus.rejected,
        sellerRejectionReason: clean,
      );
    }
    if (_firebaseReady) {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .set({
            'sellerStatus': SellerApprovalStatus.rejected.name,
            'sellerRejectionReason': clean,
          }, SetOptions(merge: true))
          .catchError((Object e) => _handleFirestoreError('seller rejection', e));
    }
    _sendRemotePush(
      topic: PushNotificationService.userTopic(uid),
      title: 'Seller Application Update',
      body: clean.isNotEmpty
          ? 'Your application needs changes: $clean'
          : 'Your seller application was not approved.',
      data: {'type': 'seller_rejected'},
    );
    notifyListeners();
  }

  Future<void> approveProduct(String productId) async {
    final idx = _products.indexWhere((p) => p.id == productId);
    if (idx < 0) return;
    final updated = _products[idx].copyWith(
      approvalStatus: ProductApprovalStatus.approved,
      rejectionReason: '',
    );
    _products[idx] = updated;
    _productsById[updated.id] = updated;
    if (_firebaseReady) {
      await FirebaseFirestore.instance
          .collection('products')
          .doc(productId)
          .set({
            'approvalStatus': ProductApprovalStatus.approved.name,
            'rejectionReason': '',
          }, SetOptions(merge: true))
          .catchError((Object e) => _handleFirestoreError('product approval', e));
    }
    if (updated.sellerId.isNotEmpty) {
      _sendRemotePush(
        topic: PushNotificationService.userTopic(updated.sellerId),
        title: 'Product Approved & Live!',
        body: '"${updated.name}" is now visible to shoppers.',
        data: {'type': 'product_approved', 'productId': updated.id},
      );
    }
    notifyListeners();
  }

  Future<void> rejectProduct(String productId, String reason) async {
    final idx = _products.indexWhere((p) => p.id == productId);
    if (idx < 0) return;
    final clean = reason.trim();
    final updated = _products[idx].copyWith(
      approvalStatus: ProductApprovalStatus.rejected,
      rejectionReason: clean,
    );
    _products[idx] = updated;
    _productsById[updated.id] = updated;
    if (_firebaseReady) {
      await FirebaseFirestore.instance
          .collection('products')
          .doc(productId)
          .set({
            'approvalStatus': ProductApprovalStatus.rejected.name,
            'rejectionReason': clean,
          }, SetOptions(merge: true))
          .catchError((Object e) => _handleFirestoreError('product rejection', e));
    }
    if (updated.sellerId.isNotEmpty) {
      _sendRemotePush(
        topic: PushNotificationService.userTopic(updated.sellerId),
        title: 'Product Needs Changes',
        body: clean.isNotEmpty
            ? '"${updated.name}" rejected: $clean'
            : '"${updated.name}" was rejected by Admin.',
        data: {'type': 'product_rejected', 'productId': updated.id},
      );
    }
    notifyListeners();
  }

  /// Submits a new or edited seller product for Admin approval.
  /// Always enforces `approvalStatus: pending` so sellers cannot self-approve.
  Future<String?> submitSellerProduct(Product product) async {
    final user = _currentUser;
    if (user == null || !user.isApprovedSeller) {
      return 'Only approved sellers can submit products.';
    }
    final submitted = product.copyWith(
      sellerId: user.uid,
      sellerName:
          user.shopName.trim().isNotEmpty ? user.shopName.trim() : user.name,
      approvalStatus: ProductApprovalStatus.pending,
      rejectionReason: '',
    );
    final idx = _products.indexWhere((p) => p.id == submitted.id);
    if (idx >= 0) {
      _products[idx] = submitted;
    } else {
      _products.insert(0, submitted);
    }
    _productsById[submitted.id] = submitted;
    if (_firebaseReady) {
      await FirebaseFirestore.instance
          .collection('products')
          .doc(submitted.id)
          .set(submitted.toMap())
          .catchError((Object e) => _handleFirestoreError('seller product', e));
    }
    _sendRemotePush(
      topic: PushNotificationService.topicAdmin,
      title: 'Product Pending Approval',
      body: '${submitted.sellerName} submitted "${submitted.name}".',
      data: {'type': 'product_pending', 'productId': submitted.id},
    );
    notifyListeners();
    return null;
  }

  int _fulfillmentRank(OrderStatus status) {
    switch (status) {
      case OrderStatus.placed:
        return 0;
      case OrderStatus.packed:
        return 1;
      case OrderStatus.shipped:
        return 2;
      case OrderStatus.outForDelivery:
        return 3;
      case OrderStatus.delivered:
        return 4;
      case OrderStatus.completed:
        return 5;
      case OrderStatus.returnRequested:
      case OrderStatus.returned:
      case OrderStatus.refunded:
        return -1;
    }
  }

  Future<void> _syncSellerOrdersFromParent(
    OrderModel parent, {
    required OrderStatus status,
    String? trackingNumber,
    String? estimatedDelivery,
    required String note,
  }) async {
    if (status == OrderStatus.refunded) {
      await _reverseSellerOrdersForParent(parent.id);
      return;
    }
    final now = DateTime.now();
    for (int i = 0; i < _sellerOrders.length; i++) {
      final so = _sellerOrders[i];
      if (so.parentOrderId != parent.id || so.payoutStatus == 'reversed') {
        continue;
      }
      final deliveredStamp =
          (status == OrderStatus.delivered || status == OrderStatus.completed)
              ? (so.deliveredAt ?? now)
              : so.deliveredAt;
      final canReleaseNow = status == OrderStatus.completed &&
          so.payoutStatus == 'held' &&
          so.payoutId == null &&
          (!so.isCod || so.codCashReceived);
      final updated = so.copyWith(
        status: status,
        deliveredAt: deliveredStamp,
        trackingNumber: (trackingNumber != null && trackingNumber.trim().isNotEmpty)
            ? trackingNumber.trim()
            : so.trackingNumber,
        estimatedDelivery:
            (estimatedDelivery != null && estimatedDelivery.trim().isNotEmpty)
                ? estimatedDelivery.trim()
                : ((status == OrderStatus.delivered ||
                        status == OrderStatus.completed)
                    ? 'Delivered'
                    : so.estimatedDelivery),
        payoutStatus: canReleaseNow ? 'available' : so.payoutStatus,
        history: [
          ...so.history,
          OrderStatusEvent(status: status, timestamp: now, note: note),
        ],
      );
      _sellerOrders[i] = updated;
      if (_firebaseReady) {
        unawaited(
          FirebaseFirestore.instance
              .collection('seller_orders')
              .doc(updated.id)
              .set(updated.toMap(), SetOptions(merge: true))
              .catchError((Object e) => _handleFirestoreError('seller order sync', e)),
        );
      }
      if (canReleaseNow && so.sellerNetAmount > 0) {
        final net = so.sellerNetAmount;
        if (_currentUser?.uid == so.sellerId) {
          final u = _currentUser!;
          _currentUser = u.copyWith(
            sellerPendingBalance:
                (u.sellerPendingBalance - net).clamp(0.0, 9999999.0),
            sellerBalance: u.sellerBalance + net,
            sellerTotalEarned: u.sellerTotalEarned + net,
          );
        }
        final sIdx = _allUsers.indexWhere((u) => u.uid == so.sellerId);
        if (sIdx >= 0) {
          final su = _allUsers[sIdx];
          _allUsers[sIdx] = su.copyWith(
            sellerPendingBalance:
                (su.sellerPendingBalance - net).clamp(0.0, 9999999.0),
            sellerBalance: su.sellerBalance + net,
            sellerTotalEarned: su.sellerTotalEarned + net,
          );
        }
        if (_firebaseReady) {
          unawaited(
            FirebaseFirestore.instance
                .collection('users')
                .doc(so.sellerId)
                .set({
                  'sellerPendingBalance': FieldValue.increment(-net),
                  'sellerBalance': FieldValue.increment(net),
                  'sellerTotalEarned': FieldValue.increment(net),
                }, SetOptions(merge: true))
                .catchError((Object e) => _handleFirestoreError('seller balance release', e)),
          );
        }
      }
    }
  }

  Future<String?> updateSellerOrderStatus(
    String sellerOrderId, {
    required OrderStatus status,
    String? trackingNumber,
    String? estimatedDelivery,
    String? customNote,
  }) async {
    final idx = _sellerOrders.indexWhere((o) => o.id == sellerOrderId);
    if (idx < 0) return 'Order not found.';
    final current = _sellerOrders[idx];
    final user = _currentUser;
    if (user == null || (!user.isAdmin && user.uid != current.sellerId)) {
      return 'You can only update your own seller orders.';
    }
    if (!user.isAdmin) {
      final curRank = _fulfillmentRank(current.status);
      final nextRank = _fulfillmentRank(status);
      if (nextRank < 0) {
        return 'Only Admins can mark orders as ${status.label}.';
      }
      if (curRank >= 0 && nextRank < curRank) {
        return 'Order status can only move forward.';
      }
      if (status == OrderStatus.completed &&
          current.status != OrderStatus.delivered &&
          current.status != OrderStatus.completed) {
        return 'Order must be delivered before marking completed.';
      }
    }

    final note = (customNote != null && customNote.trim().isNotEmpty)
        ? customNote.trim()
        : '${current.sellerName}: ${status.label}';
    final now = DateTime.now();
    final deliveredStamp =
        (status == OrderStatus.delivered || status == OrderStatus.completed)
            ? (current.deliveredAt ?? now)
            : current.deliveredAt;

    // Weekly payout rule: Delivered keeps money Pending during return window.
    // Earnings move to Available ONLY once Completed AND (if COD) cash received.
    final canReleaseNow = status == OrderStatus.completed &&
        current.payoutStatus == 'held' &&
        current.payoutId == null &&
        (!current.isCod || current.codCashReceived);
    final nextPayoutStatus = canReleaseNow
        ? 'available'
        : (status == OrderStatus.refunded ? 'reversed' : current.payoutStatus);

    final updated = current.copyWith(
      status: status,
      deliveredAt: deliveredStamp,
      trackingNumber: (trackingNumber != null && trackingNumber.trim().isNotEmpty)
          ? trackingNumber.trim()
          : current.trackingNumber,
      estimatedDelivery:
          (estimatedDelivery != null && estimatedDelivery.trim().isNotEmpty)
              ? estimatedDelivery.trim()
              : ((status == OrderStatus.delivered ||
                      status == OrderStatus.completed)
                  ? 'Delivered'
                  : current.estimatedDelivery),
      payoutStatus: nextPayoutStatus,
      history: [
        ...current.history,
        OrderStatusEvent(
          status: status,
          timestamp: now,
          note: note,
        ),
      ],
    );
    _sellerOrders[idx] = updated;

    if (_firebaseReady) {
      await FirebaseFirestore.instance
          .collection('seller_orders')
          .doc(updated.id)
          .set(updated.toMap(), SetOptions(merge: true))
          .catchError((Object e) => _handleFirestoreError('seller order status', e));
    }

    // Release pending earnings → available balance upon completion
    if (canReleaseNow && current.sellerNetAmount > 0) {
      final net = current.sellerNetAmount;
      if (_currentUser?.uid == current.sellerId) {
        final u = _currentUser!;
        await updateUserProfile(
          u.copyWith(
            sellerPendingBalance:
                (u.sellerPendingBalance - net).clamp(0.0, 9999999.0),
            sellerBalance: u.sellerBalance + net,
            sellerTotalEarned: u.sellerTotalEarned + net,
          ),
        );
      } else {
        final sIdx = _allUsers.indexWhere((u) => u.uid == current.sellerId);
        if (sIdx >= 0) {
          final su = _allUsers[sIdx];
          _allUsers[sIdx] = su.copyWith(
            sellerPendingBalance:
                (su.sellerPendingBalance - net).clamp(0.0, 9999999.0),
            sellerBalance: su.sellerBalance + net,
            sellerTotalEarned: su.sellerTotalEarned + net,
          );
        }
        if (_firebaseReady) {
          unawaited(
            FirebaseFirestore.instance
                .collection('users')
                .doc(current.sellerId)
                .set({
                  'sellerPendingBalance': FieldValue.increment(-net),
                  'sellerBalance': FieldValue.increment(net),
                  'sellerTotalEarned': FieldValue.increment(net),
                }, SetOptions(merge: true))
                .catchError((Object e) => _handleFirestoreError('seller balance release', e)),
          );
        }
      }
    }

    // Mirror tracking note onto parent shopper order without letting one
    // seller falsely advance another unshipped seller's portion of the order.
    final pIdx = _orders.indexWhere((o) => o.id == current.parentOrderId);
    if (pIdx >= 0) {
      final parent = _orders[pIdx];
      final activeSiblings = _sellerOrders
          .where(
            (so) =>
                so.parentOrderId == current.parentOrderId &&
                so.payoutStatus != 'reversed',
          )
          .toList();
      var nextParentStatus = status;
      if (activeSiblings.length > 1) {
        final ranked = activeSiblings
            .where((so) => _fulfillmentRank(so.status) >= 0)
            .toList();
        if (ranked.isNotEmpty) {
          ranked.sort(
            (a, b) =>
                _fulfillmentRank(a.status).compareTo(_fulfillmentRank(b.status)),
          );
          nextParentStatus = ranked.first.status;
        } else {
          nextParentStatus = parent.status;
        }
      }
      final updatedParent = parent.copyWith(
        status: nextParentStatus,
        trackingNumber: activeSiblings.length <= 1
            ? updated.trackingNumber
            : parent.trackingNumber,
        estimatedDelivery: activeSiblings.length <= 1
            ? updated.estimatedDelivery
            : parent.estimatedDelivery,
        history: [
          ...parent.history,
          OrderStatusEvent(
            status: status,
            timestamp: DateTime.now(),
            note: note,
          ),
        ],
      );
      _orders[pIdx] = updatedParent;
      if (_firebaseReady) {
        unawaited(
          FirebaseFirestore.instance
              .collection('orders')
              .doc(parent.id)
              .set(updatedParent.toMap(), SetOptions(merge: true))
              .catchError((Object e) => _handleFirestoreError('parent order status', e)),
        );
      }
      _sendRemotePush(
        topic: PushNotificationService.userTopic(parent.userId),
        title: '${parent.id}: ${status.label}',
        body: note,
        data: {'type': 'order_status', 'orderId': parent.id},
      );
    }

    notifyListeners();
    return null;
  }

  Future<void> _reverseSellerOrdersForParent(String parentOrderId) async {
    for (int i = 0; i < _sellerOrders.length; i++) {
      final so = _sellerOrders[i];
      if (so.parentOrderId != parentOrderId) continue;
      if (so.payoutStatus == 'reversed') continue;
      final net = so.sellerNetAmount;
      final wasPaid = so.payoutStatus == 'paid' || so.payoutId != null;
      final updated = so.copyWith(
        status: OrderStatus.refunded,
        payoutStatus: 'reversed',
        // Refund after payout -> negative adjustment deducted from next payout.
        adjustmentPaise: wasPaid ? -so.sellerNetPaise : so.adjustmentPaise,
      );
      _sellerOrders[i] = updated;
      if (_firebaseReady) {
        unawaited(
          FirebaseFirestore.instance
              .collection('seller_orders')
              .doc(so.id)
              .set(updated.toMap(), SetOptions(merge: true))
              .catchError((Object e) => _handleFirestoreError('seller order reversal', e)),
        );
      }
      if (!wasPaid && net > 0) {
        final field = so.payoutStatus == 'available'
            ? 'sellerBalance'
            : 'sellerPendingBalance';
        final sIdx = _allUsers.indexWhere((u) => u.uid == so.sellerId);
        if (sIdx >= 0) {
          final su = _allUsers[sIdx];
          _allUsers[sIdx] = field == 'sellerBalance'
              ? su.copyWith(
                  sellerBalance: (su.sellerBalance - net).clamp(0.0, 9999999.0),
                )
              : su.copyWith(
                  sellerPendingBalance:
                      (su.sellerPendingBalance - net).clamp(0.0, 9999999.0),
                );
        }
        if (_firebaseReady) {
          unawaited(
            FirebaseFirestore.instance
                .collection('users')
                .doc(so.sellerId)
                .set({field: FieldValue.increment(-net)}, SetOptions(merge: true))
                .catchError((Object e) => _handleFirestoreError('seller balance reversal', e)),
          );
        }
      }
    }
  }

  Future<void> markCodCashReceived(String sellerOrderId) async {
    final idx = _sellerOrders.indexWhere((o) => o.id == sellerOrderId);
    if (idx < 0) return;
    final current = _sellerOrders[idx];
    if (!current.isCod || current.codCashReceived) return;
    final updated = current.copyWith(
      codCashReceived: true,
      history: [
        ...current.history,
        OrderStatusEvent(
          status: current.status,
          timestamp: DateTime.now(),
          note: 'COD cash received from delivery partner',
        ),
      ],
    );
    _sellerOrders[idx] = updated;
    if (_firebaseReady) {
      await FirebaseFirestore.instance
          .collection('seller_orders')
          .doc(updated.id)
          .set({'codCashReceived': true, 'history': updated.history.map((e) => e.toMap()).toList()}, SetOptions(merge: true))
          .catchError((Object e) => _handleFirestoreError('COD cash receipt', e));
    }
    notifyListeners();
  }

  /// Moves delivered orders whose return window has ended (and COD cash received)
  /// to Completed and releases Pending earnings into Available.
  Future<int> completeEligibleSellerOrders({bool forceEarly = false}) async {
    int released = 0;
    for (int i = 0; i < _sellerOrders.length; i++) {
      final so = _sellerOrders[i];
      if (so.payoutStatus != 'held' || so.payoutId != null) continue;
      if (so.isCod && !so.codCashReceived) continue;
      final eligible = forceEarly
          ? (so.status == OrderStatus.delivered ||
              so.status == OrderStatus.completed)
          : so.isEligibleForRelease;
      if (!eligible) continue;
      await updateSellerOrderStatus(
        so.id,
        status: OrderStatus.completed,
        customNote: forceEarly
            ? 'Completed early by Admin • earnings released to Available'
            : 'Return window ended • earnings released to Available',
      );
      released++;
    }
    return released;
  }

  Future<String?> updateSellerBankDetails({
    required String holderName,
    required String accountNumber,
    required String ifsc,
  }) async {
    final user = _currentUser;
    if (user == null || !user.isSeller) return 'Seller account required.';
    final cleanHolder = holderName.trim();
    final cleanAcct = accountNumber.replaceAll(RegExp(r'\s+'), '');
    final cleanIfsc = ifsc.trim().toUpperCase();
    if (cleanHolder.length < 3) return 'Enter account holder name.';
    if (cleanAcct.length < 6) return 'Enter a valid bank account number.';
    if (cleanIfsc.length < 8) return 'Enter a valid IFSC code.';

    await updateUserProfile(
      user.copyWith(
        bankHolderName: cleanHolder,
        bankAccountNumber: cleanAcct,
        bankIfsc: cleanIfsc,
        bankVerified: false,
      ),
    );
    _sendRemotePush(
      topic: PushNotificationService.topicAdmin,
      title: 'Bank Verification Needed',
      body: '${user.shopName.isNotEmpty ? user.shopName : user.name} updated bank details (•••• ${cleanAcct.substring(cleanAcct.length - 4)}).',
      data: {'type': 'bank_verify', 'sellerId': user.uid},
    );
    return null;
  }

  Future<void> setSellerBankVerified(String uid, bool verified) async {
    final idx = _allUsers.indexWhere((u) => u.uid == uid);
    if (idx >= 0) {
      _allUsers[idx] = _allUsers[idx].copyWith(bankVerified: verified);
    }
    if (_currentUser?.uid == uid) {
      _currentUser = _currentUser!.copyWith(bankVerified: verified);
    }
    if (_firebaseReady) {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .set({'bankVerified': verified}, SetOptions(merge: true))
          .catchError((Object e) => _handleFirestoreError('bank verification', e));
    }
    _sendRemotePush(
      topic: PushNotificationService.userTopic(uid),
      title: verified ? 'Bank Details Verified!' : 'Bank Verification Removed',
      body: verified
          ? 'Your bank account is verified — weekly payouts are now active.'
          : 'Please re-check your bank details to resume payouts.',
      data: {'type': 'bank_status', 'verified': '$verified'},
    );
    notifyListeners();
  }

  Future<void> setSellerPayoutHold(
    String uid,
    bool hold, {
    String reason = '',
  }) async {
    final cleanReason = hold ? reason.trim() : '';
    final idx = _allUsers.indexWhere((u) => u.uid == uid);
    if (idx >= 0) {
      _allUsers[idx] = _allUsers[idx].copyWith(
        payoutsOnHold: hold,
        payoutHoldReason: cleanReason,
      );
    }
    if (_currentUser?.uid == uid) {
      _currentUser = _currentUser!.copyWith(
        payoutsOnHold: hold,
        payoutHoldReason: cleanReason,
      );
    }
    if (_firebaseReady) {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .set({
            'payoutsOnHold': hold,
            'payoutHoldReason': cleanReason,
          }, SetOptions(merge: true))
          .catchError((Object e) => _handleFirestoreError('payout hold status', e));
    }
    notifyListeners();
  }

  String _nextPayoutId() {
    final suffix = _uuid.v4().substring(0, 4).toUpperCase();
    return 'PAY-${1000 + (DateTime.now().millisecondsSinceEpoch % 8999)}-$suffix';
  }

  void _adjustSellerBalanceLocalAndRemote(String sellerId, double delta) {
    if (delta == 0) return;
    final uIdx = _allUsers.indexWhere((u) => u.uid == sellerId);
    if (uIdx >= 0) {
      _allUsers[uIdx] = _allUsers[uIdx].copyWith(
        sellerBalance:
            (_allUsers[uIdx].sellerBalance + delta).clamp(0.0, 9999999.0),
      );
    }
    if (_currentUser?.uid == sellerId) {
      _currentUser = _currentUser!.copyWith(
        sellerBalance:
            (_currentUser!.sellerBalance + delta).clamp(0.0, 9999999.0),
      );
    }
    if (_firebaseReady) {
      unawaited(
        FirebaseFirestore.instance
            .collection('users')
            .doc(sellerId)
            .set({
              'sellerBalance': FieldValue.increment(delta),
            }, SetOptions(merge: true))
            .catchError((Object e) => _handleFirestoreError('seller balance', e)),
      );
    }
  }

  void _lockPayoutOrders(
    String payoutId,
    List<String> orderIds, {
    required String payoutStatus,
  }) {
    for (final soId in orderIds) {
      final i = _sellerOrders.indexWhere((x) => x.id == soId);
      if (i >= 0) {
        _sellerOrders[i] = _sellerOrders[i].copyWith(
          payoutId: payoutId,
          payoutStatus: payoutStatus,
        );
        if (_firebaseReady) {
          unawaited(
            FirebaseFirestore.instance
                .collection('seller_orders')
                .doc(soId)
                .set({'payoutId': payoutId, 'payoutStatus': payoutStatus}, SetOptions(merge: true))
                .catchError((Object e) => _handleFirestoreError('payout order lock', e)),
          );
        }
      }
    }
  }

  void _releasePayoutOrders(PayoutRequestModel current) {
    for (final soId in current.orderIds) {
      final sIdx = _sellerOrders.indexWhere((o) => o.id == soId);
      if (sIdx >= 0 && _sellerOrders[sIdx].payoutId == current.id) {
        _sellerOrders[sIdx] = _sellerOrders[sIdx].copyWith(
          clearPayoutId: true,
          payoutStatus: 'available',
        );
        if (_firebaseReady) {
          unawaited(
            FirebaseFirestore.instance
                .collection('seller_orders')
                .doc(soId)
                .set({'payoutId': null, 'payoutStatus': 'available'}, SetOptions(merge: true))
                .catchError((Object e) => _handleFirestoreError('payout order release', e)),
          );
        }
      }
    }
  }

  /// Creates weekly payout batches for all eligible sellers with verified bank
  /// details, no active hold, and unpaid Available orders (never double-paying).
  Future<int> runWeeklyPayouts() async {
    int created = 0;
    final sellers = _allUsers.where((u) => u.isSeller).toList();
    for (final seller in sellers) {
      if (!seller.bankVerified || seller.payoutsOnHold) continue;
      final eligibleOrders = _sellerOrders
          .where(
            (o) =>
                o.sellerId == seller.uid &&
                o.payoutStatus == 'available' &&
                o.payoutId == null,
          )
          .toList();
      final negAdjustments = _sellerOrders
          .where((o) => o.sellerId == seller.uid && o.adjustmentPaise < 0)
          .toList();
      if (eligibleOrders.isEmpty && seller.sellerBalance <= 0) continue;

      final ordersPaise = eligibleOrders.fold<int>(
        0,
        (s, o) => s + (o.sellerNetPaise > 0 ? o.sellerNetPaise : (o.sellerNetAmount * 100).round()),
      );
      final grossPoolPaise =
          ordersPaise > 0 ? ordersPaise : (seller.sellerBalance * 100).round();
      final adjPaise = negAdjustments.fold<int>(0, (s, o) => s + o.adjustmentPaise);
      final netPaise = (grossPoolPaise + adjPaise).clamp(0, grossPoolPaise);
      final absorbedAdjPaise = grossPoolPaise - netPaise;

      // Consume ONLY the negative adjustment amount absorbed by this run;
      // any leftover negative balance carries forward to next week's payout.
      var remainingToAbsorb = absorbedAdjPaise;
      for (final adj in negAdjustments) {
        if (remainingToAbsorb <= 0) break;
        final i = _sellerOrders.indexWhere((x) => x.id == adj.id);
        if (i < 0) continue;
        final availAdj = -_sellerOrders[i].adjustmentPaise;
        if (availAdj <= 0) continue;
        final take = availAdj < remainingToAbsorb ? availAdj : remainingToAbsorb;
        final nextAdjPaise = _sellerOrders[i].adjustmentPaise + take;
        remainingToAbsorb -= take;
        _sellerOrders[i] = _sellerOrders[i].copyWith(adjustmentPaise: nextAdjPaise);
        if (_firebaseReady) {
          unawaited(
            FirebaseFirestore.instance
                .collection('seller_orders')
                .doc(adj.id)
                .set({'adjustmentPaise': nextAdjPaise}, SetOptions(merge: true))
                .catchError((Object e) => _handleFirestoreError('seller adjustment', e)),
          );
        }
      }

      if (netPaise <= 0) {
        // Negative adjustments fully absorbed this week's eligible orders.
        if (eligibleOrders.isNotEmpty) {
          _lockPayoutOrders(
            'ADJ-SETTLED',
            eligibleOrders.map((o) => o.id).toList(),
            payoutStatus: 'paid',
          );
          _adjustSellerBalanceLocalAndRemote(seller.uid, -(ordersPaise / 100.0));
        }
        continue;
      }

      final payoutId = _nextPayoutId();
      final orderIds = eligibleOrders.map((o) => o.id).toList();
      final req = PayoutRequestModel(
        id: payoutId,
        sellerId: seller.uid,
        sellerName: seller.shopName.trim().isNotEmpty
            ? seller.shopName.trim()
            : seller.name,
        amount: netPaise / 100.0,
        upiOrBank: seller.hasBankDetails
            ? '${seller.bankHolderName} • ${seller.maskedBankAccount} (${seller.bankIfsc})'
            : seller.sellerUpiOrBank,
        status: PayoutStatus.pending,
        orderIds: orderIds,
        adjustmentPaise: -absorbedAdjPaise,
        createdAt: DateTime.now(),
      );
      _payoutRequests.insert(0, req);

      // Lock included orders as 'pending' until Admin confirms bank transfer
      // (markPayoutPaid flips them to 'paid'; reject/fail returns to 'available').
      _lockPayoutOrders(payoutId, orderIds, payoutStatus: 'pending');

      final deduct = (ordersPaise > 0 ? ordersPaise : netPaise) / 100.0;
      _adjustSellerBalanceLocalAndRemote(seller.uid, -deduct);
      if (_firebaseReady) {
        unawaited(
          FirebaseFirestore.instance
              .collection('payout_requests')
              .doc(req.id)
              .set(req.toMap())
              .catchError((Object e) => _handleFirestoreError('payout batch', e)),
        );
      }
      created++;
    }
    notifyListeners();
    return created;
  }

  Future<String?> requestSellerPayout({
    required double amount,
    required String upiOrBank,
  }) async {
    final user = _currentUser;
    if (user == null || !user.isApprovedSeller) {
      return 'Only approved sellers can request payouts.';
    }
    if (!user.bankVerified) {
      return 'Verify your bank details with Admin before requesting a payout.';
    }
    if (user.payoutsOnHold) {
      return user.payoutHoldReason.isNotEmpty
          ? 'Payouts are on hold: ${user.payoutHoldReason}'
          : 'Payouts are currently on hold by Admin.';
    }
    if (amount <= 0) return 'Enter a valid payout amount.';
    if (amount > user.sellerBalance) {
      return 'Amount exceeds your available balance (${formatPrice(user.sellerBalance)}).';
    }
    if (upiOrBank.trim().length < 5) {
      return 'Enter a valid UPI ID or bank account detail.';
    }

    final reqId = _nextPayoutId();
    final unpaidAvailable = _sellerOrders
        .where(
          (o) =>
              o.sellerId == user.uid &&
              o.payoutStatus == 'available' &&
              o.payoutId == null,
        )
        .toList();
    final orderIds = unpaidAvailable.map((o) => o.id).toList();
    final req = PayoutRequestModel(
      id: reqId,
      sellerId: user.uid,
      sellerName:
          user.shopName.trim().isNotEmpty ? user.shopName.trim() : user.name,
      amount: amount,
      upiOrBank: user.hasBankDetails
          ? '${user.bankHolderName} • ${user.maskedBankAccount} (${user.bankIfsc})'
          : upiOrBank.trim(),
      status: PayoutStatus.pending,
      orderIds: orderIds,
      createdAt: DateTime.now(),
    );
    _payoutRequests.insert(0, req);

    // Lock included orders so weekly payout batches cannot double-pay them.
    _lockPayoutOrders(reqId, orderIds, payoutStatus: 'pending');

    await updateUserProfile(
      user.copyWith(
        sellerBalance:
            double.parse((user.sellerBalance - amount).clamp(0.0, 9999999.0).toStringAsFixed(2)),
        sellerUpiOrBank: upiOrBank.trim(),
      ),
    );
    if (_firebaseReady) {
      await FirebaseFirestore.instance
          .collection('payout_requests')
          .doc(req.id)
          .set(req.toMap())
          .catchError((Object e) => _handleFirestoreError('payout request', e));
    }
    _sendRemotePush(
      topic: PushNotificationService.topicAdmin,
      title: 'Payout Request • ${formatPrice(req.amount)}',
      body: '${req.sellerName} requested a payout to ${req.upiOrBank}.',
      data: {'type': 'payout_requested', 'requestId': req.id},
    );
    notifyListeners();
    return null;
  }

  Future<void> markPayoutPaid(
    String requestId, {
    String bankReference = '',
    String note = '',
  }) async {
    final idx = _payoutRequests.indexWhere((r) => r.id == requestId);
    if (idx < 0) return;
    final current = _payoutRequests[idx];
    if (current.status != PayoutStatus.pending &&
        current.status != PayoutStatus.failed) {
      return;
    }
    final updated = current.copyWith(
      status: PayoutStatus.paid,
      bankReference: bankReference.trim(),
      failureReason: '',
      adminNote: note.trim(),
      paidAt: DateTime.now(),
    );
    _payoutRequests[idx] = updated;
    _lockPayoutOrders(requestId, current.orderIds, payoutStatus: 'paid');
    if (_firebaseReady) {
      await FirebaseFirestore.instance
          .collection('payout_requests')
          .doc(requestId)
          .set(updated.toMap(), SetOptions(merge: true))
          .catchError((Object e) => _handleFirestoreError('payout paid status', e));
    }
    _sendRemotePush(
      topic: PushNotificationService.userTopic(current.sellerId),
      title: 'Payout Sent • ${formatPrice(current.amount)}',
      body: bankReference.trim().isNotEmpty
          ? 'Sent to ${current.upiOrBank} • Ref: ${bankReference.trim()}'
          : (note.trim().isNotEmpty
              ? 'Paid to ${current.upiOrBank}. Note: ${note.trim()}'
              : 'Your payout has been sent to ${current.upiOrBank}.'),
      data: {'type': 'payout_paid', 'requestId': requestId},
    );
    notifyListeners();
  }

  /// Marks a payout failed and puts the amount back into seller's Available balance.
  Future<void> markPayoutFailed(String requestId, {String reason = ''}) async {
    final idx = _payoutRequests.indexWhere((r) => r.id == requestId);
    if (idx < 0) return;
    final current = _payoutRequests[idx];
    if (current.status != PayoutStatus.pending) return;
    final cleanReason = reason.trim().isNotEmpty
        ? reason.trim()
        : 'Bank transfer failed — returned to Available';
    final updated = current.copyWith(
      status: PayoutStatus.failed,
      failureReason: cleanReason,
    );
    _payoutRequests[idx] = updated;

    // Release payoutId on included orders so they can be retried cleanly
    _releasePayoutOrders(current);
    _adjustSellerBalanceLocalAndRemote(current.sellerId, current.amount);
    if (_firebaseReady) {
      await FirebaseFirestore.instance
          .collection('payout_requests')
          .doc(requestId)
          .set(updated.toMap(), SetOptions(merge: true))
          .catchError((Object e) => _handleFirestoreError('payout failed status', e));
    }
    _sendRemotePush(
      topic: PushNotificationService.userTopic(current.sellerId),
      title: 'Payout Failed • ${formatPrice(current.amount)}',
      body: '$cleanReason. Amount is back in Available balance.',
      data: {'type': 'payout_failed', 'requestId': requestId},
    );
    notifyListeners();
  }

  Future<void> retryFailedPayout(String requestId, {String bankReference = ''}) async {
    final idx = _payoutRequests.indexWhere((r) => r.id == requestId);
    if (idx < 0) return;
    final current = _payoutRequests[idx];
    if (current.status != PayoutStatus.failed) return;
    _adjustSellerBalanceLocalAndRemote(current.sellerId, -current.amount);
    _lockPayoutOrders(requestId, current.orderIds, payoutStatus: 'paid');
    await markPayoutPaid(
      requestId,
      bankReference: bankReference,
      note: 'Retried successfully',
    );
  }

  Future<void> rejectPayoutRequest(String requestId, {String note = ''}) async {
    final idx = _payoutRequests.indexWhere((r) => r.id == requestId);
    if (idx < 0) return;
    final current = _payoutRequests[idx];
    if (current.status != PayoutStatus.pending) return;
    final updated = current.copyWith(
      status: PayoutStatus.rejected,
      adminNote: note.trim(),
    );
    _payoutRequests[idx] = updated;
    _releasePayoutOrders(current);
    _adjustSellerBalanceLocalAndRemote(current.sellerId, current.amount);
    if (_firebaseReady) {
      await FirebaseFirestore.instance
          .collection('payout_requests')
          .doc(requestId)
          .set(updated.toMap(), SetOptions(merge: true))
          .catchError((Object e) => _handleFirestoreError('payout rejection', e));
    }
    _sendRemotePush(
      topic: PushNotificationService.userTopic(current.sellerId),
      title: 'Payout Request Rejected',
      body: note.trim().isNotEmpty
          ? '${formatPrice(current.amount)} returned to balance. Note: ${note.trim()}'
          : '${formatPrice(current.amount)} has been returned to your seller balance.',
      data: {'type': 'payout_rejected', 'requestId': requestId},
    );
    notifyListeners();
  }

  /// Clears all existing products and seeds 3 approved Indian sellers with
  /// native INR products (plus 1 pending product ready for Admin Approve/Reject testing).
  Future<void> replaceWithSampleSellersAndProducts() async {
    final now = DateTime.now();
    final sellers = [
      const AppUser(
        uid: 'seller-kinetix',
        name: 'Aarav Mehta',
        email: 'kinetix@snapmart.in',
        phone: '+91 98201 11001',
        role: AppRole.seller,
        shopName: 'Kinetix Electronics',
        sellerStatus: SellerApprovalStatus.approved,
        sellerPickupAddress: 'Andheri East, Mumbai 400069',
        sellerUpiOrBank: 'kinetix@okaxis',
        sellerGst: '27AABCK1234F1Z5',
      ),
      const AppUser(
        uid: 'seller-northline',
        name: 'Diya Kapoor',
        email: 'northline@snapmart.in',
        phone: '+91 98111 22002',
        role: AppRole.seller,
        shopName: 'Northline Apparel',
        sellerStatus: SellerApprovalStatus.approved,
        sellerPickupAddress: 'MG Road, Bengaluru 560001',
        sellerUpiOrBank: 'northline@okhdfcbank',
        sellerGst: '29AABCN5678G1Z2',
      ),
      const AppUser(
        uid: 'seller-botanica',
        name: 'Kabir Sharma',
        email: 'botanica@snapmart.in',
        phone: '+91 98765 33003',
        role: AppRole.seller,
        shopName: 'Botanica India',
        sellerStatus: SellerApprovalStatus.approved,
        sellerPickupAddress: 'Connaught Place, New Delhi 110001',
        sellerUpiOrBank: 'botanica@ybl',
        sellerGst: '07AABCB9012H1Z8',
      ),
    ];

    final seededProducts = [
      // Kinetix Electronics (3 approved + 1 pending)
      Product(
        id: 'mp-kinetix-1',
        name: 'Pulse Pro ANC Wireless Headphones',
        brand: 'Kinetix',
        category: 'Tech & Gaming',
        description:
            'Hybrid active noise cancellation with 45-hour battery, spatial audio & fast USB-C charging.',
        price: 6999,
        originalPrice: 9999,
        imageUrl:
            'https://images.unsplash.com/photo-1505740420928-5e560c06d30e?auto=format&fit=crop&w=900&q=80',
        variants: const ['Midnight Black', 'Silver'],
        stock: 28,
        rating: 4.8,
        reviewCount: 42,
        deliveryTag: 'Same Day',
        tags: const ['headphones', 'wireless', 'anc', 'audio'],
        isFeatured: true,
        sellerId: 'seller-kinetix',
        sellerName: 'Kinetix Electronics',
        approvalStatus: ProductApprovalStatus.approved,
        createdAt: now.subtract(const Duration(minutes: 10)),
      ),
      Product(
        id: 'mp-kinetix-2',
        name: 'HyperKey 75% Mechanical Keyboard',
        brand: 'Kinetix',
        category: 'Tech & Gaming',
        description:
            'Hot-swappable tactile switches, wireless Bluetooth 5.3 + 2.4GHz, anodized aluminum frame.',
        price: 4999,
        originalPrice: 6499,
        imageUrl:
            'https://images.unsplash.com/photo-1587829741301-dc798b83add3?auto=format&fit=crop&w=900&q=80',
        variants: const ['Graphite', 'Ivory'],
        stock: 19,
        rating: 4.7,
        reviewCount: 31,
        deliveryTag: 'Express 1-Day',
        tags: const ['keyboard', 'mechanical', 'gaming'],
        isFeatured: true,
        sellerId: 'seller-kinetix',
        sellerName: 'Kinetix Electronics',
        approvalStatus: ProductApprovalStatus.approved,
        createdAt: now.subtract(const Duration(minutes: 20)),
      ),
      Product(
        id: 'mp-kinetix-3',
        name: 'Chrono AMOLED Smart Watch',
        brand: 'Kinetix',
        category: 'Tech & Gaming',
        description:
            '1.43-inch AMOLED always-on display, Bluetooth calling, SpO2 & 10-day battery life.',
        price: 3499,
        originalPrice: 4999,
        imageUrl:
            'https://images.unsplash.com/photo-1523275335684-37898b6baf30?auto=format&fit=crop&w=900&q=80',
        variants: const ['Obsidian', 'Titanium'],
        stock: 35,
        rating: 4.6,
        reviewCount: 54,
        deliveryTag: '15 mins',
        tags: const ['watch', 'smartwatch', 'fitness'],
        isFeatured: true,
        sellerId: 'seller-kinetix',
        sellerName: 'Kinetix Electronics',
        approvalStatus: ProductApprovalStatus.approved,
        createdAt: now.subtract(const Duration(minutes: 30)),
      ),
      Product(
        id: 'mp-kinetix-pending',
        name: 'Studio Beam 4K Smart Projector',
        brand: 'Kinetix',
        category: 'Tech & Gaming',
        description:
            'Compact home-cinema projector with auto keystone, HDR10 & built-in Dolby speakers. Submitted for admin approval.',
        price: 18999,
        originalPrice: 24999,
        imageUrl:
            'https://images.unsplash.com/photo-1517694712202-14dd9538aa97?auto=format&fit=crop&w=900&q=80',
        variants: const ['Matte White'],
        stock: 12,
        rating: 4.9,
        reviewCount: 0,
        deliveryTag: '2-Day',
        tags: const ['projector', '4k', 'home cinema'],
        sellerId: 'seller-kinetix',
        sellerName: 'Kinetix Electronics',
        approvalStatus: ProductApprovalStatus.pending,
        createdAt: now.subtract(const Duration(minutes: 2)),
      ),
      // Northline Apparel (3 approved)
      Product(
        id: 'mp-northline-1',
        name: 'Classic Heavyweight Cotton Hoodie',
        brand: 'Northline',
        category: 'Fashion',
        description:
            '380 GSM brushed organic fleece hoodie with relaxed drop-shoulder fit tailored for Indian winters.',
        price: 1899,
        originalPrice: 2799,
        imageUrl:
            'https://images.unsplash.com/photo-1556821840-3a63f95609a7?auto=format&fit=crop&w=900&q=80',
        variants: const ['Charcoal M', 'Charcoal L', 'Sage M'],
        stock: 40,
        rating: 4.7,
        reviewCount: 29,
        deliveryTag: 'Same Day',
        tags: const ['hoodie', 'cotton', 'fashion'],
        isFeatured: true,
        sellerId: 'seller-northline',
        sellerName: 'Northline Apparel',
        approvalStatus: ProductApprovalStatus.approved,
        createdAt: now.subtract(const Duration(minutes: 40)),
      ),
      Product(
        id: 'mp-northline-2',
        name: 'Urban Runner Knit Sneakers',
        brand: 'Northline',
        category: 'Fashion',
        description:
            'Breathable knit upper with memory-foam insole and ultra-light EVA shock-absorbing sole.',
        price: 2999,
        originalPrice: 4499,
        imageUrl:
            'https://images.unsplash.com/photo-1542291026-7eec264c27ff?auto=format&fit=crop&w=900&q=80',
        variants: const ['Crimson 8', 'Crimson 9', 'White 9'],
        stock: 22,
        rating: 4.8,
        reviewCount: 64,
        deliveryTag: 'Express 1-Day',
        tags: const ['shoes', 'sneakers', 'running'],
        sellerId: 'seller-northline',
        sellerName: 'Northline Apparel',
        approvalStatus: ProductApprovalStatus.approved,
        createdAt: now.subtract(const Duration(minutes: 50)),
      ),
      Product(
        id: 'mp-northline-3',
        name: 'Minimalist Leather Everyday Tote',
        brand: 'Northline',
        category: 'Fashion',
        description:
            'Padded 15-inch laptop sleeve, water-resistant lining & brass hardware for daily commute.',
        price: 2499,
        originalPrice: 3499,
        imageUrl:
            'https://images.unsplash.com/photo-1548036328-c9fa89d128fa?auto=format&fit=crop&w=900&q=80',
        variants: const ['Tan', 'Black'],
        stock: 16,
        rating: 4.6,
        reviewCount: 18,
        deliveryTag: '2-Day',
        tags: const ['bag', 'tote', 'leather'],
        sellerId: 'seller-northline',
        sellerName: 'Northline Apparel',
        approvalStatus: ProductApprovalStatus.approved,
        createdAt: now.subtract(const Duration(minutes: 60)),
      ),
      // Botanica India (3 approved)
      Product(
        id: 'mp-botanica-1',
        name: 'Himalayan Saffron & Vitamin C Serum',
        brand: 'Botanica',
        category: 'Beauty & Care',
        description:
            'Dermatologist-tested brightening serum with 15% Vitamin C, Kashmir saffron & hyaluronic acid.',
        price: 799,
        originalPrice: 1299,
        imageUrl:
            'https://images.unsplash.com/photo-1620916566398-39f1143ab7be?auto=format&fit=crop&w=900&q=80',
        variants: const ['30 ml', '50 ml'],
        stock: 60,
        rating: 4.9,
        reviewCount: 91,
        deliveryTag: '15 mins',
        tags: const ['skincare', 'serum', 'vitamin c'],
        isFeatured: true,
        sellerId: 'seller-botanica',
        sellerName: 'Botanica India',
        approvalStatus: ProductApprovalStatus.approved,
        createdAt: now.subtract(const Duration(minutes: 70)),
      ),
      Product(
        id: 'mp-botanica-2',
        name: 'Raw Forest Multiflora Honey',
        brand: 'Botanica',
        category: 'Organic & Grocery',
        description:
            'Unprocessed cold-extracted wild honey sourced sustainably from Uttarakhand apiaries.',
        price: 499,
        originalPrice: 699,
        imageUrl:
            'https://images.unsplash.com/photo-1587049352846-4a222e784d38?auto=format&fit=crop&w=900&q=80',
        variants: const ['500 g', '1 kg'],
        stock: 50,
        rating: 4.8,
        reviewCount: 73,
        deliveryTag: '15 mins',
        tags: const ['honey', 'organic', 'grocery'],
        sellerId: 'seller-botanica',
        sellerName: 'Botanica India',
        approvalStatus: ProductApprovalStatus.approved,
        createdAt: now.subtract(const Duration(minutes: 80)),
      ),
      Product(
        id: 'mp-botanica-3',
        name: 'Cedarwood & Amber Soy Candle',
        brand: 'Botanica',
        category: 'Home & Living',
        description:
            'Hand-poured 100% natural soy wax candle with 50-hour clean burn and wooden crackling wick.',
        price: 649,
        originalPrice: 999,
        imageUrl:
            'https://images.unsplash.com/photo-1603006905003-be475563bc59?auto=format&fit=crop&w=900&q=80',
        variants: const ['Cedarwood', 'Lavender'],
        stock: 32,
        rating: 4.7,
        reviewCount: 25,
        deliveryTag: 'Same Day',
        tags: const ['candle', 'home', 'decor'],
        sellerId: 'seller-botanica',
        sellerName: 'Botanica India',
        approvalStatus: ProductApprovalStatus.approved,
        createdAt: now.subtract(const Duration(minutes: 90)),
      ),
    ];

    if (_firebaseReady) {
      final db = FirebaseFirestore.instance;
      // Remove all existing products first
      final oldSnap = await db.collection('products').get();
      final delBatch = db.batch();
      for (final d in oldSnap.docs) {
        delBatch.delete(d.reference);
      }
      await delBatch.commit();

      // Seed 3 seller profiles + 10 seller-owned products (9 approved, 1 pending)
      final seedBatch = db.batch();
      for (final s in sellers) {
        seedBatch.set(db.collection('users').doc(s.uid), {
          ...s.toMap(),
          'createdAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
      for (final p in seededProducts) {
        seedBatch.set(db.collection('products').doc(p.id), p.toMap());
      }
      seedBatch.set(db.collection('app_config').doc('store'), {
        'currencyUnit': 'INR',
        'defaultCommissionRate': _defaultCommissionRate,
      }, SetOptions(merge: true));
      await seedBatch.commit();
    }

    // Update local state
    for (final s in sellers) {
      final idx = _allUsers.indexWhere((u) => u.uid == s.uid);
      if (idx >= 0) {
        _allUsers[idx] = s;
      } else {
        _allUsers.add(s);
      }
    }
    _products = List<Product>.from(seededProducts);
    _rebuildProductIndex();
    _cart.clear();
    _wishlistIds.clear();
    _persistCart();
    _persistWishlist();
    notifyListeners();
  }

  void _persistCart() {
    final uid = _currentUser?.uid;
    if (uid == null || uid.isEmpty) return;
    _prefs?.setString(
      _cartKeyFor(uid),
      jsonEncode(_cart.map((c) => c.toMap()).toList()),
    );
  }

  @override
  void dispose() {
    _bannerTimer?.cancel();
    _cartPopupTimer?.cancel();
    for (final timer in _liveTrackingTimers.values) {
      timer.cancel();
    }
    _liveTrackingTimers.clear();
    _productsSub?.cancel();
    _ordersSub?.cancel();
    _reviewsSub?.cancel();
    _promosSub?.cancel();
    _bannersSub?.cancel();
    _ticketsSub?.cancel();
    _chatsSub?.cancel();
    _usersSub?.cancel();
    _selfUserSub?.cancel();
    _sellerOrdersSub?.cancel();
    _payoutsSub?.cancel();
    _storeConfigSub?.cancel();
    super.dispose();
  }
}

class AddedToCartPopupData {
  const AddedToCartPopupData({
    required this.id,
    required this.product,
    required this.variant,
    required this.quantity,
    required this.totalCartCount,
  });

  final String id;
  final Product product;
  final String variant;
  final int quantity;
  final int totalCartCount;
}
