import 'dart:async';
import 'package:app_links/app_links.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:provider/provider.dart';
import 'screens/admin/admin_shell.dart';
import 'screens/auth/auth_screen.dart';
import 'screens/seller/seller_pending_screen.dart';
import 'screens/seller/seller_shell.dart';
import 'screens/user/user_shell.dart';
import 'services/app_state.dart';
import 'services/push_service.dart';
import 'theme/app_theme.dart';
import 'widgets/common_widgets.dart';
import 'widgets/motion_kit.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb) {
    try {
      FirebaseMessaging.onBackgroundMessage(snapMartBackgroundMessageHandler);
    } catch (_) {}
    unawaited(LiquidGlass.precache().catchError((_) {}));
  }
  runApp(const EcommerceApp());
}

class EcommerceApp extends StatefulWidget {
  const EcommerceApp({super.key});

  @override
  State<EcommerceApp> createState() => _EcommerceAppState();
}

class _EcommerceAppState extends State<EcommerceApp> {
  final _appState = AppState();
  final _appLinks = AppLinks();
  StreamSubscription<Uri>? _linkSub;

  @override
  void initState() {
    super.initState();
    _initDeepLinks();
  }

  Future<void> _initDeepLinks() async {
    try {
      final initialUri = await _appLinks.getInitialLink();
      if (initialUri != null) {
        _handleIncomingUri(initialUri);
      }
      _linkSub = _appLinks.uriLinkStream.listen(
        _handleIncomingUri,
        onError: (_) {},
      );
    } catch (_) {}
  }

  void _handleIncomingUri(Uri uri) {
    // Supports:
    //   https://ecommerce69-5a7ad.web.app/product/<id>
    //   https://ecommerce69-5a7ad.web.app/?product=<id>
    //   snapmart://product/<id>
    //   snapmart://open (launches app normally)
    final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
    String? productId;
    if (uri.scheme == 'snapmart' && uri.host == 'open') {
      return;
    } else if (uri.scheme == 'snapmart' && uri.host == 'product') {
      if (segments.isNotEmpty) {
        productId = segments.first;
      }
    } else if (segments.length >= 2 && segments[0] == 'product') {
      productId = segments[1];
    } else if (uri.queryParameters.containsKey('product')) {
      productId = uri.queryParameters['product'];
    }
    if (productId != null && productId.trim().isNotEmpty) {
      _appState.setPendingDeepLinkProduct(productId);
    }
  }

  @override
  void dispose() {
    _linkSub?.cancel();
    _appState.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _appState,
      child: Selector<AppState, ({
        String storeName,
        StoreThemeStyle themeStyle,
        bool isDarkMode,
        GlassLevel glassLevel,
        bool isBootstrapping,
        bool isLoggedIn,
        bool isAdmin,
        bool isSeller,
        bool isApprovedSeller,
      })>(
        selector: (_, s) => (
          storeName: s.storeName,
          themeStyle: s.themeStyle,
          isDarkMode: s.isDarkMode,
          glassLevel: s.glassLevel,
          isBootstrapping: s.isBootstrapping,
          isLoggedIn: s.isLoggedIn,
          isAdmin: s.isAdmin,
          isSeller: s.isSeller,
          isApprovedSeller: s.isApprovedSeller,
        ),
        builder: (_, view, _) {
          return MaterialApp(
            title: view.storeName,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.buildTheme(
              view.themeStyle,
              false,
              glassLevel: view.glassLevel,
            ),
            darkTheme: AppTheme.buildTheme(
              view.themeStyle,
              true,
              glassLevel: view.glassLevel,
            ),
            themeMode: view.isDarkMode ? ThemeMode.dark : ThemeMode.light,
            themeAnimationDuration: const Duration(milliseconds: 220),
            themeAnimationCurve: Curves.easeOutCubic,
            builder: (_, child) => ThemeRevealScope(
              child: child ?? const SizedBox.shrink(),
            ),
            home: AnimatedSwitcher(
              duration: const Duration(milliseconds: 420),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: ScaleTransition(
                  scale: Tween<double>(begin: 0.97, end: 1.0).animate(animation),
                  child: child,
                ),
              ),
              child: view.isBootstrapping
                  ? const _SplashScreen(key: ValueKey('splash'))
                  : !view.isLoggedIn
                      ? const AuthScreen(key: ValueKey('auth'))
                      : view.isAdmin
                          ? const AdminShell(key: ValueKey('admin'))
                          : view.isSeller
                              ? (view.isApprovedSeller
                                  ? const SellerShell(key: ValueKey('seller'))
                                  : const SellerPendingScreen(
                                      key: ValueKey('seller-pending'),
                                    ))
                              : const UserShell(key: ValueKey('user')),
            ),
          );
        },
      ),
    );
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.storeTokens;
    return Scaffold(
      body: Stack(
        children: [
          const FloatingAmbientBackdrop(),
          Center(
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.6, end: 1.0),
              duration: const Duration(milliseconds: 650),
              curve: Curves.elasticOut,
              builder: (_, scale, child) =>
                  Transform.scale(scale: scale, child: child),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  PulsingBeacon(
                    size: 108,
                    color: tokens.buyActionColor,
                    child: const SnapMartLogo(size: 80),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'SnapMart',
                    style: TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.5,
                      color: tokens.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: 110,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        minHeight: 4,
                        color: tokens.buyActionColor,
                        backgroundColor: tokens.surfaceSubtle,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
