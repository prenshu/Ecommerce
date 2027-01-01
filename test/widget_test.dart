import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:ecommerce/models/models.dart';
import 'package:ecommerce/screens/admin/admin_dashboard_screen.dart';
import 'package:ecommerce/screens/admin/admin_growth_screen.dart';
import 'package:ecommerce/screens/admin/admin_seller_analytics_screen.dart';
import 'package:ecommerce/screens/auth/auth_screen.dart';
import 'package:ecommerce/screens/shared/profile_settings_screen.dart';
import 'package:ecommerce/screens/user/home_screen.dart';
import 'package:ecommerce/screens/user/search_screen.dart';
import 'package:ecommerce/screens/user/support_screen.dart';
import 'package:ecommerce/screens/user/user_shell.dart';
import 'package:ecommerce/services/app_state.dart';
import 'package:ecommerce/services/catalog_50.dart';
import 'package:ecommerce/services/invoice_pdf.dart';
import 'package:ecommerce/services/push_service.dart';
import 'package:ecommerce/services/validators.dart';
import 'package:ecommerce/theme/app_theme.dart';
import 'package:ecommerce/widgets/common_widgets.dart';
import 'package:ecommerce/widgets/motion_kit.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() {
    MotionConfig.infiniteAnimations = false;
  });

  group('Validators', () {
    test('validates emails accurately', () {
      expect(Validators.email('bad-email'), isNotNull);
      expect(Validators.email('shopper@snapmart.app'), isNull);
    });

    test('enforces strong passwords on registration', () {
      expect(Validators.strongPassword('weak'), isNotNull);
      expect(Validators.strongPassword('NoSpecial1'), isNotNull);
      expect(Validators.strongPassword('Strong!123'), isNull);
    });

    test('validates admin invite code, Luhn card numbers, and expiry', () {
      expect(Validators.adminInviteCode(''), isNotNull);
      expect(Validators.adminInviteCode('123'), isNotNull);
      expect(Validators.adminInviteCode('SNAP-ADMIN-2026'), isNull);
      expect(Validators.cardNumber('4111111111111112'), isNotNull);
      expect(Validators.cardNumber('4242424242424242'), isNull);
      expect(Validators.cardExpiry('13/28'), isNotNull);
      expect(Validators.cardExpiry('12/29'), isNull);
    });
  });

  group('Theme Rules', () {
    test('all 4 themes keep neutral product stage in light & dark mode', () {
      for (final style in StoreThemeStyle.values) {
        for (final dark in [false, true]) {
          final tokens = AppTheme.tokensFor(style, dark);
          expect(tokens.productImageStage, const Color(0xFFF6F7F9));
        }
      }
    });
  });

  testWidgets(
    'Auth screen shows SnapMart, has no admin registration, and validates shopper login/signup',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => AppState(enableFirebase: false),
          child: MaterialApp(
            theme: AppTheme.buildTheme(
              StoreThemeStyle.softMinimalistClay,
              false,
            ),
            home: const AuthScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('SnapMart'), findsOneWidget);
      expect(find.text('AuraMart'), findsNothing);
      expect(find.text('Demo Shopper'), findsNothing);
      expect(find.text('Demo Admin'), findsNothing);
      expect(find.text('Continue with Google'), findsOneWidget);

      final signInBtn = find.widgetWithText(ElevatedButton, 'Sign In');
      await tester.ensureVisible(signInBtn);
      await tester.tap(signInBtn);
      await tester.pumpAndSettle();
      expect(find.text('Email address is required'), findsOneWidget);
      expect(find.text('Password is required'), findsOneWidget);

      await tester.tap(find.text('Create Account'));
      await tester.pumpAndSettle();
      expect(find.text('Admin'), findsNothing);
      expect(find.text('Admin Invite Code'), findsNothing);

      final createBtn = find.widgetWithText(
        ElevatedButton,
        'Create Account',
      );
      await tester.ensureVisible(createBtn);
      await tester.tap(createBtn);
      await tester.pumpAndSettle();
      expect(find.text('Full name is required'), findsOneWidget);
      expect(find.text('Phone number is required'), findsOneWidget);
    },
  );

  testWidgets('Admin Store Overview starts completely from zero with revenue chart', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AppState(enableFirebase: false),
        child: MaterialApp(
          theme: AppTheme.buildTheme(StoreThemeStyle.softMinimalistClay, false),
          home: Scaffold(
            body: AdminDashboardScreen(
              onGoToProducts: () {},
              onGoToOrders: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Store Overview'), findsOneWidget);
    expect(find.text('7-Day Revenue Trend'), findsOneWidget);
    expect(find.text('₹0'), findsWidgets);
    expect(find.text('0 (0 active)'), findsOneWidget);
    expect(find.text('0 sellers'), findsOneWidget);
    expect(find.text('0 shoppers'), findsOneWidget);
    await tester.drag(find.byType(ListView).first, const Offset(0, -350));
    await tester.pumpAndSettle();
    expect(
      find.text(
        '₹0 total • Sales velocity will appear once shoppers place orders.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('MotionKit 3D card & confetti burst render cleanly', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.buildTheme(StoreThemeStyle.midnightNeon, true),
        home: const Scaffold(
          body: Column(
            children: [
              InteractiveCreditCard3D(
                cardNumber: '4242424242424242',
                holderName: 'Alex Morgan',
                expiry: '12/29',
                cvv: '789',
                showBack: true,
              ),
              ConfettiBurstOverlay(height: 100),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('CVV 789'), findsOneWidget);
  });

  test('Catalog50 generates 50 unique ready-to-buy products', () {
    final items = Catalog50.buildAll();
    expect(items.length, 50);
    expect(items.map((p) => p.id).toSet().length, 50);
    for (final p in items) {
      expect(p.name.isNotEmpty, true);
      expect(p.brand.isNotEmpty, true);
      expect(p.price > 0, true);
      expect(p.stock > 0, true);
      expect(p.imageUrl.startsWith('https://'), true);
    }
  });

  test('PromoCodeModel computes percentage, fixed & minimum rules accurately', () {
    final pctPromo = PromoCodeModel(
      id: 'p1',
      code: 'SAVE20',
      title: 'Flash 20',
      discountType: PromoDiscountType.percent,
      value: 20,
      minOrderAmount: 50,
      expiresAt: DateTime.now().add(const Duration(hours: 12)),
      createdAt: DateTime.now(),
    );
    expect(pctPromo.computeDiscount(40), 0);
    expect(pctPromo.computeDiscount(100), 20);

    final fixedPromo = PromoCodeModel(
      id: 'p2',
      code: 'FLAT15',
      title: 'Flat 15',
      discountType: PromoDiscountType.fixed,
      value: 15,
      minOrderAmount: 0,
      expiresAt: DateTime.now().add(const Duration(hours: 12)),
      createdAt: DateTime.now(),
    );
    expect(fixedPromo.computeDiscount(10), 10);
    expect(fixedPromo.computeDiscount(50), 15);
  });

  testWidgets('AdminGrowthScreen displays Promos, Banners, Support & Users tabs', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AppState(enableFirebase: false),
        child: MaterialApp(
          theme: AppTheme.buildTheme(StoreThemeStyle.softMinimalistClay, false),
          home: const Scaffold(body: AdminGrowthScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Growth, CMS & Support'), findsOneWidget);
    expect(find.text('Promos (0)'), findsOneWidget);
    expect(find.text('Banners (0)'), findsOneWidget);
    expect(find.text('Support (0)'), findsOneWidget);
    expect(find.text('Users (0)'), findsOneWidget);
  });

  testWidgets('SnapMartLogo renders cleanly and stock guard prevents 0-stock cart', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState(enableFirebase: false);
    final zeroStockItem = Product(
      id: 'zero-1',
      name: 'Sold Out Item',
      brand: 'SnapMart',
      category: 'Tech & Gaming',
      description: 'Test out of stock item',
      price: 50,
      imageUrl: 'https://example.com/a.jpg',
      stock: 0,
      createdAt: DateTime.now(),
    );
    state.addToCart(zeroStockItem);
    expect(state.cartCount, 0);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.buildTheme(StoreThemeStyle.softMinimalistClay, false),
        home: const Scaffold(body: Center(child: SnapMartLogo(size: 64))),
      ),
    );
    expect(find.byType(SnapMartLogo), findsOneWidget);
  });

  test(
    'AppState cancelOrder restores stock & reorderItems re-adds to cart',
    () async {
      SharedPreferences.setMockInitialValues({});
      final state = AppState(enableFirebase: false);
      addTearDown(state.dispose);
      await Future<void>.delayed(Duration.zero);

      const address = ShippingAddress(
        id: 'addr-1',
        label: 'Home',
        fullName: 'Test Shopper',
        phone: '9876543210',
        street: '221B Baker St',
        city: 'London',
        zipCode: 'NW1',
        isDefault: true,
      );
      await state.updateUserProfile(
        const AppUser(
          uid: 'user-test-1',
          name: 'Test Shopper',
          email: 'shopper@snapmart.test',
          role: AppRole.user,
          addresses: [address],
        ),
      );

      final item = Product(
        id: 'test-prod-1',
        name: 'SnapMart Studio Headphones',
        brand: 'SnapMart Audio',
        category: 'Tech & Gaming',
        description: 'Studio headphones for testing',
        price: 120,
        imageUrl: 'https://example.com/headphones.jpg',
        stock: 5,
        createdAt: DateTime.now(),
      );
      await state.upsertProduct(item);
      state.addToCart(item, quantity: 2);

      final result = await state.placeOrder(
        address: address,
        paymentMethod: 'Card ending 4242',
        expressDelivery: false,
      );
      expect(result.error, isNull);
      expect(result.order, isNotNull);
      expect(state.products.firstWhere((p) => p.id == item.id).stock, 3);
      expect(state.cartCount, 0);

      await state.cancelOrder(result.order!.id);
      final cancelled = state.orders.firstWhere(
        (o) => o.id == result.order!.id,
      );
      expect(cancelled.status, OrderStatus.refunded);
      expect(state.products.firstWhere((p) => p.id == item.id).stock, 5);

      final addedCount = state.reorderItems(cancelled);
      expect(addedCount, 1);
      expect(state.cartCount, 2);
    },
  );

  test(
    'AppState updateAddress edits address & emitPushNotification respects promoAlerts',
    () async {
      SharedPreferences.setMockInitialValues({});
      final state = AppState(enableFirebase: false);
      addTearDown(state.dispose);
      await Future<void>.delayed(Duration.zero);

      const addr1 = ShippingAddress(
        id: 'addr-a',
        label: 'Home',
        fullName: 'Alex',
        phone: '1112223333',
        street: '100 Main St',
        city: 'Austin',
        zipCode: '78701',
        isDefault: true,
      );
      await state.updateUserProfile(
        const AppUser(
          uid: 'user-test-2',
          name: 'Alex',
          email: 'alex@snapmart.test',
          role: AppRole.user,
          addresses: [addr1],
          promoAlerts: false,
          pushOrderUpdates: true,
        ),
      );

      await state.updateAddress(addr1.copyWith(city: 'Seattle', zipCode: '98101'));
      expect(state.currentUser?.addresses.length, 1);
      expect(state.currentUser?.addresses.first.city, 'Seattle');
      expect(state.currentUser?.addresses.first.zipCode, '98101');

      state.emitPushNotification(
        title: 'Flash Promo',
        body: '20% off today',
        isPromo: true,
      );
      expect(state.notifications, isEmpty);

      state.emitPushNotification(
        title: 'Order Update',
        body: 'Your order is packed',
        isPromo: false,
      );
      expect(state.notifications.length, 1);
      expect(state.notifications.first.title, 'Order Update');
    },
  );

  test('Validators.phone rejects invalid/dummy numbers & accepts real ones', () {
    expect(Validators.phone('', required: true), isNotNull);
    expect(Validators.phone('12345', required: true), isNotNull);
    expect(Validators.phone('abc1234567', required: true), isNotNull);
    expect(Validators.phone('123+4567890', required: true), isNotNull);
    expect(Validators.phone('9999999999', required: true), isNotNull);
    expect(Validators.phone('0000000000', required: true), isNotNull);
    expect(Validators.phone('1234567890', required: true), isNotNull);
    expect(Validators.phone('+1 415 555 0192', required: true), isNull);
    expect(Validators.phone('9825012345', required: true), isNull);
  });

  test('2FA checkout OTP rejects arbitrary 6-digit codes', () async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState(enableFirebase: false);
    addTearDown(state.dispose);

    await state.updateUserProfile(
      const AppUser(
        uid: 'u-2fa',
        name: 'Sam',
        email: 'sam@snapmart.test',
        role: AppRole.user,
      ),
    );
    await state.requestTwoFactorEmailOtp();

    expect(state.verifyTwoFactorEmailOtp('482910'), isNotNull);
    expect(state.verifyTwoFactorEmailOtp('111111'), isNotNull);
    expect(state.verifyTwoFactorEmailOtp('000000'), isNotNull);
    expect(state.verifyTwoFactorEmailOtp('123456'), contains('Resend Code'));
  });

  testWidgets('HomeScreen omits theme buttons and 24/7 Help button', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState(enableFirebase: false);
    addTearDown(state.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: MaterialApp(
          theme: AppTheme.buildTheme(StoreThemeStyle.softMinimalistClay, false),
          home: Scaffold(
            body: HomeScreen(
              onOpenSearch: ({startVoice = false, startImage = false}) {},
              onOpenCart: () {},
              onOpenNotifications: () {},
              onOpenSupport: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.palette_outlined), findsNothing);
    expect(find.byIcon(Icons.dark_mode_rounded), findsNothing);
    expect(find.byIcon(Icons.light_mode_rounded), findsNothing);
    expect(find.text('24/7 Help'), findsNothing);
  });

  test(
    'AppState updates Email OTP config and returns explicit setup error when unconfigured',
    () async {
      SharedPreferences.setMockInitialValues({});
      final state = AppState(enableFirebase: false);
      addTearDown(state.dispose);
      await Future<void>.delayed(Duration.zero);

      await state.updateUserProfile(
        const AppUser(
          uid: 'u-otp-cfg',
          name: 'Sam',
          email: 'sam@snapmart.test',
          role: AppRole.user,
        ),
      );
      expect(state.isEmailOtpConfigured, true);

      await state.updateEmailOtpSettings(
        webhookUrl: '',
        emailJsServiceId: '',
        emailJsTemplateId: '',
        emailJsPublicKey: '',
      );
      expect(state.isEmailOtpConfigured, false);
      final missingRes = await state.requestTwoFactorEmailOtp();
      expect(missingRes.emailQueued, false);
      expect(missingRes.error, contains('Email sender not connected yet'));

      await state.updateEmailOtpSettings(
        webhookUrl: 'https://script.google.com/macros/u/1/s/demo/exec',
        emailJsServiceId: '',
        emailJsTemplateId: '',
        emailJsPublicKey: '',
      );
      expect(state.isEmailOtpConfigured, true);
      expect(
        state.emailOtpWebhookUrl,
        'https://script.google.com/macros/s/demo/exec',
      );
    },
  );

  test('Product galleryUrls deduplicates, variant swatches & compare work', () async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState(enableFirebase: false);
    addTearDown(state.dispose);
    await Future<void>.delayed(Duration.zero);

    final p1 = Product(
      id: 'g-1',
      name: 'Alpha Headphones',
      brand: 'SnapMart',
      category: 'Tech & Gaming',
      description: 'Wireless ANC headphones',
      price: 100,
      imageUrl: 'https://example.com/main.jpg',
      galleryUrls: const [
        'https://example.com/main.jpg',
        'https://example.com/side.jpg',
      ],
      variants: const ['Obsidian Black', 'Cobalt Blue'],
      createdAt: DateTime.now(),
    );
    final p2 = p1.copyWith(id: 'g-2', name: 'Beta Watch');
    final p3 = p1.copyWith(id: 'g-3', name: 'Gamma Speaker');

    expect(p1.allGalleryUrls, [
      'https://example.com/main.jpg',
      'https://example.com/side.jpg',
    ]);
    expect(resolveVariantSwatchColor('Obsidian Black'), isNotNull);
    expect(resolveVariantSwatchColor('Cobalt Blue'), isNotNull);
    expect(resolveVariantSwatchColor('Standard'), isNull);

    await state.upsertProduct(p1);
    await state.upsertProduct(p2);
    await state.upsertProduct(p3);

    expect(state.toggleCompare(p1), isNull);
    expect(state.toggleCompare(p2), isNull);
    expect(state.comparedProducts.length, 2);
    expect(state.toggleCompare(p3), isNotNull);
    state.clearCompare();
    expect(state.comparedProducts, isEmpty);
  });

  test(
    'Loyalty points earn on delivery, redeem/cancel cleanly, restock notifies, & invoice PDF builds',
    () async {
      SharedPreferences.setMockInitialValues({});
      final state = AppState(enableFirebase: false);
      addTearDown(state.dispose);
      await Future<void>.delayed(Duration.zero);

      const address = ShippingAddress(
        id: 'addr-rw',
        label: 'Home',
        fullName: 'Rewards Tester',
        phone: '9825012345',
        street: '10 Park Ave',
        city: 'Austin',
        zipCode: '78701',
        isDefault: true,
      );
      await state.updateUserProfile(
        const AppUser(
          uid: 'u-rw',
          name: 'Rewards Tester',
          email: 'rewards@snapmart.test',
          role: AppRole.user,
          addresses: [address],
          rewardPoints: 100, // Worth $5.00
        ),
      );

      final item = Product(
        id: 'rw-1',
        name: 'SnapMart Studio Lamp',
        brand: 'SnapMart',
        category: 'Home & Living',
        description: 'Warm ambient LED desk lamp',
        price: 50,
        imageUrl: 'https://example.com/lamp.jpg',
        stock: 0,
        createdAt: DateTime.now(),
      );
      await state.upsertProduct(item);

      // Subscribe to restock alert when 0 stock, then restock via quickAdjustStock
      await state.toggleRestockAlert(item.id);
      expect(state.hasRestockAlert(item.id), true);
      await state.quickAdjustStock(item.id, 5);
      expect(state.hasRestockAlert(item.id), false);
      expect(state.notifications.first.title, contains('Back in Stock'));

      // Redeem points at checkout -> capped at 50% of ₹50 (25 pts = ₹25 off)
      state.addToCart(state.products.firstWhere((p) => p.id == item.id));
      final orderRes = await state.placeOrder(
        address: address,
        paymentMethod: 'Card',
        expressDelivery: false,
        redeemPoints: true,
      );
      expect(orderRes.error, isNull);
      final order = orderRes.order!;
      expect(order.pointsRedeemed, 25);
      expect(order.pointsDiscount, 25.0);
      expect(state.userRewardPoints, 75);

      // Deliver order -> earns (order.total / 100).floor() loyalty points
      await state.advanceOrderStatus(order.id, OrderStatus.delivered);
      expect(state.userRewardPoints, 75 + (order.total / 100).floor());

      // Generate Invoice PDF bytes
      final pdfBytes = await buildOrderInvoicePdf(order, storeName: 'SnapMart');
      expect(pdfBytes.length, greaterThan(500));
      expect(String.fromCharCodes(pdfBytes.take(5)), '%PDF-');
    },
  );

  testWidgets(
    'AdminDashboardScreen KPI cards are interactive and filter orders',
    (tester) async {
      final state = AppState(enableFirebase: false);
      String? lastFilter;

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: state,
          child: MaterialApp(
            theme: AppTheme.buildTheme(StoreThemeStyle.softMinimalistClay, false),
            home: Scaffold(
              body: AdminDashboardScreen(
                onGoToProducts: () {},
                onGoToOrders: () => lastFilter = 'All',
                onGoToOrdersWithFilter: (f) => lastFilter = f,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap Live Orders -> filters Active
      await tester.tap(find.text('Live Orders'));
      await tester.pump();
      expect(lastFilter, 'Active');

      // Tap Gross Revenue -> opens Revenue Breakdown sheet
      await tester.tap(find.text('Gross Revenue'));
      await tester.pumpAndSettle();
      expect(find.text('Revenue Breakdown'), findsOneWidget);
      expect(find.text('Avg Order Value'), findsOneWidget);
      Navigator.of(tester.element(find.text('Revenue Breakdown'))).pop();
      await tester.pumpAndSettle();

      // Tap Sellers -> opens Sellers Management screen
      await tester.tap(find.text('Sellers'));
      await tester.pumpAndSettle();
      expect(find.text('Sellers Management'), findsOneWidget);
      Navigator.of(tester.element(find.text('Sellers Management'))).pop();
      await tester.pumpAndSettle();

      // Tap Shoppers -> opens Shoppers Directory screen
      await tester.tap(find.text('Shoppers'));
      await tester.pumpAndSettle();
      expect(find.text('Shoppers Directory'), findsOneWidget);
    },
  );

  testWidgets(
    'GlassLevel switches intensity, preserves neutral product stage, and toggles BackdropFilter',
    (tester) async {
      final state = AppState(enableFirebase: false);
      expect(state.glassLevel, GlassLevel.liquid);

      for (final style in StoreThemeStyle.values) {
        for (final isDark in [false, true]) {
          for (final level in GlassLevel.values) {
            final tokens = AppTheme.tokensFor(style, isDark, glassLevel: level);
            expect(tokens.productImageStage, const Color(0xFFF6F7F9));
            expect(tokens.glassLevel, level);
          }
        }
      }

      await state.setGlassLevel(GlassLevel.ultra);
      expect(state.glassLevel, GlassLevel.ultra);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.buildTheme(
            StoreThemeStyle.softMinimalistClay,
            false,
            glassLevel: GlassLevel.ultra,
          ),
          home: const Scaffold(
            body: Stack(
              children: [
                FloatingAmbientBackdrop(subtle: true),
                Center(child: GlassContainer(child: Text('Liquid Glass'))),
              ],
            ),
          ),
        ),
      );
      expect(find.byType(LiquidGlass), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.buildTheme(
            StoreThemeStyle.softMinimalistClay,
            false,
            glassLevel: GlassLevel.off,
          ),
          home: const Scaffold(
            body: Stack(
              children: [
                FloatingAmbientBackdrop(subtle: true),
                Center(child: GlassContainer(child: Text('Solid'))),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(LiquidGlass), findsNothing);
    },
  );

  testWidgets(
    'App formats prices only in native INR with Indian commas and hides currency picker',
    (tester) async {
      final state = AppState(enableFirebase: false);
      expect(state.formatPrice(0), '₹0');
      expect(state.formatPrice(499), '₹499');
      expect(state.formatPrice(8400), '₹8,400');
      expect(state.formatPrice(149999), '₹1,49,999');

      // Even if a legacy user profile has USD stored, formatPrice stays native INR
      await state.updateUserProfile(
        const AppUser(
          uid: 'u-in',
          name: 'Aarav',
          email: 'aarav@example.com',
          role: AppRole.user,
          currency: 'USD',
        ),
      );
      expect(state.formatPrice(499), '₹499');

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: state,
          child: MaterialApp(
            theme: AppTheme.buildTheme(StoreThemeStyle.softMinimalistClay, false),
            home: const Scaffold(body: ProfileSettingsScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Display Currency'), findsNothing);
      expect(find.text('EUR (€)'), findsNothing);
      expect(find.text('USD (\$)'), findsNothing);
    },
  );

  testWidgets(
    'SearchScreen hides category chips while typing and searches all categories',
    (tester) async {
      final state = AppState(enableFirebase: false);
      await state.upsertProduct(
        Product(
          id: 'p-tech',
          name: 'Pro Headset',
          brand: 'Aether',
          category: 'Tech & Gaming',
          description: 'Wireless ANC headphones',
          price: 100,
          imageUrl: '',
          stock: 5,
          createdAt: DateTime.now(),
        ),
      );
      await state.upsertProduct(
        Product(
          id: 'p-fashion',
          name: 'Denim Jacket',
          brand: 'Northline',
          category: 'Fashion',
          description: 'Classic blue jacket',
          price: 80,
          imageUrl: '',
          stock: 5,
          createdAt: DateTime.now(),
        ),
      );

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: state,
          child: MaterialApp(
            theme: AppTheme.buildTheme(StoreThemeStyle.softMinimalistClay, false),
            home: const Scaffold(body: SearchScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Initially chips are visible
      expect(find.widgetWithText(ChoiceChip, 'Tech & Gaming'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'Fashion'), findsOneWidget);

      // Select Tech & Gaming chip
      await tester.tap(find.widgetWithText(ChoiceChip, 'Tech & Gaming'));
      await tester.pumpAndSettle();
      expect(find.text('Pro Headset'), findsOneWidget);
      expect(find.text('Denim Jacket'), findsNothing);

      // Type "Jacket" -> chips disappear, tune button stays, finds Fashion item across all categories
      await tester.enterText(find.byType(TextField), 'Jacket');
      await tester.pumpAndSettle();
      expect(find.widgetWithText(ChoiceChip, 'Tech & Gaming'), findsNothing);
      expect(find.widgetWithText(ChoiceChip, 'Fashion'), findsNothing);
      expect(find.byIcon(Icons.tune_rounded), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(ProductCard),
          matching: find.text('Denim Jacket'),
        ),
        findsOneWidget,
      );

      // Clear search -> chips return
      await tester.tap(find.byIcon(Icons.clear_rounded));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(ChoiceChip, 'Tech & Gaming'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'Fashion'), findsOneWidget);
    },
  );

  testWidgets(
    'Per-user cart/wishlist isolation, multi-photo review, share link, cart popup, SupportScreen & sign-out dialog',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final state = AppState(enableFirebase: false);
      final prod = Product(
        id: 'prod-share-1',
        name: 'Glass Speaker',
        brand: 'Aura',
        category: 'Tech & Gaming',
        description: 'Hi-Fi speaker',
        price: 100,
        imageUrl: '',
        stock: 5,
        createdAt: DateTime.now(),
      );
      await state.upsertProduct(prod);

      // User A adds to cart & wishlist -> popup triggered
      await state.updateUserProfile(
        const AppUser(
          uid: 'user-A',
          name: 'User A',
          email: 'a@example.com',
          role: AppRole.user,
        ),
      );
      state.toggleWishlist(prod.id);
      state.addToCart(prod);
      expect(state.wishlistCount, 1);
      expect(state.cartCount, 1);
      expect(state.activeCartPopup?.product.id, prod.id);
      state.dismissCartPopup();
      expect(state.activeCartPopup, isNull);

      // Sign out -> clears cart & wishlist so a new account starts clean
      await state.signOut();
      expect(state.wishlistCount, 0);
      expect(state.cartCount, 0);

      // Share URL matches hosted deep link format
      expect(
        state.productShareUrl(prod.id),
        'https://ecommerce69-5a7ad.web.app/product/prod-share-1',
      );

      // Multi-photo review deduplicates legacy photoBase64
      final rev = ProductReview(
        id: 'r1',
        productId: prod.id,
        userId: 'user-A',
        userName: 'User A',
        rating: 5,
        comment: 'Great sound!',
        createdAt: DateTime.now(),
        photoBase64: 'AAA',
        photosBase64: const ['AAA', 'BBB'],
      );
      expect(rev.allPhotosBase64, ['AAA', 'BBB']);

      // SupportScreen has no Call or Email Ticket tabs
      await state.updateUserProfile(
        const AppUser(
          uid: 'user-B',
          name: 'User B',
          email: 'b@example.com',
          role: AppRole.user,
        ),
      );
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: state,
          child: MaterialApp(
            theme: AppTheme.buildTheme(StoreThemeStyle.softMinimalistClay, false),
            home: const SupportScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Call'), findsNothing);
      expect(find.text('Email Ticket'), findsNothing);
      expect(find.text('AI Assistant & Live Specialist Chat'), findsOneWidget);

      // ProfileSettingsScreen sign-out asks confirmation
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: state,
          child: MaterialApp(
            theme: AppTheme.buildTheme(StoreThemeStyle.softMinimalistClay, false),
            home: const Scaffold(body: ProfileSettingsScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Sign Out'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sign Out'));
      await tester.pumpAndSettle();
      expect(find.text('Sign Out?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(state.currentUser, isNotNull);
    },
  );

  test(
    'Reviews can be edited and deleted by owner only within 24 hours',
    () async {
      final state = AppState(enableFirebase: false);
      final prod = Product(
        id: 'p-rev-24h',
        name: 'Minimal Mug',
        brand: 'ClayCo',
        category: 'Home & Living',
        description: 'Ceramic mug',
        price: 20,
        imageUrl: '',
        stock: 10,
        reviewCount: 0,
        rating: 0,
        createdAt: DateTime.now(),
      );
      await state.upsertProduct(prod);

      await state.updateUserProfile(
        const AppUser(
          uid: 'author-1',
          name: 'Priya',
          email: 'priya@example.com',
          role: AppRole.user,
        ),
      );
      await state.addProductReview(
        productId: prod.id,
        rating: 4,
        comment: 'Nice mug for morning tea!',
      );
      final created = state.reviewsForProduct(prod.id).single;
      expect(state.canModifyReview(created), true);
      expect(state.liveProductFor(prod).reviewCount, 1);
      expect(state.liveProductFor(prod).rating, 4.0);

      // Edit review -> updates rating, comment, isEdited, preserves createdAt
      final editErr = await state.updateProductReview(
        reviewId: created.id,
        rating: 5,
        comment: 'Updated: absolutely love this mug!',
        photosBase64: const ['IMG1'],
      );
      expect(editErr, isNull);
      final updated = state.reviewsForProduct(prod.id).single;
      expect(updated.isEdited, true);
      expect(updated.rating, 5);
      expect(updated.comment, 'Updated: absolutely love this mug!');
      expect(updated.allPhotosBase64, ['IMG1']);
      expect(updated.createdAt, created.createdAt);
      expect(state.liveProductFor(prod).rating, 5.0);
      expect(state.liveProductFor(prod).reviewCount, 1);

      // Another user cannot edit or delete it
      await state.updateUserProfile(
        const AppUser(
          uid: 'other-2',
          name: 'Rohan',
          email: 'rohan@example.com',
          role: AppRole.user,
        ),
      );
      expect(state.canModifyReview(updated), false);
      expect(
        await state.updateProductReview(
          reviewId: updated.id,
          rating: 1,
          comment: 'Hacked review!',
          photosBase64: const [],
        ),
        isNotNull,
      );
      expect(await state.deleteProductReview(updated.id), isNotNull);

      // Switch back to author and delete within 24h
      await state.updateUserProfile(
        const AppUser(
          uid: 'author-1',
          name: 'Priya',
          email: 'priya@example.com',
          role: AppRole.user,
        ),
      );
      final delErr = await state.deleteProductReview(updated.id);
      expect(delErr, isNull);
      expect(state.reviewsForProduct(prod.id), isEmpty);
      expect(state.liveProductFor(prod).reviewCount, 0);

      // Expired review (>24h old) cannot be modified
      final oldReview = ProductReview(
        id: 'old-1',
        productId: prod.id,
        userId: 'author-1',
        userName: 'Priya',
        rating: 5,
        comment: 'Old review',
        createdAt: DateTime.now().subtract(const Duration(hours: 25)),
      );
      expect(oldReview.isWithinEditWindow, false);
      expect(oldReview.editTimeRemaining, Duration.zero);
      expect(state.canModifyReview(oldReview), false);
    },
  );

  test(
    'SnapMart Wallet credits on return approval/cancel, guards double refund, and pays full/partial orders',
    () async {
      final state = AppState(enableFirebase: false);
      const addr = ShippingAddress(
        id: 'addr-w',
        label: 'Home',
        fullName: 'Meera',
        phone: '+91 98765 43210',
        street: '12 MG Road',
        city: 'Pune',
        zipCode: '411001',
        isDefault: true,
      );
      await state.updateUserProfile(
        const AppUser(
          uid: 'wallet-user',
          name: 'Meera',
          email: 'meera@example.com',
          role: AppRole.user,
          addresses: [addr],
        ),
      );
      final item = Product(
        id: 'p-wallet',
        name: 'Wireless Charger',
        brand: 'Volt',
        category: 'Tech & Gaming',
        description: 'Fast Qi2 pad',
        price: 100,
        imageUrl: '',
        stock: 10,
        createdAt: DateTime.now(),
      );
      await state.upsertProduct(item);

      // Order 1: buy & return to SnapMart Wallet
      state.addToCart(item);
      final res1 = await state.placeOrder(
        address: addr,
        paymentMethod: 'Card',
        expressDelivery: false,
      );
      final o1 = res1.order!;
      await state.requestOrderReturn(
        orderId: o1.id,
        type: ReturnType.returnItem,
        reason: 'Changed my mind',
        details: '',
        refundToWallet: true,
      );
      expect(state.userWalletBalance, 0.0); // Not credited until admin approves!

      await state.approveAndRefundReturn(o1.id);
      expect(state.userWalletBalance, closeTo(o1.total, 0.01));
      expect(state.userWalletTransactions.length, 1);
      expect(state.userWalletTransactions.first.isCredit, true);

      // Calling approveAndRefundReturn twice MUST NOT double credit
      await state.approveAndRefundReturn(o1.id);
      expect(state.userWalletBalance, closeTo(o1.total, 0.01));

      // Order 2: pay 100% using SnapMart Wallet
      state.addToCart(state.liveProductFor(item));
      final res2 = await state.placeOrder(
        address: addr,
        paymentMethod: 'Card',
        expressDelivery: false,
        useWallet: true,
      );
      final o2 = res2.order!;
      expect(o2.walletUsed, closeTo(o2.total, 0.01));
      expect(o2.amountDue, closeTo(0.0, 0.01));
      expect(o2.paymentMethod, 'SnapMart Wallet');
      expect(state.userWalletBalance, closeTo(0.0, 0.01));
      expect(state.userWalletTransactions.first.isCredit, false);

      // Cancel Order 2 -> wallet refunded immediately
      await state.cancelOrder(o2.id, refundToWallet: false);
      expect(state.userWalletBalance, closeTo(o2.walletUsed, 0.01));

      // Build PDF receipt with wallet line item
      final pdfBytes = await buildOrderInvoicePdf(o2, storeName: 'SnapMart');
      expect(String.fromCharCodes(pdfBytes.take(5)), '%PDF-');
    },
  );

  testWidgets(
    'UserShell back navigation walks tab history and prompts Exit on Home',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final state = AppState(enableFirebase: false);
      await state.updateUserProfile(
        const AppUser(
          uid: 'nav-user',
          name: 'Kiran',
          email: 'kiran@example.com',
          role: AppRole.user,
        ),
      );

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: state,
          child: MaterialApp(
            theme: AppTheme.buildTheme(StoreThemeStyle.softMinimalistClay, false),
            home: const UserShell(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Home -> Wishlist -> Profile
      await tester.tap(find.text('Wishlist').first);
      await tester.pumpAndSettle();
      expect(find.text('Saved Wishlist'), findsOneWidget);

      await tester.tap(find.text('Profile').first);
      await tester.pumpAndSettle();
      expect(find.text('Appearance & Theme Studio'), findsOneWidget);

      // Back -> returns to Wishlist
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Saved Wishlist'), findsOneWidget);

      // Back -> returns to Home
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Hey, Kiran'), findsOneWidget);

      // Back on Home -> shows Exit SnapMart? dialog; Cancel stays in app
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Exit SnapMart?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Exit SnapMart?'), findsNothing);
      expect(find.text('Hey, Kiran'), findsOneWidget);
    },
  );

  test(
    'Multi-vendor marketplace: seller approval, product moderation, commission split & payout',
    () async {
      final state = AppState(enableFirebase: false);
      await state.updateCommissionSettings(
        defaultRate: 0.10,
        categoryRates: const {'Fashion': 0.15},
      );

      // Seed 3 approved sellers + 9 approved + 1 pending item
      await state.replaceWithSampleSellersAndProducts();
      expect(state.allSellers.length, 3);
      expect(state.products.length, 9); // only approved visible to shoppers
      expect(state.pendingApprovalProducts.length, 1);

      // Admin approves the pending item -> now 10 approved items visible
      final pendingProd = state.pendingApprovalProducts.single;
      await state.approveProduct(pendingProd.id);
      expect(state.products.length, 10);
      expect(state.pendingApprovalProducts, isEmpty);

      // Multi-seller checkout: 1 Tech item (10% fee) + 1 Fashion item (15% fee)
      const addr = ShippingAddress(
        id: 'a-mp',
        label: 'Home',
        fullName: 'Riya',
        phone: '+91 98765 00001',
        street: '10 Park St',
        city: 'Kolkata',
        zipCode: '700016',
        isDefault: true,
      );
      await state.updateUserProfile(
        const AppUser(
          uid: 'buyer-1',
          name: 'Riya',
          email: 'riya@example.com',
          role: AppRole.user,
          addresses: [addr],
        ),
      );
      final tech = state.products.firstWhere((p) => p.category == 'Tech & Gaming');
      final fashion = state.products.firstWhere((p) => p.category == 'Fashion');
      state.addToCart(tech);
      state.addToCart(fashion);

      final res = await state.placeOrder(
        address: addr,
        paymentMethod: 'Card',
        expressDelivery: false,
      );
      expect(res.error, isNull);
      expect(state.sellerOrders.length, 2);

      final techSO = state.sellerOrders.firstWhere(
        (o) => o.sellerId == tech.sellerId,
      );
      final fashionSO = state.sellerOrders.firstWhere(
        (o) => o.sellerId == fashion.sellerId,
      );
      expect(techSO.id, isNot(equals(fashionSO.id)));
      expect(techSO.commissionAmount, closeTo(tech.price * 0.10, 0.05));
      expect(fashionSO.commissionAmount, closeTo(fashion.price * 0.15, 0.05));
      expect(
        state.totalPlatformCommission,
        closeTo(techSO.commissionAmount + fashionSO.commissionAmount, 0.05),
      );

      // Seller delivers order -> stays Pending during return window,
      // then moves to Available once Completed (with verified bank details).
      await state.updateUserProfile(
        const AppUser(
          uid: 'seller-kinetix',
          name: 'Aarav Mehta',
          email: 'kinetix@snapmart.in',
          role: AppRole.seller,
          shopName: 'Kinetix Electronics',
          sellerStatus: SellerApprovalStatus.approved,
          sellerPendingBalance: 10000,
          bankHolderName: 'Kinetix Electronics',
          bankAccountNumber: '123456789012',
          bankIfsc: 'HDFC0001234',
          bankVerified: true,
        ),
      );
      await state.updateSellerOrderStatus(
        techSO.id,
        status: OrderStatus.delivered,
      );
      expect(state.currentUser!.sellerBalance, 0.0);

      await state.updateSellerOrderStatus(
        techSO.id,
        status: OrderStatus.completed,
      );
      expect(
        state.currentUser!.sellerBalance,
        closeTo(techSO.sellerNetAmount, 0.05),
      );

      // Seller requests payout -> deducted from available balance
      final payErr = await state.requestSellerPayout(
        amount: 500,
        upiOrBank: 'kinetix@okaxis',
      );
      expect(payErr, isNull);
      expect(state.payoutRequests.length, 1);
      expect(state.payoutRequests.first.status, PayoutStatus.pending);

      // Admin marks payout paid with bank reference
      await state.markPayoutPaid(
        state.payoutRequests.first.id,
        bankReference: 'UTR123456',
      );
      expect(state.payoutRequests.first.status, PayoutStatus.paid);
      expect(state.payoutRequests.first.bankReference, 'UTR123456');
    },
  );

  testWidgets(
    'LiquidTouchSurface stretches on drag, fires onTap, and springs back to rest',
    (tester) async {
      var tapped = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.buildTheme(StoreThemeStyle.softMinimalistClay, false),
          home: Scaffold(
            body: Center(
              child: LiquidTouchSurface(
                mode: LiquidTouchMode.pill,
                onTap: () => tapped++,
                child: const SizedBox(
                  width: 120,
                  height: 48,
                  child: Center(child: Text('Cancel')),
                ),
              ),
            ),
          ),
        ),
      );

      final center = tester.getCenter(find.text('Cancel'));
      final gesture = await tester.startGesture(center);
      await tester.pump(const Duration(milliseconds: 80));
      await gesture.moveBy(const Offset(-40, 0));
      await tester.pump(const Duration(milliseconds: 80));

      final transformDuring = tester.widget<Transform>(
        find.descendant(
          of: find.byType(LiquidTouchSurface),
          matching: find.byType(Transform),
        ),
      );
      expect(transformDuring.transform.storage[12], lessThan(-1.0)); // shifted left
      expect(transformDuring.transform.storage[0], greaterThan(1.05)); // stretched X

      await gesture.up();
      await tester.pumpAndSettle();

      final transformAfter = tester.widget<Transform>(
        find.descendant(
          of: find.byType(LiquidTouchSurface),
          matching: find.byType(Transform),
        ),
      );
      expect(transformAfter.transform.storage[12], closeTo(0.0, 0.05));
      expect(transformAfter.transform.storage[0], closeTo(1.0, 0.05));

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(tapped, 1);
    },
  );

  testWidgets(
    'AuthScreen organizes Shopper & Seller role switcher and 2-step Seller registration',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => AppState(enableFirebase: false),
          child: MaterialApp(
            theme: AppTheme.buildTheme(StoreThemeStyle.softMinimalistClay, false),
            home: const AuthScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Switch role to Seller
      await tester.tap(find.text('Seller'));
      await tester.pumpAndSettle();
      expect(find.text('Continue with Google'), findsNothing);
      expect(find.text('Seller Sign In'), findsOneWidget);
      expect(find.text('Register Shop'), findsOneWidget);

      // Open 2-step Register Shop wizard
      await tester.tap(find.text('Register Shop'));
      await tester.pumpAndSettle();
      expect(find.text('Account'), findsOneWidget);
      expect(find.text('Shop & Payout'), findsOneWidget);
      expect(find.text('Owner Full Name'), findsOneWidget);

      // Cannot advance with empty Step 1
      final continueBtn = find.widgetWithText(
        ElevatedButton,
        'Continue to Shop Details',
      );
      await tester.ensureVisible(continueBtn);
      await tester.tap(continueBtn);
      await tester.pumpAndSettle();
      expect(find.text('Full name is required'), findsOneWidget);
      expect(find.text('Business / Shop Name'), findsNothing);

      // Fill Step 1 and advance to Step 2
      final ownerField = find.widgetWithText(TextFormField, 'Owner Full Name');
      await tester.ensureVisible(ownerField);
      await tester.enterText(ownerField, 'Aarav Mehta');
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Seller Email Address'),
        'aarav@shop.in',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Business Phone'),
        '+91 98204 51729',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'StrongPass@1',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Confirm Password'),
        'StrongPass@1',
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(continueBtn);
      await tester.pumpAndSettle();
      await tester.tap(continueBtn);
      await tester.pumpAndSettle();

      expect(find.text('Business / Shop Name'), findsOneWidget);
      expect(find.text('Submit Application'), findsOneWidget);

      // Going back preserves Step 1 values
      await tester.ensureVisible(find.text('Back'));
      await tester.tap(find.text('Back'));
      await tester.pumpAndSettle();
      expect(find.text('Aarav Mehta'), findsOneWidget);
      expect(find.text('aarav@shop.in'), findsOneWidget);
    },
  );

  testWidgets(
    'AdminSellerAnalyticsScreen displays Leaderboard, Portfolio trend chart, and side-by-side Compare',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final state = AppState(enableFirebase: false);
      await state.updateCommissionSettings(
        defaultRate: 0.10,
        categoryRates: const {'Fashion': 0.15},
      );
      await state.replaceWithSampleSellersAndProducts();

      const addr = ShippingAddress(
        id: 'a-sa',
        label: 'Home',
        fullName: 'Riya',
        phone: '+91 98204 51729',
        street: '10 Park St',
        city: 'Kolkata',
        zipCode: '700016',
        isDefault: true,
      );
      await state.updateUserProfile(
        const AppUser(
          uid: 'buyer-sa',
          name: 'Riya',
          email: 'riya@example.com',
          role: AppRole.user,
          addresses: [addr],
        ),
      );
      final tech =
          state.products.firstWhere((p) => p.category == 'Tech & Gaming');
      final fashion = state.products.firstWhere((p) => p.category == 'Fashion');
      state.addToCart(tech, showPopup: false);
      state.addToCart(fashion, showPopup: false);
      await state.placeOrder(
        address: addr,
        paymentMethod: 'Card',
        expressDelivery: false,
      );
      addTearDown(state.dispose);

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: state,
          child: MaterialApp(
            theme: AppTheme.buildTheme(StoreThemeStyle.softMinimalistClay, false),
            home: const AdminSellerAnalyticsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Leaderboard tab
      expect(find.text('Seller Portfolio Analytics'), findsOneWidget);
      expect(find.text('Total GMV'), findsOneWidget);
      expect(find.text('Avg AOV'), findsOneWidget);
      expect(find.text('#1'), findsOneWidget);
      expect(find.text('Kinetix Electronics'), findsOneWidget);

      // Portfolio tab
      await tester.tap(find.text('Portfolio'));
      await tester.pumpAndSettle();
      expect(find.text('Gross Sales (GMV)'), findsOneWidget);
      expect(find.text('Admin Commission'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('7-Day Revenue Trend'),
        220,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      expect(find.text('7-Day Revenue Trend'), findsOneWidget);
      expect(find.byType(AnimatedRevenueChart), findsOneWidget);

      // Compare tab
      await tester.tap(find.text('Compare'));
      await tester.pumpAndSettle();
      expect(find.text('Seller A'), findsOneWidget);
      expect(find.text('Seller B'), findsOneWidget);
      expect(find.text('Average Order Value (AOV)'), findsOneWidget);
      // Let transient order push-notification timer flush cleanly.
      await tester.pump(const Duration(seconds: 5));
    },
  );

  test(
    'PushNotificationService sanitizes user topics and AppState validates Push Worker setup',
    () async {
      expect(
        PushNotificationService.userTopic('uid:abc/123+test@mail'),
        'user_uid_abc_123_test_mail',
      );
      expect(
        PushNotificationService.userTopic('seller-kinetix'),
        'user_seller-kinetix',
      );

      final state = AppState(enableFirebase: false);
      expect(state.isPushWorkerConfigured, isFalse);

      final unconfiguredErr = await state.sendTestPushNotification();
      expect(unconfiguredErr, contains('not configured'));

      await state.updatePushWorkerSettings(
        workerUrl: 'https://snapmart-push-worker.example.workers.dev',
        sharedSecret: 'secret-123',
      );
      expect(state.isPushWorkerConfigured, isTrue);
      expect(
        state.pushWorkerUrl,
        'https://snapmart-push-worker.example.workers.dev',
      );
    },
  );

  testWidgets(
    'SlidingPillNavBar lifts Liquid Glass lens on drag, switches tab on release, and settles flush',
    (tester) async {
      var selected = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.buildTheme(StoreThemeStyle.softMinimalistClay, false),
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 350,
                child: StatefulBuilder(
                  builder: (ctx, setState) => SlidingPillNavBar(
                    selectedIndex: selected,
                    onTap: (i) => setState(() => selected = i),
                    items: const [
                      NavPillItem(
                        icon: Icons.home_outlined,
                        activeIcon: Icons.home_rounded,
                        label: 'Home',
                      ),
                      NavPillItem(
                        icon: Icons.search_rounded,
                        activeIcon: Icons.search_rounded,
                        label: 'Search',
                      ),
                      NavPillItem(
                        icon: Icons.local_shipping_outlined,
                        activeIcon: Icons.local_shipping_rounded,
                        label: 'Orders',
                      ),
                      NavPillItem(
                        icon: Icons.favorite_border_rounded,
                        activeIcon: Icons.favorite_rounded,
                        label: 'Wishlist',
                      ),
                      NavPillItem(
                        icon: Icons.person_outline_rounded,
                        activeIcon: Icons.person_rounded,
                        label: 'Profile',
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final barRect = tester.getRect(find.byType(SlidingPillNavBar));
      final start = Offset(barRect.left + 35, barRect.center.dy); // Home
      final g = await tester.startGesture(start);
      await tester.pump(const Duration(milliseconds: 120));
      await g.moveBy(const Offset(140, 0)); // Drag to Orders (index 2)
      await tester.pump(const Duration(milliseconds: 120));
      await g.up();
      await tester.pumpAndSettle();

      expect(selected, 2);

      // Direct tap on Profile (index 4) still switches cleanly
      await tester.tap(find.text('Profile').first);
      await tester.pumpAndSettle();
      expect(selected, 4);

      // Hold & slight vertical pull on active Profile tab stays on Profile cleanly
      final profilePos = Offset(barRect.right - 35, barRect.center.dy);
      final hold = await tester.startGesture(profilePos);
      await tester.pump(const Duration(milliseconds: 140));
      await hold.moveBy(const Offset(2, -10));
      await tester.pump(const Duration(milliseconds: 100));
      await hold.up();
      await tester.pumpAndSettle();
      expect(selected, 4);

      // Drag from rightmost Profile (index 4) all the way to leftmost Home (index 0)
      final dragBack = await tester.startGesture(profilePos);
      await tester.pump(const Duration(milliseconds: 80));
      await dragBack.moveTo(Offset(barRect.left + 35, barRect.center.dy));
      await tester.pump(const Duration(milliseconds: 120));
      await dragBack.up();
      await tester.pumpAndSettle();
      expect(selected, 0);

      // Tap back to Profile, then tap Home (reverse tap-lift path)
      await tester.tap(find.text('Profile').first);
      await tester.pump(const Duration(milliseconds: 60));
      await tester.pumpAndSettle();
      expect(selected, 4);

      await tester.tap(find.text('Home').first);
      await tester.pump(const Duration(milliseconds: 60));
      await tester.pumpAndSettle();
      expect(selected, 0);
    },
  );

  testWidgets(
    'SquashSwitch swells into Liquid Glass thumb on drag, toggles cleanly, and supports tap',
    (tester) async {
      var val = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.buildTheme(StoreThemeStyle.softMinimalistClay, false),
          home: Scaffold(
            body: Center(
              child: StatefulBuilder(
                builder: (_, setState) => SquashSwitch(
                  value: val,
                  onChanged: (next) => setState(() => val = next),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap toggles ON cleanly
      await tester.tap(find.byType(SquashSwitch));
      await tester.pumpAndSettle();
      expect(val, isTrue);

      // Drag left toggles OFF cleanly
      final rect = tester.getRect(find.byType(SquashSwitch));
      final g = await tester.startGesture(Offset(rect.right - 12, rect.center.dy));
      await tester.pump(const Duration(milliseconds: 100));
      await g.moveBy(const Offset(-36, 0));
      await tester.pump(const Duration(milliseconds: 80));
      await g.up();
      await tester.pumpAndSettle();
      expect(val, isFalse);

      // Inside SquashSwitchListTile, tapping the text label MUST NOT toggle
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.buildTheme(StoreThemeStyle.softMinimalistClay, false),
          home: Scaffold(
            body: StatefulBuilder(
              builder: (_, setState) => SquashSwitchListTile(
                title: const Text('Dark Mode'),
                value: val,
                onChanged: (next) => setState(() => val = next),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dark Mode'));
      await tester.pumpAndSettle();
      expect(val, isFalse);

      // Tapping the switch button itself toggles cleanly
      await tester.tap(find.byType(SquashSwitch));
      await tester.pumpAndSettle();
      expect(val, isTrue);
    },
  );
}
