import 'package:flutter/foundation.dart';

enum AppRole { user, seller, admin }

enum SellerApprovalStatus { pending, approved, rejected }

enum ProductApprovalStatus { pending, approved, rejected }

enum PayoutStatus { pending, paid, failed, rejected }

enum OrderStatus {
  placed,
  packed,
  shipped,
  outForDelivery,
  delivered,
  completed,
  returnRequested,
  returned,
  refunded,
}

extension OrderStatusX on OrderStatus {
  String get label {
    switch (this) {
      case OrderStatus.placed:
        return 'Order Placed';
      case OrderStatus.packed:
        return 'Packed';
      case OrderStatus.shipped:
        return 'Shipped';
      case OrderStatus.outForDelivery:
        return 'Out for Delivery';
      case OrderStatus.delivered:
        return 'Delivered';
      case OrderStatus.completed:
        return 'Completed';
      case OrderStatus.returnRequested:
        return 'Return Requested';
      case OrderStatus.returned:
        return 'Returned';
      case OrderStatus.refunded:
        return 'Refunded';
    }
  }

  int get trackingStepIndex {
    switch (this) {
      case OrderStatus.placed:
        return 0;
      case OrderStatus.packed:
        return 1;
      case OrderStatus.shipped:
        return 2;
      case OrderStatus.outForDelivery:
        return 3;
      case OrderStatus.delivered:
      case OrderStatus.completed:
      case OrderStatus.returnRequested:
      case OrderStatus.returned:
      case OrderStatus.refunded:
        return 4;
    }
  }
}

enum ReturnType { returnItem, exchange, refund }

enum WalletTxType { credit, debit }

@immutable
class WalletTransaction {
  const WalletTransaction({
    required this.id,
    required this.type,
    required this.amount,
    required this.title,
    required this.createdAt,
    this.orderId,
  });

  final String id;
  final WalletTxType type;
  final double amount;
  final String title;
  final DateTime createdAt;
  final String? orderId;

  bool get isCredit => type == WalletTxType.credit;

  Map<String, dynamic> toMap() => {
        'id': id,
        'type': type.name,
        'amount': amount,
        'title': title,
        'createdAt': createdAt.toIso8601String(),
        'orderId': orderId,
      };

  factory WalletTransaction.fromMap(Map<String, dynamic> map) {
    final t = (map['type'] ?? 'credit').toString();
    return WalletTransaction(
      id: (map['id'] ?? '').toString(),
      type: t == 'debit' ? WalletTxType.debit : WalletTxType.credit,
      amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
      title: (map['title'] ?? '').toString(),
      createdAt:
          DateTime.tryParse((map['createdAt'] ?? '').toString()) ??
          DateTime.now(),
      orderId: map['orderId'] as String?,
    );
  }
}

extension ReturnTypeX on ReturnType {
  String get label {
    switch (this) {
      case ReturnType.returnItem:
        return 'Return & Refund';
      case ReturnType.exchange:
        return 'Instant Exchange';
      case ReturnType.refund:
        return 'Quick Refund';
    }
  }
}

@immutable
class ShippingAddress {
  const ShippingAddress({
    required this.id,
    required this.label,
    required this.fullName,
    required this.phone,
    required this.street,
    required this.city,
    required this.zipCode,
    this.isDefault = false,
  });

  final String id;
  final String label;
  final String fullName;
  final String phone;
  final String street;
  final String city;
  final String zipCode;
  final bool isDefault;

  String get formatted => '$street, $city $zipCode';

  ShippingAddress copyWith({
    String? id,
    String? label,
    String? fullName,
    String? phone,
    String? street,
    String? city,
    String? zipCode,
    bool? isDefault,
  }) {
    return ShippingAddress(
      id: id ?? this.id,
      label: label ?? this.label,
      fullName: fullName ?? this.fullName,
      phone: phone ?? this.phone,
      street: street ?? this.street,
      city: city ?? this.city,
      zipCode: zipCode ?? this.zipCode,
      isDefault: isDefault ?? this.isDefault,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'label': label,
        'fullName': fullName,
        'phone': phone,
        'street': street,
        'city': city,
        'zipCode': zipCode,
        'isDefault': isDefault,
      };

  factory ShippingAddress.fromMap(Map<String, dynamic> map) {
    return ShippingAddress(
      id: (map['id'] ?? '').toString(),
      label: (map['label'] ?? 'Home').toString(),
      fullName: (map['fullName'] ?? '').toString(),
      phone: (map['phone'] ?? '').toString(),
      street: (map['street'] ?? '').toString(),
      city: (map['city'] ?? '').toString(),
      zipCode: (map['zipCode'] ?? '').toString(),
      isDefault: map['isDefault'] == true,
    );
  }
}

@immutable
class AppUser {
  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    this.phone = '',
    this.photoUrl = '',
    this.addresses = const [],
    this.pushOrderUpdates = true,
    this.promoAlerts = true,
    this.emailReceipts = true,
    this.twoFactorEnabled = false,
    this.currency = 'INR',
    this.isGoogleAccount = false,
    this.bio = '',
    this.isDisabled = false,
    this.rewardPoints = 0,
    this.restockAlertIds = const [],
    this.walletBalance = 0.0,
    this.walletTransactions = const [],
    this.shopName = '',
    this.sellerStatus = SellerApprovalStatus.pending,
    this.sellerRejectionReason = '',
    this.sellerGst = '',
    this.sellerUpiOrBank = '',
    this.sellerPickupAddress = '',
    this.sellerBalance = 0.0,
    this.sellerPendingBalance = 0.0,
    this.sellerTotalEarned = 0.0,
    this.bankHolderName = '',
    this.bankAccountNumber = '',
    this.bankIfsc = '',
    this.bankVerified = false,
    this.payoutsOnHold = false,
    this.payoutHoldReason = '',
  });

  final String uid;
  final String name;
  final String email;
  final AppRole role;
  final String phone;
  final String photoUrl;
  final List<ShippingAddress> addresses;
  final bool pushOrderUpdates;
  final bool promoAlerts;
  final bool emailReceipts;
  final bool twoFactorEnabled;
  final String currency;
  final bool isGoogleAccount;
  final String bio;
  final bool isDisabled;
  final int rewardPoints;
  final List<String> restockAlertIds;
  final double walletBalance;
  final List<WalletTransaction> walletTransactions;
  final String shopName;
  final SellerApprovalStatus sellerStatus;
  final String sellerRejectionReason;
  final String sellerGst;
  final String sellerUpiOrBank;
  final String sellerPickupAddress;
  final double sellerBalance;
  final double sellerPendingBalance;
  final double sellerTotalEarned;
  final String bankHolderName;
  final String bankAccountNumber;
  final String bankIfsc;
  final bool bankVerified;
  final bool payoutsOnHold;
  final String payoutHoldReason;

  bool get isAdmin => role == AppRole.admin;
  bool get isSeller => role == AppRole.seller;
  bool get isApprovedSeller =>
      isSeller && sellerStatus == SellerApprovalStatus.approved;
  bool get hasBankDetails =>
      bankHolderName.trim().isNotEmpty &&
      bankAccountNumber.trim().length >= 4 &&
      bankIfsc.trim().isNotEmpty;
  String get maskedBankAccount {
    final clean = bankAccountNumber.replaceAll(RegExp(r'\s+'), '');
    if (clean.length < 4) return clean.isEmpty ? 'Not added' : clean;
    return '•••• ${clean.substring(clean.length - 4)}';
  }

  AppUser copyWith({
    String? uid,
    String? name,
    String? email,
    AppRole? role,
    String? phone,
    String? photoUrl,
    List<ShippingAddress>? addresses,
    bool? pushOrderUpdates,
    bool? promoAlerts,
    bool? emailReceipts,
    bool? twoFactorEnabled,
    String? currency,
    bool? isGoogleAccount,
    String? bio,
    bool? isDisabled,
    int? rewardPoints,
    List<String>? restockAlertIds,
    double? walletBalance,
    List<WalletTransaction>? walletTransactions,
    String? shopName,
    SellerApprovalStatus? sellerStatus,
    String? sellerRejectionReason,
    String? sellerGst,
    String? sellerUpiOrBank,
    String? sellerPickupAddress,
    double? sellerBalance,
    double? sellerPendingBalance,
    double? sellerTotalEarned,
    String? bankHolderName,
    String? bankAccountNumber,
    String? bankIfsc,
    bool? bankVerified,
    bool? payoutsOnHold,
    String? payoutHoldReason,
  }) {
    return AppUser(
      uid: uid ?? this.uid,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      phone: phone ?? this.phone,
      photoUrl: photoUrl ?? this.photoUrl,
      addresses: addresses ?? this.addresses,
      pushOrderUpdates: pushOrderUpdates ?? this.pushOrderUpdates,
      promoAlerts: promoAlerts ?? this.promoAlerts,
      emailReceipts: emailReceipts ?? this.emailReceipts,
      twoFactorEnabled: twoFactorEnabled ?? this.twoFactorEnabled,
      currency: currency ?? this.currency,
      isGoogleAccount: isGoogleAccount ?? this.isGoogleAccount,
      bio: bio ?? this.bio,
      isDisabled: isDisabled ?? this.isDisabled,
      rewardPoints: rewardPoints ?? this.rewardPoints,
      restockAlertIds: restockAlertIds ?? this.restockAlertIds,
      walletBalance: walletBalance ?? this.walletBalance,
      walletTransactions: walletTransactions ?? this.walletTransactions,
      shopName: shopName ?? this.shopName,
      sellerStatus: sellerStatus ?? this.sellerStatus,
      sellerRejectionReason:
          sellerRejectionReason ?? this.sellerRejectionReason,
      sellerGst: sellerGst ?? this.sellerGst,
      sellerUpiOrBank: sellerUpiOrBank ?? this.sellerUpiOrBank,
      sellerPickupAddress: sellerPickupAddress ?? this.sellerPickupAddress,
      sellerBalance: sellerBalance ?? this.sellerBalance,
      sellerPendingBalance: sellerPendingBalance ?? this.sellerPendingBalance,
      sellerTotalEarned: sellerTotalEarned ?? this.sellerTotalEarned,
      bankHolderName: bankHolderName ?? this.bankHolderName,
      bankAccountNumber: bankAccountNumber ?? this.bankAccountNumber,
      bankIfsc: bankIfsc ?? this.bankIfsc,
      bankVerified: bankVerified ?? this.bankVerified,
      payoutsOnHold: payoutsOnHold ?? this.payoutsOnHold,
      payoutHoldReason: payoutHoldReason ?? this.payoutHoldReason,
    );
  }

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'name': name,
        'email': email,
        'role': role.name,
        'phone': phone,
        'photoUrl': photoUrl,
        'addresses': addresses.map((a) => a.toMap()).toList(),
        'pushOrderUpdates': pushOrderUpdates,
        'promoAlerts': promoAlerts,
        'emailReceipts': emailReceipts,
        'twoFactorEnabled': twoFactorEnabled,
        'currency': currency,
        'isGoogleAccount': isGoogleAccount,
        'bio': bio,
        'isDisabled': isDisabled,
        'rewardPoints': rewardPoints,
        'restockAlertIds': restockAlertIds,
        'walletBalance': walletBalance,
        'walletTransactions':
            walletTransactions.map((t) => t.toMap()).toList(),
        'shopName': shopName,
        'sellerStatus': sellerStatus.name,
        'sellerRejectionReason': sellerRejectionReason,
        'sellerGst': sellerGst,
        'sellerUpiOrBank': sellerUpiOrBank,
        'sellerPickupAddress': sellerPickupAddress,
        'sellerBalance': sellerBalance,
        'sellerPendingBalance': sellerPendingBalance,
        'sellerTotalEarned': sellerTotalEarned,
        'bankHolderName': bankHolderName,
        'bankAccountNumber': bankAccountNumber,
        'bankIfsc': bankIfsc,
        'bankVerified': bankVerified,
        'payoutsOnHold': payoutsOnHold,
        'payoutHoldReason': payoutHoldReason,
      };

  factory AppUser.fromMap(Map<String, dynamic> map) {
    final roleStr = (map['role'] ?? 'user').toString();
    final role = AppRole.values.firstWhere(
      (e) => e.name == roleStr,
      orElse: () => AppRole.user,
    );
    final sellerStatusStr = (map['sellerStatus'] ?? 'pending').toString();
    final sellerStatus = SellerApprovalStatus.values.firstWhere(
      (e) => e.name == sellerStatusStr,
      orElse: () => SellerApprovalStatus.pending,
    );
    return AppUser(
      uid: (map['uid'] ?? '').toString(),
      name: (map['name'] ?? 'Shopper').toString(),
      email: (map['email'] ?? '').toString(),
      role: role,
      phone: (map['phone'] ?? '').toString(),
      photoUrl: (map['photoUrl'] ?? '').toString(),
      addresses: (map['addresses'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(ShippingAddress.fromMap)
          .toList(),
      pushOrderUpdates: map['pushOrderUpdates'] ?? true,
      promoAlerts: map['promoAlerts'] ?? true,
      emailReceipts: map['emailReceipts'] ?? true,
      twoFactorEnabled: map['twoFactorEnabled'] ?? false,
      currency: (map['currency'] ?? 'INR').toString(),
      isGoogleAccount: map['isGoogleAccount'] == true,
      bio: (map['bio'] ?? '').toString(),
      isDisabled: map['isDisabled'] == true,
      rewardPoints: (map['rewardPoints'] as num?)?.toInt() ?? 0,
      restockAlertIds: (map['restockAlertIds'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      walletBalance: (map['walletBalance'] as num?)?.toDouble() ?? 0.0,
      walletTransactions: (map['walletTransactions'] as List<dynamic>? ?? const [])
          .whereType<Map>()
          .map((e) => WalletTransaction.fromMap(Map<String, dynamic>.from(e)))
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
      shopName: (map['shopName'] ?? '').toString(),
      sellerStatus: sellerStatus,
      sellerRejectionReason: (map['sellerRejectionReason'] ?? '').toString(),
      sellerGst: (map['sellerGst'] ?? '').toString(),
      sellerUpiOrBank: (map['sellerUpiOrBank'] ?? '').toString(),
      sellerPickupAddress: (map['sellerPickupAddress'] ?? '').toString(),
      sellerBalance: (map['sellerBalance'] as num?)?.toDouble() ?? 0.0,
      sellerPendingBalance:
          (map['sellerPendingBalance'] as num?)?.toDouble() ?? 0.0,
      sellerTotalEarned: (map['sellerTotalEarned'] as num?)?.toDouble() ?? 0.0,
      bankHolderName: (map['bankHolderName'] ?? '').toString(),
      bankAccountNumber: (map['bankAccountNumber'] ?? '').toString(),
      bankIfsc: (map['bankIfsc'] ?? '').toString(),
      bankVerified: map['bankVerified'] == true,
      payoutsOnHold: map['payoutsOnHold'] == true,
      payoutHoldReason: (map['payoutHoldReason'] ?? '').toString(),
    );
  }
}

@immutable
class Product {
  const Product({
    required this.id,
    required this.name,
    required this.brand,
    required this.category,
    required this.description,
    required this.price,
    this.originalPrice,
    required this.imageUrl,
    this.galleryUrls = const [],
    this.localImageBase64,
    this.variants = const ['Standard'],
    this.variantImages = const {},
    this.stock = 20,
    this.rating = 4.7,
    this.reviewCount = 24,
    this.deliveryTag = '15 mins',
    this.tags = const [],
    this.isFeatured = false,
    required this.createdAt,
    this.sellerId = '',
    this.sellerName = '',
    this.approvalStatus = ProductApprovalStatus.approved,
    this.rejectionReason = '',
  });

  final String id;
  final String name;
  final String brand;
  final String category;
  final String description;
  final double price;
  final double? originalPrice;
  final String imageUrl;
  final List<String> galleryUrls;
  final String? localImageBase64;
  final List<String> variants;
  /// Optional photo per variant (variant label -> http URL or data:image/...;base64,...).
  final Map<String, String> variantImages;
  final int stock;
  final double rating;
  final int reviewCount;
  final String deliveryTag;
  final List<String> tags;
  final bool isFeatured;
  final DateTime createdAt;
  final String sellerId;
  final String sellerName;
  final ProductApprovalStatus approvalStatus;
  final String rejectionReason;

  bool get isApproved => approvalStatus == ProductApprovalStatus.approved;

  String? imageForVariant(String variant) {
    final target = variant.trim().toLowerCase();
    if (target.isEmpty || variantImages.isEmpty) return null;
    for (final entry in variantImages.entries) {
      if (entry.key.trim().toLowerCase() == target &&
          entry.value.trim().isNotEmpty) {
        return entry.value.trim();
      }
    }
    return null;
  }

  List<String> get allGalleryUrls {
    final seen = <String>{};
    final out = <String>[];
    final localCover = (localImageBase64 != null && localImageBase64!.trim().isNotEmpty)
        ? 'data:image/jpeg;base64,${localImageBase64!.trim()}'
        : '';
    for (final u in [if (localCover.isNotEmpty) localCover, imageUrl, ...galleryUrls]) {
      final trimmed = u.trim();
      if (trimmed.isNotEmpty && seen.add(trimmed)) {
        out.add(trimmed);
      }
    }
    return out;
  }

  int get discountPercent {
    if (originalPrice == null || originalPrice! <= price) return 0;
    return (((originalPrice! - price) / originalPrice!) * 100).round();
  }

  Product copyWith({
    String? id,
    String? name,
    String? brand,
    String? category,
    String? description,
    double? price,
    double? originalPrice,
    String? imageUrl,
    List<String>? galleryUrls,
    String? localImageBase64,
    List<String>? variants,
    Map<String, String>? variantImages,
    int? stock,
    double? rating,
    int? reviewCount,
    String? deliveryTag,
    List<String>? tags,
    bool? isFeatured,
    DateTime? createdAt,
    String? sellerId,
    String? sellerName,
    ProductApprovalStatus? approvalStatus,
    String? rejectionReason,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      brand: brand ?? this.brand,
      category: category ?? this.category,
      description: description ?? this.description,
      price: price ?? this.price,
      originalPrice: originalPrice ?? this.originalPrice,
      imageUrl: imageUrl ?? this.imageUrl,
      galleryUrls: galleryUrls ?? this.galleryUrls,
      localImageBase64: localImageBase64 ?? this.localImageBase64,
      variants: variants ?? this.variants,
      variantImages: variantImages ?? this.variantImages,
      stock: stock ?? this.stock,
      rating: rating ?? this.rating,
      reviewCount: reviewCount ?? this.reviewCount,
      deliveryTag: deliveryTag ?? this.deliveryTag,
      tags: tags ?? this.tags,
      isFeatured: isFeatured ?? this.isFeatured,
      createdAt: createdAt ?? this.createdAt,
      sellerId: sellerId ?? this.sellerId,
      sellerName: sellerName ?? this.sellerName,
      approvalStatus: approvalStatus ?? this.approvalStatus,
      rejectionReason: rejectionReason ?? this.rejectionReason,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'brand': brand,
        'category': category,
        'description': description,
        'price': price,
        'originalPrice': originalPrice,
        'imageUrl': imageUrl,
        'galleryUrls': galleryUrls,
        'localImageBase64': localImageBase64,
        'variants': variants,
        'variantImages': variantImages,
        'stock': stock,
        'rating': rating,
        'reviewCount': reviewCount,
        'deliveryTag': deliveryTag,
        'tags': tags,
        'isFeatured': isFeatured,
        'createdAt': createdAt.toIso8601String(),
        'sellerId': sellerId,
        'sellerName': sellerName,
        'approvalStatus': approvalStatus.name,
        'rejectionReason': rejectionReason,
      };

  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      id: (map['id'] ?? '').toString(),
      name: (map['name'] ?? '').toString(),
      brand: (map['brand'] ?? 'Studio').toString(),
      category: (map['category'] ?? 'Tech').toString(),
      description: (map['description'] ?? '').toString(),
      price: (map['price'] as num?)?.toDouble() ?? 0.0,
      originalPrice: (map['originalPrice'] as num?)?.toDouble(),
      imageUrl: (map['imageUrl'] ?? '').toString(),
      galleryUrls: (map['galleryUrls'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .where((e) => e.trim().isNotEmpty)
          .toList(),
      localImageBase64: map['localImageBase64'] as String?,
      variants: (map['variants'] as List<dynamic>? ?? const ['Standard'])
          .map((e) => e.toString())
          .toList(),
      variantImages: _parseVariantImages(map['variantImages']),
      stock: (map['stock'] as num?)?.toInt() ?? 0,
      rating: (map['rating'] as num?)?.toDouble() ?? 4.5,
      reviewCount: (map['reviewCount'] as num?)?.toInt() ?? 0,
      deliveryTag: (map['deliveryTag'] ?? '15 mins').toString(),
      tags: (map['tags'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      isFeatured: map['isFeatured'] == true,
      createdAt:
          DateTime.tryParse((map['createdAt'] ?? '').toString()) ??
          DateTime.now(),
      sellerId: (map['sellerId'] ?? '').toString(),
      sellerName: (map['sellerName'] ?? '').toString(),
      approvalStatus: ProductApprovalStatus.values.firstWhere(
        (e) => e.name == (map['approvalStatus'] ?? 'approved').toString(),
        orElse: () => ProductApprovalStatus.approved,
      ),
      rejectionReason: (map['rejectionReason'] ?? '').toString(),
    );
  }

  static Map<String, String> _parseVariantImages(dynamic raw) {
    if (raw is! Map) return const {};
    final out = <String, String>{};
    raw.forEach((k, v) {
      final key = (k ?? '').toString().trim();
      final val = (v ?? '').toString().trim();
      if (key.isNotEmpty && val.isNotEmpty) {
        out[key] = val;
      }
    });
    return out;
  }
}

@immutable
class ProductReview {
  const ProductReview({
    required this.id,
    required this.productId,
    required this.userId,
    required this.userName,
    required this.rating,
    required this.comment,
    required this.createdAt,
    this.updatedAt,
    this.verifiedPurchase = true,
    this.helpfulCount = 0,
    this.photoBase64,
    this.photosBase64 = const [],
  });

  /// Reviews can be edited or deleted by their author for 24 hours after posting.
  static const Duration editWindow = Duration(hours: 24);

  final String id;
  final String productId;
  final String userId;
  final String userName;
  final int rating;
  final String comment;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final bool verifiedPurchase;
  final int helpfulCount;
  final String? photoBase64;
  final List<String> photosBase64;

  bool get isEdited => updatedAt != null;

  bool get isWithinEditWindow =>
      DateTime.now().difference(createdAt) < editWindow;

  Duration get editTimeRemaining {
    final elapsed = DateTime.now().difference(createdAt);
    final left = editWindow - elapsed;
    return left.isNegative ? Duration.zero : left;
  }

  /// All review images (new multi-photo list plus any legacy single photo),
  /// deduplicated and non-empty.
  List<String> get allPhotosBase64 {
    final seen = <String>{};
    final out = <String>[];
    for (final p in [...photosBase64, ?photoBase64]) {
      final trimmed = p.trim();
      if (trimmed.isNotEmpty && seen.add(trimmed)) {
        out.add(trimmed);
      }
    }
    return out;
  }

  ProductReview copyWith({
    int? rating,
    String? comment,
    DateTime? updatedAt,
    int? helpfulCount,
    String? photoBase64,
    List<String>? photosBase64,
  }) {
    return ProductReview(
      id: id,
      productId: productId,
      userId: userId,
      userName: userName,
      rating: rating ?? this.rating,
      comment: comment ?? this.comment,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      verifiedPurchase: verifiedPurchase,
      helpfulCount: helpfulCount ?? this.helpfulCount,
      photoBase64: photoBase64 ?? this.photoBase64,
      photosBase64: photosBase64 ?? this.photosBase64,
    );
  }

  Map<String, dynamic> toMap() {
    final combined = allPhotosBase64;
    return {
      'id': id,
      'productId': productId,
      'userId': userId,
      'userName': userName,
      'rating': rating,
      'comment': comment,
      'createdAt': createdAt.toIso8601String(),
      if (updatedAt != null) 'updatedAt': updatedAt!.toIso8601String(),
      'verifiedPurchase': verifiedPurchase,
      'helpfulCount': helpfulCount,
      'photoBase64': combined.isNotEmpty ? combined.first : null,
      'photosBase64': combined,
    };
  }

  factory ProductReview.fromMap(Map<String, dynamic> map) {
    final listRaw = (map['photosBase64'] as List<dynamic>? ?? const [])
        .map((e) => e.toString())
        .where((e) => e.trim().isNotEmpty)
        .toList();
    final legacy = map['photoBase64'] as String?;
    return ProductReview(
      id: (map['id'] ?? '').toString(),
      productId: (map['productId'] ?? '').toString(),
      userId: (map['userId'] ?? '').toString(),
      userName: (map['userName'] ?? 'Customer').toString(),
      rating: (map['rating'] as num?)?.toInt() ?? 5,
      comment: (map['comment'] ?? '').toString(),
      createdAt:
          DateTime.tryParse((map['createdAt'] ?? '').toString()) ??
          DateTime.now(),
      updatedAt: map['updatedAt'] != null
          ? DateTime.tryParse(map['updatedAt'].toString())
          : null,
      verifiedPurchase: map['verifiedPurchase'] ?? true,
      helpfulCount: (map['helpfulCount'] as num?)?.toInt() ?? 0,
      photoBase64: legacy,
      photosBase64: listRaw,
    );
  }
}

@immutable
class CartItem {
  const CartItem({
    required this.product,
    required this.quantity,
    required this.selectedVariant,
  });

  final Product product;
  final int quantity;
  final String selectedVariant;

  double get lineTotal => product.price * quantity;

  CartItem copyWith({int? quantity, String? selectedVariant}) {
    return CartItem(
      product: product,
      quantity: quantity ?? this.quantity,
      selectedVariant: selectedVariant ?? this.selectedVariant,
    );
  }

  Map<String, dynamic> toMap() => {
        'product': product.toMap(),
        'quantity': quantity,
        'selectedVariant': selectedVariant,
      };

  factory CartItem.fromMap(Map<String, dynamic> map) {
    return CartItem(
      product: Product.fromMap(
        Map<String, dynamic>.from(map['product'] as Map),
      ),
      quantity: (map['quantity'] as num?)?.toInt() ?? 1,
      selectedVariant: (map['selectedVariant'] ?? 'Standard').toString(),
    );
  }
}

@immutable
class ReturnRequest {
  const ReturnRequest({
    required this.id,
    required this.type,
    required this.reason,
    required this.details,
    required this.status,
    required this.refundAmount,
    required this.createdAt,
    this.refundToWallet = true,
  });

  final String id;
  final ReturnType type;
  final String reason;
  final String details;
  final String status;
  final double refundAmount;
  final DateTime createdAt;
  final bool refundToWallet;

  ReturnRequest copyWith({String? status, bool? refundToWallet}) {
    return ReturnRequest(
      id: id,
      type: type,
      reason: reason,
      details: details,
      status: status ?? this.status,
      refundAmount: refundAmount,
      createdAt: createdAt,
      refundToWallet: refundToWallet ?? this.refundToWallet,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'type': type.name,
        'reason': reason,
        'details': details,
        'status': status,
        'refundAmount': refundAmount,
        'createdAt': createdAt.toIso8601String(),
        'refundToWallet': refundToWallet,
      };

  factory ReturnRequest.fromMap(Map<String, dynamic> map) {
    final t = (map['type'] ?? 'returnItem').toString();
    return ReturnRequest(
      id: (map['id'] ?? '').toString(),
      type: ReturnType.values.firstWhere(
        (e) => e.name == t,
        orElse: () => ReturnType.returnItem,
      ),
      reason: (map['reason'] ?? '').toString(),
      details: (map['details'] ?? '').toString(),
      status: (map['status'] ?? 'Requested').toString(),
      refundAmount: (map['refundAmount'] as num?)?.toDouble() ?? 0.0,
      createdAt:
          DateTime.tryParse((map['createdAt'] ?? '').toString()) ??
          DateTime.now(),
      refundToWallet: map['refundToWallet'] ?? true,
    );
  }
}

@immutable
class OrderStatusEvent {
  const OrderStatusEvent({
    required this.status,
    required this.timestamp,
    required this.note,
  });

  final OrderStatus status;
  final DateTime timestamp;
  final String note;

  Map<String, dynamic> toMap() => {
        'status': status.name,
        'timestamp': timestamp.toIso8601String(),
        'note': note,
      };

  factory OrderStatusEvent.fromMap(Map<String, dynamic> map) {
    final s = (map['status'] ?? 'placed').toString();
    return OrderStatusEvent(
      status: OrderStatus.values.firstWhere(
        (e) => e.name == s,
        orElse: () => OrderStatus.placed,
      ),
      timestamp:
          DateTime.tryParse((map['timestamp'] ?? '').toString()) ??
          DateTime.now(),
      note: (map['note'] ?? '').toString(),
    );
  }
}

@immutable
class OrderModel {
  const OrderModel({
    required this.id,
    required this.userId,
    required this.userName,
    required this.userEmail,
    required this.items,
    required this.subtotal,
    required this.discount,
    required this.shippingFee,
    required this.tax,
    required this.total,
    required this.shippingAddress,
    required this.paymentMethod,
    required this.status,
    required this.history,
    required this.trackingNumber,
    required this.estimatedDelivery,
    required this.createdAt,
    this.promoCode,
    this.returnRequest,
    this.pointsRedeemed = 0,
    this.pointsDiscount = 0.0,
    this.pointsEarned = 0,
    this.walletUsed = 0.0,
  });

  final String id;
  final String userId;
  final String userName;
  final String userEmail;
  final List<CartItem> items;
  final double subtotal;
  final double discount;
  final double shippingFee;
  final double tax;
  final double total;
  final ShippingAddress shippingAddress;
  final String paymentMethod;
  final OrderStatus status;
  final List<OrderStatusEvent> history;
  final String trackingNumber;
  final String estimatedDelivery;
  final DateTime createdAt;
  final String? promoCode;
  final ReturnRequest? returnRequest;
  final int pointsRedeemed;
  final double pointsDiscount;
  final int pointsEarned;
  final double walletUsed;

  double get amountDue => (total - walletUsed).clamp(0.0, double.infinity);

  OrderModel copyWith({
    OrderStatus? status,
    List<OrderStatusEvent>? history,
    ReturnRequest? returnRequest,
    String? estimatedDelivery,
    String? trackingNumber,
    int? pointsEarned,
    double? walletUsed,
  }) {
    return OrderModel(
      id: id,
      userId: userId,
      userName: userName,
      userEmail: userEmail,
      items: items,
      subtotal: subtotal,
      discount: discount,
      shippingFee: shippingFee,
      tax: tax,
      total: total,
      shippingAddress: shippingAddress,
      paymentMethod: paymentMethod,
      status: status ?? this.status,
      history: history ?? this.history,
      trackingNumber: trackingNumber ?? this.trackingNumber,
      estimatedDelivery: estimatedDelivery ?? this.estimatedDelivery,
      createdAt: createdAt,
      promoCode: promoCode,
      returnRequest: returnRequest ?? this.returnRequest,
      pointsRedeemed: pointsRedeemed,
      pointsDiscount: pointsDiscount,
      pointsEarned: pointsEarned ?? this.pointsEarned,
      walletUsed: walletUsed ?? this.walletUsed,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'userId': userId,
        'userName': userName,
        'userEmail': userEmail,
        'items': items.map((e) => e.toMap()).toList(),
        'subtotal': subtotal,
        'discount': discount,
        'shippingFee': shippingFee,
        'tax': tax,
        'total': total,
        'shippingAddress': shippingAddress.toMap(),
        'paymentMethod': paymentMethod,
        'status': status.name,
        'history': history.map((e) => e.toMap()).toList(),
        'trackingNumber': trackingNumber,
        'estimatedDelivery': estimatedDelivery,
        'createdAt': createdAt.toIso8601String(),
        'promoCode': promoCode,
        'returnRequest': returnRequest?.toMap(),
        'pointsRedeemed': pointsRedeemed,
        'pointsDiscount': pointsDiscount,
        'pointsEarned': pointsEarned,
        'walletUsed': walletUsed,
      };

  factory OrderModel.fromMap(Map<String, dynamic> map) {
    final s = (map['status'] ?? 'placed').toString();
    return OrderModel(
      id: (map['id'] ?? '').toString(),
      userId: (map['userId'] ?? '').toString(),
      userName: (map['userName'] ?? 'Customer').toString(),
      userEmail: (map['userEmail'] ?? '').toString(),
      items: (map['items'] as List<dynamic>? ?? const [])
          .whereType<Map>()
          .map((e) => CartItem.fromMap(Map<String, dynamic>.from(e)))
          .toList(),
      subtotal: (map['subtotal'] as num?)?.toDouble() ?? 0.0,
      discount: (map['discount'] as num?)?.toDouble() ?? 0.0,
      shippingFee: (map['shippingFee'] as num?)?.toDouble() ?? 0.0,
      tax: (map['tax'] as num?)?.toDouble() ?? 0.0,
      total: (map['total'] as num?)?.toDouble() ?? 0.0,
      shippingAddress: ShippingAddress.fromMap(
        Map<String, dynamic>.from(map['shippingAddress'] as Map? ?? {}),
      ),
      paymentMethod: (map['paymentMethod'] ?? 'Card').toString(),
      status: OrderStatus.values.firstWhere(
        (e) => e.name == s,
        orElse: () => OrderStatus.placed,
      ),
      history: (map['history'] as List<dynamic>? ?? const [])
          .whereType<Map>()
          .map((e) => OrderStatusEvent.fromMap(Map<String, dynamic>.from(e)))
          .toList(),
      trackingNumber: (map['trackingNumber'] ?? '').toString(),
      estimatedDelivery: (map['estimatedDelivery'] ?? 'Today').toString(),
      createdAt:
          DateTime.tryParse((map['createdAt'] ?? '').toString()) ??
          DateTime.now(),
      promoCode: map['promoCode'] as String?,
      returnRequest: map['returnRequest'] is Map
          ? ReturnRequest.fromMap(
              Map<String, dynamic>.from(map['returnRequest'] as Map),
            )
          : null,
      pointsRedeemed: (map['pointsRedeemed'] as num?)?.toInt() ?? 0,
      pointsDiscount: (map['pointsDiscount'] as num?)?.toDouble() ?? 0.0,
      pointsEarned: (map['pointsEarned'] as num?)?.toInt() ?? 0,
      walletUsed: (map['walletUsed'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

@immutable
class PushNotificationItem {
  const PushNotificationItem({
    required this.id,
    required this.title,
    required this.body,
    required this.timestamp,
    this.orderId,
    this.isRead = false,
  });

  final String id;
  final String title;
  final String body;
  final DateTime timestamp;
  final String? orderId;
  final bool isRead;

  PushNotificationItem copyWith({bool? isRead}) {
    return PushNotificationItem(
      id: id,
      title: title,
      body: body,
      timestamp: timestamp,
      orderId: orderId,
      isRead: isRead ?? this.isRead,
    );
  }
}

@immutable
class SupportMessage {
  const SupportMessage({
    required this.id,
    required this.isUser,
    required this.senderLabel,
    required this.text,
    required this.timestamp,
    this.userId = '',
    this.userName = '',
    this.isAdminAgent = false,
    this.quickReplies = const [],
  });

  final String id;
  final bool isUser;
  final String senderLabel;
  final String text;
  final DateTime timestamp;
  final String userId;
  final String userName;
  final bool isAdminAgent;
  final List<String> quickReplies;

  Map<String, dynamic> toMap() => {
        'id': id,
        'isUser': isUser,
        'senderLabel': senderLabel,
        'text': text,
        'timestamp': timestamp.toIso8601String(),
        'userId': userId,
        'userName': userName,
        'isAdminAgent': isAdminAgent,
        'quickReplies': quickReplies,
      };

  factory SupportMessage.fromMap(Map<String, dynamic> map) {
    return SupportMessage(
      id: (map['id'] ?? '').toString(),
      isUser: map['isUser'] == true,
      senderLabel: (map['senderLabel'] ?? 'Support').toString(),
      text: (map['text'] ?? '').toString(),
      timestamp:
          DateTime.tryParse((map['timestamp'] ?? '').toString()) ??
          DateTime.now(),
      userId: (map['userId'] ?? '').toString(),
      userName: (map['userName'] ?? '').toString(),
      isAdminAgent: map['isAdminAgent'] == true,
      quickReplies: (map['quickReplies'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
    );
  }
}

@immutable
class SupportTicket {
  const SupportTicket({
    required this.id,
    required this.channel,
    required this.subject,
    required this.message,
    required this.status,
    required this.createdAt,
    this.userId = '',
    this.userName = '',
    this.userEmail = '',
    this.adminReply = '',
  });

  final String id;
  final String channel;
  final String subject;
  final String message;
  final String status;
  final DateTime createdAt;
  final String userId;
  final String userName;
  final String userEmail;
  final String adminReply;

  SupportTicket copyWith({String? status, String? adminReply}) {
    return SupportTicket(
      id: id,
      channel: channel,
      subject: subject,
      message: message,
      status: status ?? this.status,
      createdAt: createdAt,
      userId: userId,
      userName: userName,
      userEmail: userEmail,
      adminReply: adminReply ?? this.adminReply,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'channel': channel,
        'subject': subject,
        'message': message,
        'status': status,
        'createdAt': createdAt.toIso8601String(),
        'userId': userId,
        'userName': userName,
        'userEmail': userEmail,
        'adminReply': adminReply,
      };

  factory SupportTicket.fromMap(Map<String, dynamic> map) {
    return SupportTicket(
      id: (map['id'] ?? '').toString(),
      channel: (map['channel'] ?? 'Email').toString(),
      subject: (map['subject'] ?? '').toString(),
      message: (map['message'] ?? '').toString(),
      status: (map['status'] ?? 'Open').toString(),
      createdAt:
          DateTime.tryParse((map['createdAt'] ?? '').toString()) ??
          DateTime.now(),
      userId: (map['userId'] ?? '').toString(),
      userName: (map['userName'] ?? 'Shopper').toString(),
      userEmail: (map['userEmail'] ?? '').toString(),
      adminReply: (map['adminReply'] ?? '').toString(),
    );
  }
}

enum PromoDiscountType { percent, fixed }

@immutable
class PromoCodeModel {
  const PromoCodeModel({
    required this.id,
    required this.code,
    required this.title,
    required this.discountType,
    required this.value,
    required this.minOrderAmount,
    required this.expiresAt,
    required this.createdAt,
    this.isActive = true,
    this.isFlashBanner = false,
    this.usageCount = 0,
  });

  final String id;
  final String code;
  final String title;
  final PromoDiscountType discountType;
  final double value;
  final double minOrderAmount;
  final DateTime expiresAt;
  final DateTime createdAt;
  final bool isActive;
  final bool isFlashBanner;
  final int usageCount;

  bool get isExpired => DateTime.now().isAfter(expiresAt);
  bool get isCurrentlyValid => isActive && !isExpired;

  double computeDiscount(double subtotal) {
    if (!isCurrentlyValid || subtotal < minOrderAmount) return 0;
    if (discountType == PromoDiscountType.percent) {
      return (subtotal * (value / 100.0)).clamp(0.0, subtotal);
    }
    return value.clamp(0.0, subtotal);
  }

  PromoCodeModel copyWith({
    String? code,
    String? title,
    PromoDiscountType? discountType,
    double? value,
    double? minOrderAmount,
    DateTime? expiresAt,
    bool? isActive,
    bool? isFlashBanner,
    int? usageCount,
  }) {
    return PromoCodeModel(
      id: id,
      code: code ?? this.code,
      title: title ?? this.title,
      discountType: discountType ?? this.discountType,
      value: value ?? this.value,
      minOrderAmount: minOrderAmount ?? this.minOrderAmount,
      expiresAt: expiresAt ?? this.expiresAt,
      createdAt: createdAt,
      isActive: isActive ?? this.isActive,
      isFlashBanner: isFlashBanner ?? this.isFlashBanner,
      usageCount: usageCount ?? this.usageCount,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'code': code,
        'title': title,
        'discountType': discountType.name,
        'value': value,
        'minOrderAmount': minOrderAmount,
        'expiresAt': expiresAt.toIso8601String(),
        'createdAt': createdAt.toIso8601String(),
        'isActive': isActive,
        'isFlashBanner': isFlashBanner,
        'usageCount': usageCount,
      };

  factory PromoCodeModel.fromMap(Map<String, dynamic> map) {
    final t = (map['discountType'] ?? 'percent').toString();
    return PromoCodeModel(
      id: (map['id'] ?? '').toString(),
      code: (map['code'] ?? '').toString().toUpperCase(),
      title: (map['title'] ?? '').toString(),
      discountType: t == 'fixed'
          ? PromoDiscountType.fixed
          : PromoDiscountType.percent,
      value: (map['value'] as num?)?.toDouble() ?? 10.0,
      minOrderAmount: (map['minOrderAmount'] as num?)?.toDouble() ?? 0.0,
      expiresAt:
          DateTime.tryParse((map['expiresAt'] ?? '').toString()) ??
          DateTime.now().add(const Duration(days: 7)),
      createdAt:
          DateTime.tryParse((map['createdAt'] ?? '').toString()) ??
          DateTime.now(),
      isActive: map['isActive'] ?? true,
      isFlashBanner: map['isFlashBanner'] == true,
      usageCount: (map['usageCount'] as num?)?.toInt() ?? 0,
    );
  }
}

@immutable
class HeroBannerModel {
  const HeroBannerModel({
    required this.id,
    required this.badge,
    required this.title,
    required this.subtitle,
    required this.imageUrl,
    this.targetCategory = 'All',
    this.targetProductId,
    this.orderIndex = 0,
    this.isActive = true,
  });

  final String id;
  final String badge;
  final String title;
  final String subtitle;
  final String imageUrl;
  final String targetCategory;
  final String? targetProductId;
  final int orderIndex;
  final bool isActive;

  HeroBannerModel copyWith({
    String? badge,
    String? title,
    String? subtitle,
    String? imageUrl,
    String? targetCategory,
    String? targetProductId,
    int? orderIndex,
    bool? isActive,
  }) {
    return HeroBannerModel(
      id: id,
      badge: badge ?? this.badge,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      imageUrl: imageUrl ?? this.imageUrl,
      targetCategory: targetCategory ?? this.targetCategory,
      targetProductId: targetProductId ?? this.targetProductId,
      orderIndex: orderIndex ?? this.orderIndex,
      isActive: isActive ?? this.isActive,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'badge': badge,
        'title': title,
        'subtitle': subtitle,
        'imageUrl': imageUrl,
        'targetCategory': targetCategory,
        'targetProductId': targetProductId,
        'orderIndex': orderIndex,
        'isActive': isActive,
      };

  factory HeroBannerModel.fromMap(Map<String, dynamic> map) {
    return HeroBannerModel(
      id: (map['id'] ?? '').toString(),
      badge: (map['badge'] ?? 'FEATURED').toString(),
      title: (map['title'] ?? '').toString(),
      subtitle: (map['subtitle'] ?? '').toString(),
      imageUrl: (map['imageUrl'] ?? '').toString(),
      targetCategory: (map['targetCategory'] ?? 'All').toString(),
      targetProductId: map['targetProductId'] as String?,
      orderIndex: (map['orderIndex'] as num?)?.toInt() ?? 0,
      isActive: map['isActive'] ?? true,
    );
  }
}

@immutable
class SellerOrderModel {
  const SellerOrderModel({
    required this.id,
    required this.parentOrderId,
    required this.sellerId,
    required this.sellerName,
    required this.buyerId,
    required this.buyerName,
    required this.buyerEmail,
    required this.shippingAddress,
    required this.items,
    required this.grossAmount,
    required this.commissionRate,
    required this.commissionAmount,
    required this.sellerNetAmount,
    required this.status,
    required this.trackingNumber,
    required this.estimatedDelivery,
    required this.history,
    this.payoutStatus = 'held',
    this.shippingCharge = 0.0,
    this.grossPaise = 0,
    this.commissionPaise = 0,
    this.shippingChargePaise = 0,
    this.sellerNetPaise = 0,
    this.adjustmentPaise = 0,
    this.isCod = false,
    this.codCashReceived = false,
    this.deliveredAt,
    this.returnWindowDays = 7,
    this.payoutId,
    required this.createdAt,
  });

  final String id;
  final String parentOrderId;
  final String sellerId;
  final String sellerName;
  final String buyerId;
  final String buyerName;
  final String buyerEmail;
  final ShippingAddress shippingAddress;
  final List<CartItem> items;
  final double grossAmount;
  final double commissionRate;
  final double commissionAmount;
  final double shippingCharge;
  final double sellerNetAmount;
  /// Whole-number paise fields for drift-free accounting.
  final int grossPaise;
  final int commissionPaise;
  final int shippingChargePaise;
  final int sellerNetPaise;
  /// Negative adjustment applied to the next payout if refunded after payout.
  final int adjustmentPaise;
  final bool isCod;
  final bool codCashReceived;
  final DateTime? deliveredAt;
  final int returnWindowDays;
  /// Set once included in a payout batch so an order can never be paid twice.
  final String? payoutId;
  final OrderStatus status;
  final String trackingNumber;
  final String estimatedDelivery;
  final List<OrderStatusEvent> history;
  /// `held` | `available` | `paid` | `reversed`
  final String payoutStatus;
  final DateTime createdAt;

  DateTime? get returnWindowEndsAt =>
      deliveredAt?.add(Duration(days: returnWindowDays));

  bool get isEligibleForRelease {
    if (payoutStatus != 'held' || payoutId != null) return false;
    if (isCod && !codCashReceived) return false;
    if (status == OrderStatus.completed) return true;
    if (status != OrderStatus.delivered || deliveredAt == null) return false;
    return DateTime.now().isAfter(returnWindowEndsAt!);
  }

  SellerOrderModel copyWith({
    OrderStatus? status,
    String? trackingNumber,
    String? estimatedDelivery,
    List<OrderStatusEvent>? history,
    String? payoutStatus,
    bool? codCashReceived,
    DateTime? deliveredAt,
    String? payoutId,
    bool clearPayoutId = false,
    int? adjustmentPaise,
  }) {
    return SellerOrderModel(
      id: id,
      parentOrderId: parentOrderId,
      sellerId: sellerId,
      sellerName: sellerName,
      buyerId: buyerId,
      buyerName: buyerName,
      buyerEmail: buyerEmail,
      shippingAddress: shippingAddress,
      items: items,
      grossAmount: grossAmount,
      commissionRate: commissionRate,
      commissionAmount: commissionAmount,
      shippingCharge: shippingCharge,
      sellerNetAmount: sellerNetAmount,
      grossPaise: grossPaise,
      commissionPaise: commissionPaise,
      shippingChargePaise: shippingChargePaise,
      sellerNetPaise: sellerNetPaise,
      adjustmentPaise: adjustmentPaise ?? this.adjustmentPaise,
      isCod: isCod,
      codCashReceived: codCashReceived ?? this.codCashReceived,
      deliveredAt: deliveredAt ?? this.deliveredAt,
      returnWindowDays: returnWindowDays,
      payoutId: clearPayoutId ? null : (payoutId ?? this.payoutId),
      status: status ?? this.status,
      trackingNumber: trackingNumber ?? this.trackingNumber,
      estimatedDelivery: estimatedDelivery ?? this.estimatedDelivery,
      history: history ?? this.history,
      payoutStatus: payoutStatus ?? this.payoutStatus,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'parentOrderId': parentOrderId,
        'sellerId': sellerId,
        'sellerName': sellerName,
        'buyerId': buyerId,
        'buyerName': buyerName,
        'buyerEmail': buyerEmail,
        'shippingAddress': shippingAddress.toMap(),
        'items': items.map((e) => e.toMap()).toList(),
        'grossAmount': grossAmount,
        'commissionRate': commissionRate,
        'commissionAmount': commissionAmount,
        'shippingCharge': shippingCharge,
        'sellerNetAmount': sellerNetAmount,
        'grossPaise': grossPaise,
        'commissionPaise': commissionPaise,
        'shippingChargePaise': shippingChargePaise,
        'sellerNetPaise': sellerNetPaise,
        'adjustmentPaise': adjustmentPaise,
        'isCod': isCod,
        'codCashReceived': codCashReceived,
        'deliveredAt': deliveredAt?.toIso8601String(),
        'returnWindowDays': returnWindowDays,
        'payoutId': payoutId,
        'status': status.name,
        'trackingNumber': trackingNumber,
        'estimatedDelivery': estimatedDelivery,
        'history': history.map((e) => e.toMap()).toList(),
        'payoutStatus': payoutStatus,
        'createdAt': createdAt.toIso8601String(),
      };

  factory SellerOrderModel.fromMap(Map<String, dynamic> map) {
    final s = (map['status'] ?? 'placed').toString();
    final gross = (map['grossAmount'] as num?)?.toDouble() ?? 0.0;
    final comm = (map['commissionAmount'] as num?)?.toDouble() ?? 0.0;
    final ship = (map['shippingCharge'] as num?)?.toDouble() ?? 0.0;
    final net = (map['sellerNetAmount'] as num?)?.toDouble() ?? 0.0;
    return SellerOrderModel(
      id: (map['id'] ?? '').toString(),
      parentOrderId: (map['parentOrderId'] ?? '').toString(),
      sellerId: (map['sellerId'] ?? '').toString(),
      sellerName: (map['sellerName'] ?? 'Seller').toString(),
      buyerId: (map['buyerId'] ?? '').toString(),
      buyerName: (map['buyerName'] ?? 'Customer').toString(),
      buyerEmail: (map['buyerEmail'] ?? '').toString(),
      shippingAddress: ShippingAddress.fromMap(
        Map<String, dynamic>.from(map['shippingAddress'] as Map? ?? {}),
      ),
      items: (map['items'] as List<dynamic>? ?? const [])
          .whereType<Map>()
          .map((e) => CartItem.fromMap(Map<String, dynamic>.from(e)))
          .toList(),
      grossAmount: gross,
      commissionRate: (map['commissionRate'] as num?)?.toDouble() ?? 0.10,
      commissionAmount: comm,
      shippingCharge: ship,
      sellerNetAmount: net,
      grossPaise: (map['grossPaise'] as num?)?.toInt() ?? (gross * 100).round(),
      commissionPaise:
          (map['commissionPaise'] as num?)?.toInt() ?? (comm * 100).round(),
      shippingChargePaise:
          (map['shippingChargePaise'] as num?)?.toInt() ?? (ship * 100).round(),
      sellerNetPaise:
          (map['sellerNetPaise'] as num?)?.toInt() ?? (net * 100).round(),
      adjustmentPaise: (map['adjustmentPaise'] as num?)?.toInt() ?? 0,
      isCod: map['isCod'] == true,
      codCashReceived: map['codCashReceived'] == true,
      deliveredAt: map['deliveredAt'] != null
          ? DateTime.tryParse(map['deliveredAt'].toString())
          : null,
      returnWindowDays: (map['returnWindowDays'] as num?)?.toInt() ?? 7,
      payoutId: map['payoutId'] as String?,
      status: OrderStatus.values.firstWhere(
        (e) => e.name == s,
        orElse: () => OrderStatus.placed,
      ),
      trackingNumber: (map['trackingNumber'] ?? '').toString(),
      estimatedDelivery: (map['estimatedDelivery'] ?? 'Tomorrow').toString(),
      history: (map['history'] as List<dynamic>? ?? const [])
          .whereType<Map>()
          .map((e) => OrderStatusEvent.fromMap(Map<String, dynamic>.from(e)))
          .toList(),
      payoutStatus: (map['payoutStatus'] ?? 'held').toString(),
      createdAt:
          DateTime.tryParse((map['createdAt'] ?? '').toString()) ??
          DateTime.now(),
    );
  }
}

@immutable
class PayoutRequestModel {
  const PayoutRequestModel({
    required this.id,
    required this.sellerId,
    required this.sellerName,
    required this.amount,
    required this.upiOrBank,
    this.status = PayoutStatus.pending,
    this.adminNote = '',
    this.orderIds = const [],
    this.bankReference = '',
    this.failureReason = '',
    this.adjustmentPaise = 0,
    required this.createdAt,
    this.paidAt,
  });

  final String id;
  final String sellerId;
  final String sellerName;
  final double amount;
  final String upiOrBank;
  final PayoutStatus status;
  final String adminNote;
  final List<String> orderIds;
  final String bankReference;
  final String failureReason;
  final int adjustmentPaise;
  final DateTime createdAt;
  final DateTime? paidAt;

  PayoutRequestModel copyWith({
    PayoutStatus? status,
    String? adminNote,
    String? bankReference,
    String? failureReason,
    DateTime? paidAt,
  }) {
    return PayoutRequestModel(
      id: id,
      sellerId: sellerId,
      sellerName: sellerName,
      amount: amount,
      upiOrBank: upiOrBank,
      status: status ?? this.status,
      adminNote: adminNote ?? this.adminNote,
      orderIds: orderIds,
      bankReference: bankReference ?? this.bankReference,
      failureReason: failureReason ?? this.failureReason,
      adjustmentPaise: adjustmentPaise,
      createdAt: createdAt,
      paidAt: paidAt ?? this.paidAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'sellerId': sellerId,
        'sellerName': sellerName,
        'amount': amount,
        'upiOrBank': upiOrBank,
        'status': status.name,
        'adminNote': adminNote,
        'orderIds': orderIds,
        'bankReference': bankReference,
        'failureReason': failureReason,
        'adjustmentPaise': adjustmentPaise,
        'createdAt': createdAt.toIso8601String(),
        'paidAt': paidAt?.toIso8601String(),
      };

  factory PayoutRequestModel.fromMap(Map<String, dynamic> map) {
    final st = (map['status'] ?? 'pending').toString();
    return PayoutRequestModel(
      id: (map['id'] ?? '').toString(),
      sellerId: (map['sellerId'] ?? '').toString(),
      sellerName: (map['sellerName'] ?? 'Seller').toString(),
      amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
      upiOrBank: (map['upiOrBank'] ?? '').toString(),
      status: PayoutStatus.values.firstWhere(
        (e) => e.name == st,
        orElse: () => PayoutStatus.pending,
      ),
      adminNote: (map['adminNote'] ?? '').toString(),
      orderIds: (map['orderIds'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      bankReference: (map['bankReference'] ?? '').toString(),
      failureReason: (map['failureReason'] ?? '').toString(),
      adjustmentPaise: (map['adjustmentPaise'] as num?)?.toInt() ?? 0,
      createdAt:
          DateTime.tryParse((map['createdAt'] ?? '').toString()) ??
          DateTime.now(),
      paidAt: map['paidAt'] != null
          ? DateTime.tryParse(map['paidAt'].toString())
          : null,
    );
  }
}
