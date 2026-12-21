import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

enum StoreThemeStyle {
  softMinimalistClay,
  midnightNeon,
  neoBrutalistPop,
  freshOrganicBotanical,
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
    required this.productImageStage,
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
  final Color productImageStage;

  bool get isBrutalist => style == StoreThemeStyle.neoBrutalistPop;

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
    Color? productImageStage,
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
      productImageStage: productImageStage ?? this.productImageStage,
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
      productImageStage: Color.lerp(
        productImageStage,
        other.productImageStage,
        t,
      )!,
    );
  }
}

class AppTheme {
  static StoreThemeTokens tokensFor(StoreThemeStyle style, bool isDark) {
    // Universal Rule: keep product photo stage neutral so product colors look accurate.
    const neutralStage = Color(0xFFF6F7F9);

    switch (style) {
      case StoreThemeStyle.midnightNeon:
        if (isDark) {
          return const StoreThemeTokens(
            style: StoreThemeStyle.midnightNeon,
            background: Color(0xFF121212),
            surfaceCard: Color(0xFF1E1E1E),
            surfaceSubtle: Color(0xFF282828),
            buyActionColor: Color(0xFFC6FF00),
            buyActionForeground: Color(0xFF121212),
            secondaryAccent: Color(0xFF00E5FF),
            textPrimary: Color(0xFFF5F5F5),
            textMuted: Color(0xFF9E9E9E),
            ratingBadgeColor: Color(0xFFF59E0B),
            borderColor: Color(0xFF2F2F2F),
            borderWidth: 1,
            hardShadowOffset: Offset.zero,
            cardRadius: 18,
            buttonRadius: 14,
            glassColor: Color(0xB31E1E1E),
            glassBorderColor: Color(0x3300E5FF),
            productImageStage: neutralStage,
          );
        }
        return const StoreThemeTokens(
          style: StoreThemeStyle.midnightNeon,
          background: Color(0xFFF4F6FA),
          surfaceCard: Color(0xFFFFFFFF),
          surfaceSubtle: Color(0xFFE9EEF5),
          buyActionColor: Color(0xFF00B8D4),
          buyActionForeground: Color(0xFF0B1117),
          secondaryAccent: Color(0xFF65A30D),
          textPrimary: Color(0xFF111827),
          textMuted: Color(0xFF6B7280),
          ratingBadgeColor: Color(0xFFF59E0B),
          borderColor: Color(0xFFE2E8F0),
          borderWidth: 1,
          hardShadowOffset: Offset.zero,
          cardRadius: 18,
          buttonRadius: 14,
          glassColor: Color(0xCCFFFFFF),
          glassBorderColor: Color(0x4D00B8D4),
          productImageStage: neutralStage,
        );

      case StoreThemeStyle.softMinimalistClay:
        if (isDark) {
          return const StoreThemeTokens(
            style: StoreThemeStyle.softMinimalistClay,
            background: Color(0xFF171513),
            surfaceCard: Color(0xFF221F1C),
            surfaceSubtle: Color(0xFF2C2824),
            buyActionColor: Color(0xFFD96B43),
            buyActionForeground: Color(0xFFFFFFFF),
            secondaryAccent: Color(0xFFE7E5E4),
            textPrimary: Color(0xFFF5F3EF),
            textMuted: Color(0xFFA8A29E),
            ratingBadgeColor: Color(0xFFF59E0B),
            borderColor: Color(0xFF35302B),
            borderWidth: 1,
            hardShadowOffset: Offset.zero,
            cardRadius: 16,
            buttonRadius: 14,
            glassColor: Color(0xB8221F1C),
            glassBorderColor: Color(0x26FFFFFF),
            productImageStage: neutralStage,
          );
        }
        return const StoreThemeTokens(
          style: StoreThemeStyle.softMinimalistClay,
          background: Color(0xFFFAF9F6),
          surfaceCard: Color(0xFFFFFFFF),
          surfaceSubtle: Color(0xFFF2EFE9),
          buyActionColor: Color(0xFFD96B43),
          buyActionForeground: Color(0xFFFFFFFF),
          secondaryAccent: Color(0xFF18181B),
          textPrimary: Color(0xFF1F2937),
          textMuted: Color(0xFF6B7280),
          ratingBadgeColor: Color(0xFFF59E0B),
          borderColor: Color(0xFFE7E2DA),
          borderWidth: 1,
          hardShadowOffset: Offset.zero,
          cardRadius: 16,
          buttonRadius: 14,
          glassColor: Color(0xCCFFFFFF),
          glassBorderColor: Color(0x55FFFFFF),
          productImageStage: neutralStage,
        );

      case StoreThemeStyle.neoBrutalistPop:
        if (isDark) {
          return const StoreThemeTokens(
            style: StoreThemeStyle.neoBrutalistPop,
            background: Color(0xFF161324),
            surfaceCard: Color(0xFF211C35),
            surfaceSubtle: Color(0xFF2E274A),
            buyActionColor: Color(0xFFFF4D4D),
            buyActionForeground: Color(0xFFFFFFFF),
            secondaryAccent: Color(0xFFC084FC),
            textPrimary: Color(0xFFFFFDF7),
            textMuted: Color(0xFFC4B5FD),
            ratingBadgeColor: Color(0xFFFACC15),
            borderColor: Color(0xFFFFFDF7),
            borderWidth: 2,
            hardShadowOffset: Offset(4, 4),
            cardRadius: 10,
            buttonRadius: 10,
            glassColor: Color(0xD9211C35),
            glassBorderColor: Color(0xFFFFFDF7),
            productImageStage: neutralStage,
          );
        }
        return const StoreThemeTokens(
          style: StoreThemeStyle.neoBrutalistPop,
          background: Color(0xFFFFFDF7),
          surfaceCard: Color(0xFFFFFFFF),
          surfaceSubtle: Color(0xFFF3E8FF),
          buyActionColor: Color(0xFF2563EB),
          buyActionForeground: Color(0xFFFFFFFF),
          secondaryAccent: Color(0xFFFF4D4D),
          textPrimary: Color(0xFF000000),
          textMuted: Color(0xFF374151),
          ratingBadgeColor: Color(0xFFFACC15),
          borderColor: Color(0xFF000000),
          borderWidth: 2,
          hardShadowOffset: Offset(4, 4),
          cardRadius: 10,
          buttonRadius: 10,
          glassColor: Color(0xE6F3E8FF),
          glassBorderColor: Color(0xFF000000),
          productImageStage: neutralStage,
        );

      case StoreThemeStyle.freshOrganicBotanical:
        if (isDark) {
          return const StoreThemeTokens(
            style: StoreThemeStyle.freshOrganicBotanical,
            background: Color(0xFF0E1B14),
            surfaceCard: Color(0xFF16281E),
            surfaceSubtle: Color(0xFF1E3629),
            buyActionColor: Color(0xFF10B981),
            buyActionForeground: Color(0xFF062317),
            secondaryAccent: Color(0xFF34D399),
            textPrimary: Color(0xFFECFDF5),
            textMuted: Color(0xFF9CA3AF),
            ratingBadgeColor: Color(0xFFF59E0B),
            borderColor: Color(0xFF244032),
            borderWidth: 1,
            hardShadowOffset: Offset.zero,
            cardRadius: 16,
            buttonRadius: 14,
            glassColor: Color(0xBD16281E),
            glassBorderColor: Color(0x3310B981),
            productImageStage: neutralStage,
          );
        }
        return const StoreThemeTokens(
          style: StoreThemeStyle.freshOrganicBotanical,
          background: Color(0xFFF2F8F5),
          surfaceCard: Color(0xFFFFFFFF),
          surfaceSubtle: Color(0xFFE4F1EA),
          buyActionColor: Color(0xFF14532D),
          buyActionForeground: Color(0xFFFFFFFF),
          secondaryAccent: Color(0xFF10B981),
          textPrimary: Color(0xFF111827),
          textMuted: Color(0xFF6B7280),
          ratingBadgeColor: Color(0xFFF59E0B),
          borderColor: Color(0xFFD5E7DD),
          borderWidth: 1,
          hardShadowOffset: Offset.zero,
          cardRadius: 16,
          buttonRadius: 14,
          glassColor: Color(0xD6FFFFFF),
          glassBorderColor: Color(0x5510B981),
          productImageStage: neutralStage,
        );
    }
  }

  static ThemeData buildTheme(StoreThemeStyle style, bool isDark) {
    final t = tokensFor(style, isDark);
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

    return ThemeData(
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
        backgroundColor: t.isBrutalist ? t.borderColor : t.surfaceCard,
        contentTextStyle: TextStyle(
          color: t.isBrutalist ? t.surfaceCard : t.textPrimary,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(t.buttonRadius),
          side: BorderSide(color: t.borderColor, width: t.borderWidth),
        ),
      ),
      extensions: [t],
    );
  }
}

extension StoreThemeContext on BuildContext {
  StoreThemeTokens get storeTokens =>
      Theme.of(this).extension<StoreThemeTokens>() ??
      AppTheme.tokensFor(StoreThemeStyle.softMinimalistClay, false);
}
