import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'screens/admin/admin_shell.dart';
import 'screens/auth/auth_screen.dart';
import 'screens/user/user_shell.dart';
import 'services/app_state.dart';
import 'theme/app_theme.dart';
import 'widgets/common_widgets.dart';
import 'widgets/motion_kit.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const EcommerceApp());
}

class EcommerceApp extends StatelessWidget {
  const EcommerceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AppState(),
      child: Selector<AppState, ({
        String storeName,
        StoreThemeStyle themeStyle,
        bool isDarkMode,
        GlassLevel glassLevel,
        bool isBootstrapping,
        bool isLoggedIn,
        bool isAdmin,
      })>(
        selector: (_, s) => (
          storeName: s.storeName,
          themeStyle: s.themeStyle,
          isDarkMode: s.isDarkMode,
          glassLevel: s.glassLevel,
          isBootstrapping: s.isBootstrapping,
          isLoggedIn: s.isLoggedIn,
          isAdmin: s.isAdmin,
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
            themeAnimationDuration: const Duration(milliseconds: 380),
            themeAnimationCurve: Curves.easeInOutCubic,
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
