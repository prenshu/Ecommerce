import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

enum StoreThemeStyle {
  softMinimalistClay,
  midnightNeon,
  neoBrutalistPop,
  freshOrganicBotanical,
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
  final GlassLevel glassLevel;

  bool get isBrutalist => style == StoreThemeStyle.neoBrutalistPop;
  bool get glassEnabled => glassLevel != GlassLevel.off;
  double get glassStrength => glassLevel.strength;
  double get glassBlurSigma => glassLevel.blurSigma;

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
      error: const Color(0xFFEF4444),
      onError: Colors.white,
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
        hintStyle: TextStyle(color: t.textMuted),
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
