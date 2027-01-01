import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

enum StoreThemeStyle {
  softMinimalistClay,
  midnightNeon,
  neoBrutalistPop,
  freshOrganicBotanical,
  sunsetBerry,
  peachBlushGradient,
  editorialMistGraffiti,
  sageElegance,
}

enum GlassLevel {
  off,
  subtle,
  liquid,
  ultra,
}

extension GlassLevelX on GlassLevel {
  String get label {
    switch (this) {
      case GlassLevel.off:
        return 'Off';
      case GlassLevel.subtle:
        return 'Subtle';
      case GlassLevel.liquid:
        return 'Liquid';
      case GlassLevel.ultra:
        return 'Ultra';
    }
  }

  String get subtitle {
    switch (this) {
      case GlassLevel.off:
        return 'Solid clean surfaces (max battery saving)';
      case GlassLevel.subtle:
        return 'Delicate airy frost & soft sheen';
      case GlassLevel.liquid:
        return 'Apple Liquid Glass • crisp blur & specular rim';
      case GlassLevel.ultra:
        return 'Deep vivid glassmorphism & strong refraction';
    }
  }

  double get strength {
    switch (this) {
      case GlassLevel.off:
        return 0.0;
      case GlassLevel.subtle:
        return 0.45;
      case GlassLevel.liquid:
        return 0.80;
      case GlassLevel.ultra:
        return 1.0;
    }
  }

  double get blurSigma {
    switch (this) {
      case GlassLevel.off:
        return 0.0;
      case GlassLevel.subtle:
        return 12.0;
      case GlassLevel.liquid:
        return 22.0;
      case GlassLevel.ultra:
        return 30.0;
    }
  }
}

extension StoreThemeStyleX on StoreThemeStyle {
  String get label {
    switch (this) {
      case StoreThemeStyle.midnightNeon:
        return 'Midnight Neon';
      case StoreThemeStyle.softMinimalistClay:
        return 'Soft Minimalist & Clay';
      case StoreThemeStyle.neoBrutalistPop:
        return 'Neo-Brutalist Pop';
      case StoreThemeStyle.freshOrganicBotanical:
        return 'Fresh Organic & Botanical';
      case StoreThemeStyle.sunsetBerry:
        return 'Sunset Berry Gradient';
      case StoreThemeStyle.peachBlushGradient:
        return 'Peach Blush Gradient';
      case StoreThemeStyle.editorialMistGraffiti:
        return 'Editorial Mist';
      case StoreThemeStyle.sageElegance:
        return 'Sage Elegance';
    }
  }

  String get subtitle {
    switch (this) {
      case StoreThemeStyle.midnightNeon:
        return 'Luxury & Tech • Sleek & Futuristic';
      case StoreThemeStyle.softMinimalistClay:
        return 'Fashion & Lifestyle • Warm & Editorial';
      case StoreThemeStyle.neoBrutalistPop:
        return 'Indie & Youth • Bold & Tactile';
      case StoreThemeStyle.freshOrganicBotanical:
        return 'Groceries & Wellness • Calm & Natural';
      case StoreThemeStyle.sunsetBerry:
        return 'Unified Brand • Calm Stage, Bold Gradient';
      case StoreThemeStyle.peachBlushGradient:
        return 'Soft Peach & Plum • Solid Cards, Bold Buy';
      case StoreThemeStyle.editorialMistGraffiti:
        return 'Minimalist Gradient • Subtle Street Graffiti';
      case StoreThemeStyle.sageElegance:
        return 'Premium Minimal Luxury • Sage & Champagne';
    }
  }

  bool get prefersDarkByDefault => this == StoreThemeStyle.midnightNeon;

  Color get previewPrimary {
    switch (this) {
      case StoreThemeStyle.midnightNeon:
        return const Color(0xFFC6FF00);
      case StoreThemeStyle.softMinimalistClay:
        return const Color(0xFFD96B43);
      case StoreThemeStyle.neoBrutalistPop:
        return const Color(0xFF2563EB);
      case StoreThemeStyle.freshOrganicBotanical:
        return const Color(0xFF14532D);
      case StoreThemeStyle.sunsetBerry:
        return const Color(0xFFBE185D);
      case StoreThemeStyle.peachBlushGradient:
        return const Color(0xFFBE185D);
      case StoreThemeStyle.editorialMistGraffiti:
        return const Color(0xFF0F766E);
      case StoreThemeStyle.sageElegance:
        return const Color(0xFF68785A);
    }
  }

  LinearGradient? get previewGradient {
    switch (this) {
      case StoreThemeStyle.sunsetBerry:
        return const LinearGradient(
          colors: [Color(0xFFC2410C), Color(0xFFBE185D)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
      case StoreThemeStyle.peachBlushGradient:
        return const LinearGradient(
          colors: [Color(0xFFFFD8BE), Color(0xFFFCE4EF), Color(0xFFBE185D)],
          stops: [0.0, 0.55, 1.0],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        );
      case StoreThemeStyle.editorialMistGraffiti:
        return const LinearGradient(
          colors: [Color(0xFF111827), Color(0xFF0F766E), Color(0xFF5EEAD4)],
          stops: [0.0, 0.6, 1.0],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
      case StoreThemeStyle.sageElegance:
        return const LinearGradient(
          colors: [Color(0xFF68785A), Color(0xFFA3AE8D), Color(0xFFC8B78F)],
          stops: [0.0, 0.55, 1.0],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
      default:
        return null;
    }
  }

  Color get previewBackground {
    switch (this) {
      case StoreThemeStyle.midnightNeon:
        return const Color(0xFF121212);
      case StoreThemeStyle.softMinimalistClay:
        return const Color(0xFFFAF9F6);
      case StoreThemeStyle.neoBrutalistPop:
        return const Color(0xFFFFFDF7);
      case StoreThemeStyle.freshOrganicBotanical:
        return const Color(0xFFF2F8F5);
      case StoreThemeStyle.sunsetBerry:
        return const Color(0xFFFBF8F6);
      case StoreThemeStyle.peachBlushGradient:
        return const Color(0xFFFFF1E6);
      case StoreThemeStyle.editorialMistGraffiti:
        return const Color(0xFFF7F8F5);
      case StoreThemeStyle.sageElegance:
        return const Color(0xFFF7F8F3);
    }
  }
}

@immutable
class StoreThemeTokens extends ThemeExtension<StoreThemeTokens> {
  const StoreThemeTokens({
    required this.style,
    required this.background,
    required this.surfaceCard,
    required this.surfaceSubtle,
    required this.buyActionColor,
    required this.buyActionForeground,
    required this.secondaryAccent,
    required this.textPrimary,
    required this.textMuted,
    required this.ratingBadgeColor,
    required this.borderColor,
    required this.borderWidth,
    required this.hardShadowOffset,
    required this.cardRadius,
    required this.buttonRadius,
    required this.glassColor,
    required this.glassBorderColor,
    required this.glassHighlight,
    required this.productImageStage,
    this.buyGradient,
    this.backgroundGradient,
    this.authBackgroundGradient,
    this.preferSolidCards = false,
    this.hasGraffitiBackdrop = false,
    this.glassLevel = GlassLevel.liquid,
  });

  final StoreThemeStyle style;
  final Color background;
  final Color surfaceCard;
  final Color surfaceSubtle;
  final Color buyActionColor;
  final Color buyActionForeground;
  final Color secondaryAccent;
  final Color textPrimary;
  final Color textMuted;
  final Color ratingBadgeColor;
  final Color borderColor;
  final double borderWidth;
  final Offset hardShadowOffset;
  final double cardRadius;
  final double buttonRadius;
  final Color glassColor;
  final Color glassBorderColor;
  final Color glassHighlight;
  final Color productImageStage;
  /// Optional gradient used ONLY on buy buttons, offer banners & discount badges.
  final LinearGradient? buyGradient;
  /// Optional soft top-to-bottom page background gradient for product listings & app shells.
  final LinearGradient? backgroundGradient;
  /// Optional slightly richer top-to-bottom gradient for splash, login & onboarding screens.
  final LinearGradient? authBackgroundGradient;
  /// Keeps content & product cards solid so products and prices remain crisp over gradients/graffiti.
  final bool preferSolidCards;
  /// Enables a lightweight, ultra-subtle minimalist street-graffiti backdrop layer.
  final bool hasGraffitiBackdrop;
  final GlassLevel glassLevel;

  bool get isBrutalist => style == StoreThemeStyle.neoBrutalistPop;
  bool get glassEnabled => glassLevel != GlassLevel.off;
  double get glassStrength => glassLevel.strength;
  double get glassBlurSigma => glassLevel.blurSigma;

  /// Continuous 0.0 (light) -> 1.0 (dark) factor derived from background
  /// luminance so glass alphas & specular rims morph smoothly with zero pop.
  double get darkFactor =>
      (1.0 - (background.computeLuminance() / 0.85)).clamp(0.0, 1.0);

  @override
  StoreThemeTokens copyWith({
    StoreThemeStyle? style,
    Color? background,
    Color? surfaceCard,
    Color? surfaceSubtle,
    Color? buyActionColor,
    Color? buyActionForeground,
    Color? secondaryAccent,
    Color? textPrimary,
    Color? textMuted,
    Color? ratingBadgeColor,
    Color? borderColor,
    double? borderWidth,
    Offset? hardShadowOffset,
    double? cardRadius,
    double? buttonRadius,
    Color? glassColor,
    Color? glassBorderColor,
    Color? glassHighlight,
    Color? productImageStage,
    LinearGradient? buyGradient,
    LinearGradient? backgroundGradient,
    LinearGradient? authBackgroundGradient,
    bool? preferSolidCards,
    bool? hasGraffitiBackdrop,
    GlassLevel? glassLevel,
  }) {
    return StoreThemeTokens(
      style: style ?? this.style,
      background: background ?? this.background,
      surfaceCard: surfaceCard ?? this.surfaceCard,
      surfaceSubtle: surfaceSubtle ?? this.surfaceSubtle,
      buyActionColor: buyActionColor ?? this.buyActionColor,
      buyActionForeground: buyActionForeground ?? this.buyActionForeground,
      secondaryAccent: secondaryAccent ?? this.secondaryAccent,
      textPrimary: textPrimary ?? this.textPrimary,
      textMuted: textMuted ?? this.textMuted,
      ratingBadgeColor: ratingBadgeColor ?? this.ratingBadgeColor,
      borderColor: borderColor ?? this.borderColor,
      borderWidth: borderWidth ?? this.borderWidth,
      hardShadowOffset: hardShadowOffset ?? this.hardShadowOffset,
      cardRadius: cardRadius ?? this.cardRadius,
      buttonRadius: buttonRadius ?? this.buttonRadius,
      glassColor: glassColor ?? this.glassColor,
      glassBorderColor: glassBorderColor ?? this.glassBorderColor,
      glassHighlight: glassHighlight ?? this.glassHighlight,
      productImageStage: productImageStage ?? this.productImageStage,
      buyGradient: buyGradient ?? this.buyGradient,
      backgroundGradient: backgroundGradient ?? this.backgroundGradient,
      authBackgroundGradient:
          authBackgroundGradient ?? this.authBackgroundGradient,
      preferSolidCards: preferSolidCards ?? this.preferSolidCards,
      hasGraffitiBackdrop: hasGraffitiBackdrop ?? this.hasGraffitiBackdrop,
      glassLevel: glassLevel ?? this.glassLevel,
    );
  }

  @override
  StoreThemeTokens lerp(ThemeExtension<StoreThemeTokens>? other, double t) {
    if (other is! StoreThemeTokens) return this;
    return StoreThemeTokens(
      style: t < 0.5 ? style : other.style,
      background: Color.lerp(background, other.background, t)!,
      surfaceCard: Color.lerp(surfaceCard, other.surfaceCard, t)!,
      surfaceSubtle: Color.lerp(surfaceSubtle, other.surfaceSubtle, t)!,
      buyActionColor: Color.lerp(buyActionColor, other.buyActionColor, t)!,
      buyActionForeground: Color.lerp(
        buyActionForeground,
        other.buyActionForeground,
        t,
      )!,
      secondaryAccent: Color.lerp(secondaryAccent, other.secondaryAccent, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      ratingBadgeColor: Color.lerp(
        ratingBadgeColor,
        other.ratingBadgeColor,
        t,
      )!,
      borderColor: Color.lerp(borderColor, other.borderColor, t)!,
      borderWidth: borderWidth + (other.borderWidth - borderWidth) * t,
      hardShadowOffset: Offset.lerp(
        hardShadowOffset,
        other.hardShadowOffset,
        t,
      )!,
      cardRadius: cardRadius + (other.cardRadius - cardRadius) * t,
      buttonRadius: buttonRadius + (other.buttonRadius - buttonRadius) * t,
      glassColor: Color.lerp(glassColor, other.glassColor, t)!,
      glassBorderColor: Color.lerp(
        glassBorderColor,
        other.glassBorderColor,
        t,
      )!,
      glassHighlight: Color.lerp(glassHighlight, other.glassHighlight, t)!,
      productImageStage: Color.lerp(
        productImageStage,
        other.productImageStage,
        t,
      )!,
      buyGradient: LinearGradient.lerp(buyGradient, other.buyGradient, t),
      backgroundGradient:
          LinearGradient.lerp(backgroundGradient, other.backgroundGradient, t),
      authBackgroundGradient: LinearGradient.lerp(
        authBackgroundGradient,
        other.authBackgroundGradient,
        t,
      ),
      preferSolidCards: t < 0.5 ? preferSolidCards : other.preferSolidCards,
      hasGraffitiBackdrop:
          t < 0.5 ? hasGraffitiBackdrop : other.hasGraffitiBackdrop,
      glassLevel: t < 0.5 ? glassLevel : other.glassLevel,
    );
  }
}

class AppTheme {
  static final Map<(StoreThemeStyle, bool, GlassLevel), ThemeData> _themeCache =
      {};

  static StoreThemeTokens tokensFor(
    StoreThemeStyle style,
    bool isDark, {
    GlassLevel glassLevel = GlassLevel.liquid,
  }) {
    // Universal Rule: keep product photo stage neutral so product colors look accurate.
    const neutralStage = Color(0xFFF6F7F9);

    switch (style) {
      case StoreThemeStyle.midnightNeon:
        if (isDark) {
          return StoreThemeTokens(
            style: StoreThemeStyle.midnightNeon,
            background: const Color(0xFF0E1014),
            surfaceCard: const Color(0xFF1A1D24),
            surfaceSubtle: const Color(0xFF252A33),
            buyActionColor: const Color(0xFFC6FF00),
            buyActionForeground: const Color(0xFF121212),
            secondaryAccent: const Color(0xFF00E5FF),
            textPrimary: const Color(0xFFF5F5F5),
            textMuted: const Color(0xFFA0A8B5),
            ratingBadgeColor: const Color(0xFFF59E0B),
            borderColor: const Color(0xFF2F3540),
            borderWidth: 1,
            hardShadowOffset: Offset.zero,
            cardRadius: 20,
            buttonRadius: 15,
            glassColor: const Color(0x731C212A),
            glassBorderColor: const Color(0x52FFFFFF),
            glassHighlight: const Color(0x4000E5FF),
            productImageStage: neutralStage,
            glassLevel: glassLevel,
          );
        }
        return StoreThemeTokens(
          style: StoreThemeStyle.midnightNeon,
          background: const Color(0xFFEEF3FA),
          surfaceCard: const Color(0xFFFFFFFF),
          surfaceSubtle: const Color(0xFFE3ECF6),
          buyActionColor: const Color(0xFF00B8D4),
          buyActionForeground: const Color(0xFF0B1117),
          secondaryAccent: const Color(0xFF65A30D),
          textPrimary: const Color(0xFF111827),
          textMuted: const Color(0xFF5C6675),
          ratingBadgeColor: const Color(0xFFF59E0B),
          borderColor: const Color(0xFFD5E0EC),
          borderWidth: 1,
          hardShadowOffset: Offset.zero,
          cardRadius: 20,
          buttonRadius: 15,
          glassColor: const Color(0x99FFFFFF),
          glassBorderColor: const Color(0xCCFFFFFF),
          glassHighlight: const Color(0x3800B8D4),
          productImageStage: neutralStage,
          glassLevel: glassLevel,
        );

      case StoreThemeStyle.softMinimalistClay:
        if (isDark) {
          return StoreThemeTokens(
            style: StoreThemeStyle.softMinimalistClay,
            background: const Color(0xFF151311),
            surfaceCard: const Color(0xFF221E1B),
            surfaceSubtle: const Color(0xFF2D2723),
            buyActionColor: const Color(0xFFD96B43),
            buyActionForeground: const Color(0xFFFFFFFF),
            secondaryAccent: const Color(0xFFE7C7B2),
            textPrimary: const Color(0xFFF5F3EF),
            textMuted: const Color(0xFFACA59E),
            ratingBadgeColor: const Color(0xFFF59E0B),
            borderColor: const Color(0xFF38322C),
            borderWidth: 1,
            hardShadowOffset: Offset.zero,
            cardRadius: 20,
            buttonRadius: 15,
            glassColor: const Color(0x7526211D),
            glassBorderColor: const Color(0x42FFFFFF),
            glassHighlight: const Color(0x36FFD4BD),
            productImageStage: neutralStage,
            glassLevel: glassLevel,
          );
        }
        return StoreThemeTokens(
          style: StoreThemeStyle.softMinimalistClay,
          background: const Color(0xFFF5F2EC),
          surfaceCard: const Color(0xFFFFFFFF),
          surfaceSubtle: const Color(0xFFEDE8DF),
          buyActionColor: const Color(0xFFD96B43),
          buyActionForeground: const Color(0xFFFFFFFF),
          secondaryAccent: const Color(0xFF18181B),
          textPrimary: const Color(0xFF1F2937),
          textMuted: const Color(0xFF636B78),
          ratingBadgeColor: const Color(0xFFF59E0B),
          borderColor: const Color(0xFFE2DBD0),
          borderWidth: 1,
          hardShadowOffset: Offset.zero,
          cardRadius: 20,
          buttonRadius: 15,
          glassColor: const Color(0x9CFFFFFF),
          glassBorderColor: const Color(0xDEFFFFFF),
          glassHighlight: const Color(0x42FFE9DC),
          productImageStage: neutralStage,
          glassLevel: glassLevel,
        );

      case StoreThemeStyle.neoBrutalistPop:
        if (isDark) {
          return StoreThemeTokens(
            style: StoreThemeStyle.neoBrutalistPop,
            background: const Color(0xFF141122),
            surfaceCard: const Color(0xFF211C35),
            surfaceSubtle: const Color(0xFF2E274A),
            buyActionColor: const Color(0xFFFF4D4D),
            buyActionForeground: const Color(0xFFFFFFFF),
            secondaryAccent: const Color(0xFFC084FC),
            textPrimary: const Color(0xFFFFFDF7),
            textMuted: const Color(0xFFC4B5FD),
            ratingBadgeColor: const Color(0xFFFACC15),
            borderColor: const Color(0xFFFFFDF7),
            borderWidth: 2,
            hardShadowOffset: const Offset(4, 4),
            cardRadius: 14,
            buttonRadius: 12,
            glassColor: const Color(0x9E211C35),
            glassBorderColor: const Color(0xE6FFFDF7),
            glassHighlight: const Color(0x3BC084FC),
            productImageStage: neutralStage,
            glassLevel: glassLevel,
          );
        }
        return StoreThemeTokens(
          style: StoreThemeStyle.neoBrutalistPop,
          background: const Color(0xFFFAF6EE),
          surfaceCard: const Color(0xFFFFFFFF),
          surfaceSubtle: const Color(0xFFF3E8FF),
          buyActionColor: const Color(0xFF2563EB),
          buyActionForeground: const Color(0xFFFFFFFF),
          secondaryAccent: const Color(0xFFFF4D4D),
          textPrimary: const Color(0xFF000000),
          textMuted: const Color(0xFF374151),
          ratingBadgeColor: const Color(0xFFFACC15),
          borderColor: const Color(0xFF000000),
          borderWidth: 2,
          hardShadowOffset: const Offset(4, 4),
          cardRadius: 14,
          buttonRadius: 12,
          glassColor: const Color(0xA8FFFFFF),
          glassBorderColor: const Color(0xFF000000),
          glassHighlight: const Color(0x3360A5FA),
          productImageStage: neutralStage,
          glassLevel: glassLevel,
        );

      case StoreThemeStyle.freshOrganicBotanical:
        if (isDark) {
          return StoreThemeTokens(
            style: StoreThemeStyle.freshOrganicBotanical,
            background: const Color(0xFF0B1812),
            surfaceCard: const Color(0xFF16281E),
            surfaceSubtle: const Color(0xFF1E3629),
            buyActionColor: const Color(0xFF10B981),
            buyActionForeground: const Color(0xFF062317),
            secondaryAccent: const Color(0xFF34D399),
            textPrimary: const Color(0xFFECFDF5),
            textMuted: const Color(0xFF9CA8A2),
            ratingBadgeColor: const Color(0xFFF59E0B),
            borderColor: const Color(0xFF244032),
            borderWidth: 1,
            hardShadowOffset: Offset.zero,
            cardRadius: 20,
            buttonRadius: 15,
            glassColor: const Color(0x73152A1F),
            glassBorderColor: const Color(0x47FFFFFF),
            glassHighlight: const Color(0x3634D399),
            productImageStage: neutralStage,
            glassLevel: glassLevel,
          );
        }
        return StoreThemeTokens(
          style: StoreThemeStyle.freshOrganicBotanical,
          background: const Color(0xFFEAF3EE),
          surfaceCard: const Color(0xFFFFFFFF),
          surfaceSubtle: const Color(0xFFDCEBE3),
          buyActionColor: const Color(0xFF14532D),
          buyActionForeground: const Color(0xFFFFFFFF),
          secondaryAccent: const Color(0xFF10B981),
          textPrimary: const Color(0xFF111827),
          textMuted: const Color(0xFF5D6A64),
          ratingBadgeColor: const Color(0xFFF59E0B),
          borderColor: const Color(0xFFCEE0D6),
          borderWidth: 1,
          hardShadowOffset: Offset.zero,
          cardRadius: 20,
          buttonRadius: 15,
          glassColor: const Color(0x9CFFFFFF),
          glassBorderColor: const Color(0xDEFFFFFF),
          glassHighlight: const Color(0x3D6EE7B7),
          productImageStage: neutralStage,
          glassLevel: glassLevel,
        );

      case StoreThemeStyle.sunsetBerry:
        const lightBuy = LinearGradient(
          colors: [Color(0xFFC2410C), Color(0xFFBE185D)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
        const darkBuy = LinearGradient(
          colors: [Color(0xFFFB923C), Color(0xFFF472B6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
        if (isDark) {
          return StoreThemeTokens(
            style: StoreThemeStyle.sunsetBerry,
            background: const Color(0xFF140F12),
            surfaceCard: const Color(0xFF211A1E),
            surfaceSubtle: const Color(0xFF2D2329),
            buyActionColor: const Color(0xFFF9A8D4),
            buyActionForeground: const Color(0xFF1A0B10),
            secondaryAccent: const Color(0xFFFB923C),
            textPrimary: const Color(0xFFF8F1F3),
            textMuted: const Color(0xFFB3A3AA),
            ratingBadgeColor: const Color(0xFFF59E0B),
            borderColor: const Color(0xFF3D3037),
            borderWidth: 1,
            hardShadowOffset: Offset.zero,
            cardRadius: 20,
            buttonRadius: 15,
            glassColor: const Color(0x7A241C21),
            glassBorderColor: const Color(0x45F9A8D4),
            glassHighlight: const Color(0x2BF472B6),
            productImageStage: neutralStage,
            buyGradient: darkBuy,
            glassLevel: glassLevel,
          );
        }
        return StoreThemeTokens(
          style: StoreThemeStyle.sunsetBerry,
          background: const Color(0xFFFBF8F6),
          surfaceCard: const Color(0xFFFFFFFF),
          surfaceSubtle: const Color(0xFFF4EDEA),
          buyActionColor: const Color(0xFFBE185D),
          buyActionForeground: const Color(0xFFFFFFFF),
          secondaryAccent: const Color(0xFFC2410C),
          textPrimary: const Color(0xFF1C1418),
          textMuted: const Color(0xFF6B5D63),
          ratingBadgeColor: const Color(0xFFF59E0B),
          borderColor: const Color(0xFFEADFDB),
          borderWidth: 1,
          hardShadowOffset: Offset.zero,
          cardRadius: 20,
          buttonRadius: 15,
          glassColor: const Color(0xA3FFFFFF),
          glassBorderColor: const Color(0xE8FFFFFF),
          glassHighlight: const Color(0x38F472B6),
          productImageStage: neutralStage,
          buyGradient: lightBuy,
          glassLevel: glassLevel,
        );

      case StoreThemeStyle.peachBlushGradient:
        const lightBuy = LinearGradient(
          colors: [Color(0xFFC2410C), Color(0xFFBE185D)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
        const darkBuy = LinearGradient(
          colors: [Color(0xFFFB923C), Color(0xFFF472B6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
        const lightBg = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFF1E6), Color(0xFFFDF0F5)],
        );
        const darkBg = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1F1311), Color(0xFF160E19)],
        );
        const lightAuthBg = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFE4D1), Color(0xFFFCE4EF)],
        );
        const darkAuthBg = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF2A1612), Color(0xFF1F1026)],
        );
        if (isDark) {
          return StoreThemeTokens(
            style: StoreThemeStyle.peachBlushGradient,
            background: const Color(0xFF1F1311),
            surfaceCard: const Color(0xFF211A1E),
            surfaceSubtle: const Color(0xFF2D2329),
            buyActionColor: const Color(0xFFF9A8D4),
            buyActionForeground: const Color(0xFF1A0B10),
            secondaryAccent: const Color(0xFFFB923C),
            textPrimary: const Color(0xFFF8F1F3),
            textMuted: const Color(0xFFB3A3AA),
            ratingBadgeColor: const Color(0xFFF59E0B),
            borderColor: const Color(0xFF3D3037),
            borderWidth: 1,
            hardShadowOffset: Offset.zero,
            cardRadius: 20,
            buttonRadius: 15,
            glassColor: const Color(0x88211A1E),
            glassBorderColor: const Color(0x45F9A8D4),
            glassHighlight: const Color(0x26F472B6),
            productImageStage: neutralStage,
            buyGradient: darkBuy,
            backgroundGradient: darkBg,
            authBackgroundGradient: darkAuthBg,
            preferSolidCards: true,
            glassLevel: glassLevel,
          );
        }
        return StoreThemeTokens(
          style: StoreThemeStyle.peachBlushGradient,
          background: const Color(0xFFFFF1E6),
          surfaceCard: const Color(0xFFFFFFFF),
          surfaceSubtle: const Color(0xFFF7ECE6),
          buyActionColor: const Color(0xFFBE185D),
          buyActionForeground: const Color(0xFFFFFFFF),
          secondaryAccent: const Color(0xFFC2410C),
          textPrimary: const Color(0xFF1C1418),
          textMuted: const Color(0xFF6B5D63),
          ratingBadgeColor: const Color(0xFFF59E0B),
          borderColor: const Color(0xFFEADFDB),
          borderWidth: 1,
          hardShadowOffset: Offset.zero,
          cardRadius: 20,
          buttonRadius: 15,
          glassColor: const Color(0xC2FFFFFF),
          glassBorderColor: const Color(0xF0FFFFFF),
          glassHighlight: const Color(0x2EFCE4EF),
          productImageStage: neutralStage,
          buyGradient: lightBuy,
          backgroundGradient: lightBg,
          authBackgroundGradient: lightAuthBg,
          preferSolidCards: true,
          glassLevel: glassLevel,
        );

      case StoreThemeStyle.editorialMistGraffiti:
        const lightBuy = LinearGradient(
          colors: [Color(0xFF111827), Color(0xFF0F766E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
        const darkBuy = LinearGradient(
          colors: [Color(0xFF5EEAD4), Color(0xFFA7F3D0)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
        const lightBg = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF7F8F5), Color(0xFFEAF0EE)],
        );
        const darkBg = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0D1116), Color(0xFF131B20)],
        );
        const lightAuthBg = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFEEF1EB), Color(0xFFDCE7E4)],
        );
        const darkAuthBg = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0A0D12), Color(0xFF102026)],
        );
        if (isDark) {
          return StoreThemeTokens(
            style: StoreThemeStyle.editorialMistGraffiti,
            background: const Color(0xFF0D1116),
            surfaceCard: const Color(0xFF171D24),
            surfaceSubtle: const Color(0xFF1F2731),
            buyActionColor: const Color(0xFF5EEAD4),
            buyActionForeground: const Color(0xFF091316),
            secondaryAccent: const Color(0xFF2DD4BF),
            textPrimary: const Color(0xFFF3F4F6),
            textMuted: const Color(0xFF9CA3AF),
            ratingBadgeColor: const Color(0xFFF59E0B),
            borderColor: const Color(0xFF27323E),
            borderWidth: 1,
            hardShadowOffset: Offset.zero,
            cardRadius: 20,
            buttonRadius: 15,
            glassColor: const Color(0x88171D24),
            glassBorderColor: const Color(0x3D5EEAD4),
            glassHighlight: const Color(0x222DD4BF),
            productImageStage: neutralStage,
            buyGradient: darkBuy,
            backgroundGradient: darkBg,
            authBackgroundGradient: darkAuthBg,
            preferSolidCards: true,
            hasGraffitiBackdrop: true,
            glassLevel: glassLevel,
          );
        }
        return StoreThemeTokens(
          style: StoreThemeStyle.editorialMistGraffiti,
          background: const Color(0xFFF7F8F5),
          surfaceCard: const Color(0xFFFFFFFF),
          surfaceSubtle: const Color(0xFFEDF1EF),
          buyActionColor: const Color(0xFF0F766E),
          buyActionForeground: const Color(0xFFFFFFFF),
          secondaryAccent: const Color(0xFF0D9488),
          textPrimary: const Color(0xFF111827),
          textMuted: const Color(0xFF64748B),
          ratingBadgeColor: const Color(0xFFF59E0B),
          borderColor: const Color(0xFFE1E7E4),
          borderWidth: 1,
          hardShadowOffset: Offset.zero,
          cardRadius: 20,
          buttonRadius: 15,
          glassColor: const Color(0xC2FFFFFF),
          glassBorderColor: const Color(0xF0FFFFFF),
          glassHighlight: const Color(0x260F766E),
          productImageStage: neutralStage,
          buyGradient: lightBuy,
          backgroundGradient: lightBg,
          authBackgroundGradient: lightAuthBg,
          preferSolidCards: true,
          hasGraffitiBackdrop: true,
          glassLevel: glassLevel,
        );

      case StoreThemeStyle.sageElegance:
        if (isDark) {
          return StoreThemeTokens(
            style: StoreThemeStyle.sageElegance,
            background: const Color(0xFF141A16),
            surfaceCard: const Color(0xFF1C251E),
            surfaceSubtle: const Color(0xFF252F27),
            buyActionColor: const Color(0xFFB8C7A5),
            buyActionForeground: const Color(0xFF141A16),
            secondaryAccent: const Color(0xFFD5BD91),
            textPrimary: const Color(0xFFEDF1E8),
            textMuted: const Color(0xFFA6B09F),
            ratingBadgeColor: const Color(0xFFE5BC61),
            borderColor: const Color(0xFF3B493B),
            borderWidth: 1,
            hardShadowOffset: Offset.zero,
            cardRadius: 16,
            buttonRadius: 14,
            glassColor: const Color(0x901C251E),
            glassBorderColor: const Color(0x45B8C7A5),
            glassHighlight: const Color(0x26D5BD91),
            productImageStage: neutralStage,
            preferSolidCards: true,
            glassLevel: glassLevel,
          );
        }
        return StoreThemeTokens(
          style: StoreThemeStyle.sageElegance,
          background: const Color(0xFFF7F8F3),
          surfaceCard: const Color(0xFFFFFFFF),
          surfaceSubtle: const Color(0xFFF0F2EA),
          buyActionColor: const Color(0xFF68785A),
          buyActionForeground: const Color(0xFFFFFFFF),
          secondaryAccent: const Color(0xFFC8B78F),
          textPrimary: const Color(0xFF202820),
          textMuted: const Color(0xFF777E73),
          ratingBadgeColor: const Color(0xFFD6A63C),
          borderColor: const Color(0xFFDCE2D5),
          borderWidth: 1,
          hardShadowOffset: Offset.zero,
          cardRadius: 16,
          buttonRadius: 14,
          glassColor: const Color(0xB8FFFFFF),
          glassBorderColor: const Color(0xE8DCE2D5),
          glassHighlight: const Color(0x28C8B78F),
          productImageStage: neutralStage,
          preferSolidCards: true,
          glassLevel: glassLevel,
        );
    }
  }

  static ThemeData buildTheme(
    StoreThemeStyle style,
    bool isDark, {
    GlassLevel glassLevel = GlassLevel.liquid,
  }) {
    final key = (style, isDark, glassLevel);
    final cached = _themeCache[key];
    if (cached != null) return cached;

    final t = tokensFor(style, isDark, glassLevel: glassLevel);
    final brightness = isDark ? Brightness.dark : Brightness.light;
    final baseTextTheme = ThemeData(brightness: brightness).textTheme;

    String? fontFamily;
    try {
      switch (style) {
        case StoreThemeStyle.midnightNeon:
          fontFamily = GoogleFonts.spaceGrotesk().fontFamily;
          break;
        case StoreThemeStyle.softMinimalistClay:
          fontFamily = GoogleFonts.plusJakartaSans().fontFamily;
          break;
        case StoreThemeStyle.neoBrutalistPop:
          fontFamily = GoogleFonts.syne().fontFamily;
          break;
        case StoreThemeStyle.freshOrganicBotanical:
          fontFamily = GoogleFonts.nunito().fontFamily;
          break;
        case StoreThemeStyle.sunsetBerry:
          fontFamily = GoogleFonts.plusJakartaSans().fontFamily;
          break;
        case StoreThemeStyle.peachBlushGradient:
          fontFamily = GoogleFonts.plusJakartaSans().fontFamily;
          break;
        case StoreThemeStyle.editorialMistGraffiti:
          fontFamily = GoogleFonts.spaceGrotesk().fontFamily;
          break;
        case StoreThemeStyle.sageElegance:
          fontFamily = GoogleFonts.manrope().fontFamily;
          break;
      }
    } catch (_) {
      fontFamily = null;
    }

    final textTheme = baseTextTheme.apply(
      fontFamily: fontFamily,
      bodyColor: t.textPrimary,
      displayColor: t.textPrimary,
    );

    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: t.buyActionColor,
      onPrimary: t.buyActionForeground,
      secondary: t.secondaryAccent,
      onSecondary: isDark ? Colors.black : Colors.white,
      error: style == StoreThemeStyle.sageElegance
          ? (isDark ? const Color(0xFFF08080) : const Color(0xFFC44747))
          : const Color(0xFFEF4444),
      onError: style == StoreThemeStyle.sageElegance && isDark
          ? const Color(0xFF141A16)
          : Colors.white,
      surface: t.surfaceCard,
      onSurface: t.textPrimary,
    );

    final built = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: fontFamily,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: t.background,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: t.textPrimary,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          color: t.textPrimary,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        color: t.surfaceCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(t.cardRadius),
          side: BorderSide(color: t.borderColor, width: t.borderWidth),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: t.surfaceSubtle,
        hintStyle: TextStyle(
          color: t.textMuted.withValues(alpha: isDark ? 0.62 : 0.68),
          fontWeight: FontWeight.w400,
        ),
        labelStyle: TextStyle(
          color: t.textMuted.withValues(alpha: isDark ? 0.72 : 0.78),
          fontWeight: FontWeight.w400,
        ),
        floatingLabelStyle: TextStyle(
          color: t.buyActionColor,
          fontWeight: FontWeight.w600,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(t.buttonRadius),
          borderSide: BorderSide(color: t.borderColor, width: t.borderWidth),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(t.buttonRadius),
          borderSide: BorderSide(color: t.borderColor, width: t.borderWidth),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(t.buttonRadius),
          borderSide: BorderSide(color: t.buyActionColor, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(t.buttonRadius),
          borderSide: const BorderSide(color: Color(0xFFEF4444), width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: t.buyActionColor,
          foregroundColor: t.buyActionForeground,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(t.buttonRadius),
            side: t.isBrutalist
                ? BorderSide(color: t.borderColor, width: 2)
                : BorderSide.none,
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: t.isBrutalist
            ? t.borderColor
            : (t.glassEnabled
                ? t.surfaceCard.withValues(alpha: isDark ? 0.86 : 0.90)
                : t.surfaceCard),
        contentTextStyle: TextStyle(
          color: t.isBrutalist ? t.surfaceCard : t.textPrimary,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(t.buttonRadius),
          side: BorderSide(color: t.glassEnabled ? t.glassBorderColor : t.borderColor, width: t.borderWidth),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: t.glassEnabled
            ? t.surfaceCard.withValues(
                alpha: isDark
                    ? (0.92 - t.glassStrength * 0.14)
                    : (0.94 - t.glassStrength * 0.10),
              )
            : t.surfaceCard,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          side: BorderSide(
            color: t.glassEnabled ? t.glassBorderColor : t.borderColor,
            width: t.isBrutalist ? 2 : 1,
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: t.glassEnabled
            ? t.surfaceCard.withValues(
                alpha: isDark
                    ? (0.94 - t.glassStrength * 0.12)
                    : (0.96 - t.glassStrength * 0.08),
              )
            : t.surfaceCard,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(t.cardRadius + 4),
          side: BorderSide(
            color: t.glassEnabled ? t.glassBorderColor : t.borderColor,
            width: t.isBrutalist ? 2 : 1.1,
          ),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: t.glassEnabled
            ? t.surfaceCard.withValues(
                alpha: isDark
                    ? (0.86 - t.glassStrength * 0.16)
                    : (0.90 - t.glassStrength * 0.12),
              )
            : t.surfaceCard,
        surfaceTintColor: Colors.transparent,
        elevation: t.isBrutalist ? 0 : 8,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(t.cardRadius),
          side: BorderSide(
            color: t.glassEnabled ? t.glassBorderColor : t.borderColor,
            width: t.isBrutalist ? 2 : 1.1,
          ),
        ),
      ),
      extensions: [t],
    );
    _themeCache[key] = built;
    return built;
  }
}

extension StoreThemeContext on BuildContext {
  StoreThemeTokens get storeTokens =>
      Theme.of(this).extension<StoreThemeTokens>() ??
      AppTheme.tokensFor(StoreThemeStyle.softMinimalistClay, false);
}
