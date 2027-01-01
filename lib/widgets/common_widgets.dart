import 'dart:convert';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';
import 'motion_kit.dart';

/// Asks the user for confirmation before exiting the app from the Home screen.
Future<void> showExitAppDialog(BuildContext context) async {
  final shouldExit = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Exit SnapMart?'),
      content: const Text('Are you sure you want to exit the app?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFEF4444),
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Exit'),
        ),
      ],
    ),
  );
  if (shouldExit == true) {
    await SystemNavigator.pop();
  }
}

/// Bespoke vector SnapMart emblem: rounded squircle + shopping bag + snap bolt.
class SnapMartLogo extends StatelessWidget {
  const SnapMartLogo({super.key, this.size = 44});

  final double size;

  @override
  Widget build(BuildContext context) {
    final tokens = context.storeTokens;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.28),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [tokens.buyActionColor, tokens.secondaryAccent],
        ),
        border: tokens.isBrutalist
            ? Border.all(color: tokens.borderColor, width: 2)
            : null,
        boxShadow: [
          BoxShadow(
            color: tokens.buyActionColor.withValues(alpha: 0.25),
            blurRadius: size * 0.3,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: CustomPaint(
        painter: _SnapMartLogoPainter(
          bagColor: tokens.buyActionForeground,
          boltColor: tokens.buyActionColor,
        ),
      ),
    );
  }
}

class _SnapMartLogoPainter extends CustomPainter {
  _SnapMartLogoPainter({required this.bagColor, required this.boltColor});

  final Color bagColor;
  final Color boltColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final bagPaint = Paint()
      ..color = bagColor
      ..style = PaintingStyle.fill;
    final handlePaint = Paint()
      ..color = bagColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.075
      ..strokeCap = StrokeCap.round;

    // Handle arc
    final handleRect = Rect.fromLTWH(w * 0.33, h * 0.19, w * 0.34, h * 0.26);
    canvas.drawArc(handleRect, 3.14159, 3.14159, false, handlePaint);

    // Bag body
    final bagRect = RRect.fromRectAndRadius(
      Rect.fromLTRB(w * 0.22, h * 0.33, w * 0.78, h * 0.81),
      Radius.circular(w * 0.09),
    );
    canvas.drawRRect(bagRect, bagPaint);

    // Lightning snap bolt inside bag
    final cx = w * 0.50;
    final cy = h * 0.57;
    final bh = h * 0.30;
    final bw = bh * 0.62;
    final bolt = Path()
      ..moveTo(cx + bw * 0.14, cy - bh * 0.50)
      ..lineTo(cx - bw * 0.45, cy + bh * 0.05)
      ..lineTo(cx - bw * 0.02, cy + bh * 0.05)
      ..lineTo(cx - bw * 0.16, cy + bh * 0.50)
      ..lineTo(cx + bw * 0.45, cy - bh * 0.06)
      ..lineTo(cx + bw * 0.03, cy - bh * 0.06)
      ..close();

    canvas.drawPath(
      bolt,
      Paint()
        ..color = boltColor
        ..style = PaintingStyle.fill,
    );
  }

  @override
  bool shouldRepaint(covariant _SnapMartLogoPainter oldDelegate) =>
      oldDelegate.bagColor != bagColor || oldDelegate.boltColor != boltColor;
}

class GlassContainer extends StatelessWidget {
  const GlassContainer({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius,
    this.blur,
    this.enableBlur = true,
    this.useBackdropGroup = false,
    this.color,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double? borderRadius;
  final double? blur;
  final bool enableBlur;
  final bool useBackdropGroup;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tokens = context.storeTokens;
    final brightness = Theme.of(context).brightness;
    final darkT = tokens.darkFactor;
    final radius = borderRadius ?? tokens.cardRadius;
    final useGlass = tokens.glassEnabled;
    final strength = tokens.glassStrength;
    final effectiveBlur =
        (enableBlur && useGlass) ? (blur ?? tokens.glassBlurSigma) : 0.0;

    // Real Impeller / Flutter GPU optical Liquid Glass (refraction, bevels,
    // frost, directional glint) — auto-falls back to FakeGlass on Web/tests.
    if (effectiveBlur > 0 && !tokens.isBrutalist) {
      final (double tintAmount, double frost) = switch (tokens.glassLevel) {
        GlassLevel.ultra => (0.04, 2.6),
        GlassLevel.liquid => (0.24, 4.5),
        GlassLevel.subtle => (0.56, 6.5),
        GlassLevel.off => (1.0, 0.0),
      };
      final safeTint = color ??
          tokens.glassColor.withValues(
            alpha: lerpDouble(0.10, 0.14, darkT)!,
          );
      final shapeRadius = radius >= 500 ? 34.0 : radius;
      final shape = LiquidRoundedSuperellipse(borderRadius: shapeRadius);

      return RepaintBoundary(
        child: CustomPaint(
          painter: _OuterGlassShadowPainter(
            radius: shapeRadius,
            shadowColor: Colors.black.withValues(
              alpha: lerpDouble(0.10, 0.34, darkT)!,
            ),
            blurSigma: 14,
            offset: const Offset(0, 7),
          ),
          child: LiquidGlass.withOwnLayer(
            shape: shape,
            useBackdropGroup:
                useBackdropGroup && BackdropGroup.of(context) != null,
            shadows: const [],
            settings: LiquidGlassSettings.ios27Regular(
              brightness: brightness,
              tintAmount: tintAmount,
              frost: frost,
            ),
            appearance: LiquidGlassAppearance.ios27Regular(
              brightness: brightness,
              tint: safeTint,
            ),
            child: Padding(
              padding: padding,
              child: Material(
                type: MaterialType.transparency,
                child: child,
              ),
            ),
          ),
        ),
      );
    }

    final darkBase = (0.78 - strength * 0.34).clamp(0.36, 0.90);
    final lightBase = (0.86 - strength * 0.30).clamp(0.48, 0.94);
    final baseAlpha = color != null
        ? null
        : lerpDouble(lightBase, darkBase, darkT)!;

    final bodyGradient = color != null
        ? null
        : LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: useGlass
                ? [
                    Colors.white.withValues(
                      alpha: lerpDouble(
                        (lightBase + 0.16).clamp(0.0, 0.92),
                        0.14 * strength,
                        darkT,
                      )!,
                    ),
                    tokens.glassColor.withValues(alpha: baseAlpha!),
                    Color.lerp(
                      Color.lerp(Colors.white, tokens.glassHighlight, 0.28)!
                          .withValues(
                            alpha: (lightBase - 0.06).clamp(0.0, 0.9),
                          ),
                      tokens.glassHighlight.withValues(alpha: 0.12 * strength),
                      darkT,
                    )!,
                  ]
                : [tokens.surfaceCard, tokens.surfaceCard],
          );

    final specularTopColor = Colors.white.withValues(
      alpha: lerpDouble(
        (0.92 * strength).clamp(0.0, 0.95),
        0.42 * strength,
        darkT,
      )!,
    );
    final specularMidColor = tokens.glassBorderColor.withValues(
      alpha: lerpDouble(0.45 * strength, 0.22 * strength, darkT)!,
    );
    final specularBottomColor = tokens.glassHighlight.withValues(
      alpha: 0.30 * strength,
    );

    final innerContent = Stack(
      children: [
        if (useGlass && !tokens.isBrutalist)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 28,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.white.withValues(
                        alpha: lerpDouble(0.42, 0.14, darkT)! * strength,
                      ),
                      Colors.white.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
        Padding(
          padding: padding,
          child: Material(
            type: MaterialType.transparency,
            child: child,
          ),
        ),
      ],
    );

    final decorated = CustomPaint(
      foregroundPainter: (useGlass && !tokens.isBrutalist)
          ? _LiquidGlassRimPainter(
              radius: radius,
              strokeWidth: 1.25,
              topColor: specularTopColor,
              midColor: specularMidColor,
              bottomColor: specularBottomColor,
            )
          : null,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: color ?? (useGlass ? null : tokens.surfaceCard),
          gradient: bodyGradient,
          borderRadius: BorderRadius.circular(radius),
          border: (useGlass && !tokens.isBrutalist)
              ? null
              : Border.all(
                  color: useGlass
                      ? tokens.glassBorderColor
                      : tokens.borderColor,
                  width: tokens.isBrutalist ? 2 : 1,
                ),
        ),
        child: innerContent,
      ),
    );

    return RepaintBoundary(
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          boxShadow: tokens.isBrutalist
              ? [
                  BoxShadow(
                    color: tokens.borderColor,
                    offset: tokens.hardShadowOffset,
                    blurRadius: 0,
                  ),
                ]
              : [
                  BoxShadow(
                    color: Colors.black.withValues(
                      alpha: lerpDouble(0.08, 0.34, darkT)!,
                    ),
                    blurRadius: useGlass ? 22 : 12,
                    spreadRadius: useGlass ? -2 : 0,
                    offset: const Offset(0, 10),
                  ),
                  if (useGlass)
                    BoxShadow(
                      color: tokens.glassHighlight.withValues(
                        alpha: lerpDouble(0.12, 0.14, darkT)! * strength,
                      ),
                      blurRadius: 16,
                      spreadRadius: -4,
                      offset: const Offset(0, 2),
                    ),
                ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: decorated,
        ),
      ),
    );
  }
}

/// Circular floating Liquid Glass icon button (iOS 26/27 toolbar style),
/// preserving SnapMart's exact theme colors and elastic press feedback.
class GlassIconButton extends StatelessWidget {
  const GlassIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
    this.size = 42,
  });

  final Widget icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final double size;

  @override
  Widget build(BuildContext context) {
    final btn = SizedBox(
      width: size,
      height: size,
      child: Center(
        child: IconButton(
          padding: EdgeInsets.zero,
          constraints: BoxConstraints.tightFor(width: size, height: size),
          tooltip: tooltip,
          onPressed: onPressed,
          icon: icon,
        ),
      ),
    );

    return LiquidTouchSurface(
      mode: LiquidTouchMode.icon,
      borderRadius: size / 2,
      enabled: onPressed != null,
      child: GlassContainer(
        padding: EdgeInsets.zero,
        borderRadius: size / 2,
        enableBlur: true,
        child: btn,
      ),
    );
  }
}

class _OuterGlassShadowPainter extends CustomPainter {
  const _OuterGlassShadowPainter({
    required this.radius,
    required this.shadowColor,
    required this.blurSigma,
    required this.offset,
  });

  final double radius;
  final Color shadowColor;
  final double blurSigma;
  final Offset offset;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0 || shadowColor.a <= 0.004) return;
    final rect = Offset.zero & size;
    final maxR = (size.shortestSide) / 2;
    final rrect = RRect.fromRectAndRadius(
      rect,
      Radius.circular(radius.clamp(0.0, maxR)),
    );
    final pad = blurSigma * 3 + offset.distance + 8;
    final outside = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(rect.inflate(pad))
      ..addRRect(rrect);

    canvas.save();
    canvas.clipPath(outside);
    canvas.drawRRect(
      rrect.shift(offset),
      Paint()
        ..color = shadowColor
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, blurSigma),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _OuterGlassShadowPainter oldDelegate) =>
      oldDelegate.radius != radius ||
      oldDelegate.shadowColor != shadowColor ||
      oldDelegate.blurSigma != blurSigma ||
      oldDelegate.offset != offset;
}

class _LiquidGlassRimPainter extends CustomPainter {
  const _LiquidGlassRimPainter({
    required this.radius,
    required this.strokeWidth,
    required this.topColor,
    required this.midColor,
    required this.bottomColor,
  });

  final double radius;
  final double strokeWidth;
  final Color topColor;
  final Color midColor;
  final Color bottomColor;

  @override
  void paint(Canvas canvas, Size size) {
    final inset = strokeWidth / 2;
    final rect = Rect.fromLTWH(
      inset,
      inset,
      size.width - strokeWidth,
      size.height - strokeWidth,
    );
    if (rect.width <= 0 || rect.height <= 0) return;

    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius));
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        stops: const [0.0, 0.45, 0.78, 1.0],
        colors: [
          topColor,
          midColor,
          midColor.withValues(alpha: midColor.a * 0.35),
          bottomColor,
        ],
      ).createShader(rect);

    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(covariant _LiquidGlassRimPainter oldDelegate) =>
      oldDelegate.radius != radius ||
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.topColor != topColor ||
      oldDelegate.midColor != midColor ||
      oldDelegate.bottomColor != bottomColor;
}

class ThemeSurfaceCard extends StatelessWidget {
  const ThemeSurfaceCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.color,
    this.borderRadius,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;
  final double? borderRadius;

  @override
  Widget build(BuildContext context) {
    final tokens = context.storeTokens;
    final darkT = tokens.darkFactor;
    final radius = borderRadius ?? tokens.cardRadius;
    final useGlass = tokens.glassEnabled && !tokens.preferSolidCards;
    final strength = tokens.glassStrength;

    final fillAlpha = lerpDouble(
      (0.94 - strength * 0.20).clamp(0.68, 0.98),
      (0.90 - strength * 0.28).clamp(0.56, 0.96),
      darkT,
    )!;

    final useSpecular = useGlass && !tokens.isBrutalist && color == null;

    final inner = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? (useGlass ? null : tokens.surfaceCard),
        gradient: (color == null && useGlass)
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color.lerp(
                    Colors.white.withValues(
                      alpha: (fillAlpha + 0.08).clamp(0.0, 0.96),
                    ),
                    Color.lerp(
                      tokens.surfaceCard,
                      Colors.white,
                      0.09 * strength,
                    )!.withValues(alpha: fillAlpha),
                    darkT,
                  )!,
                  tokens.surfaceCard.withValues(alpha: fillAlpha),
                  Color.lerp(
                    tokens.surfaceCard,
                    tokens.glassHighlight,
                    lerpDouble(0.10, 0.08, darkT)! * strength,
                  )!.withValues(alpha: fillAlpha),
                ],
              )
            : null,
        borderRadius: BorderRadius.circular(radius),
        border: useSpecular
            ? null
            : Border.all(
                color: tokens.borderColor,
                width: tokens.borderWidth,
              ),
        boxShadow: tokens.isBrutalist
            ? [
                BoxShadow(
                  color: tokens.borderColor,
                  offset: tokens.hardShadowOffset,
                  blurRadius: 0,
                ),
              ]
            : [
                BoxShadow(
                  color: Colors.black.withValues(
                    alpha: lerpDouble(0.055, 0.24, darkT)!,
                  ),
                  blurRadius: useGlass ? 18 : 10,
                  spreadRadius: useGlass ? -2 : 0,
                  offset: const Offset(0, 6),
                ),
              ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: child,
      ),
    );

    final card = useSpecular
        ? CustomPaint(
            foregroundPainter: _LiquidGlassRimPainter(
              radius: radius,
              strokeWidth: 1.1,
              topColor: Colors.white.withValues(
                alpha: lerpDouble(
                  (0.95 * strength).clamp(0.0, 0.95),
                  0.30 * strength,
                  darkT,
                )!,
              ),
              midColor: tokens.borderColor.withValues(
                alpha: lerpDouble(0.55, 0.45, darkT)!,
              ),
              bottomColor: tokens.glassHighlight.withValues(
                alpha: 0.22 * strength,
              ),
            ),
            child: inner,
          )
        : inner;

    if (onTap == null) return card;
    return LiquidTouchSurface(
      mode: LiquidTouchMode.card,
      borderRadius: radius,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(radius),
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
          onTap: onTap,
          child: card,
        ),
      ),
    );
  }
}

class ProductVisual extends StatelessWidget {
  const ProductVisual({
    super.key,
    required this.product,
    this.fit = BoxFit.cover,
    this.borderRadius = 12,
  });

  final Product product;
  final BoxFit fit;
  final double borderRadius;

  static final Map<String, Uint8List> _base64Cache = {};

  static Uint8List? _decodeCached(String raw) {
    final cached = _base64Cache[raw];
    if (cached != null) return cached;
    try {
      final bytes = base64Decode(raw);
      if (_base64Cache.length >= 80) {
        _base64Cache.remove(_base64Cache.keys.first);
      }
      _base64Cache[raw] = bytes;
      return bytes;
    } catch (_) {
      return null;
    }
  }

  static Widget buildImageRef(
    String rawRef, {
    required BoxFit fit,
    required double borderRadius,
    required Widget fallback,
  }) {
    final ref = rawRef.trim();
    if (ref.isEmpty) return fallback;
    if (ref.startsWith('data:image')) {
      final commaIdx = ref.indexOf(',');
      if (commaIdx != -1) {
        final b64 = ref.substring(commaIdx + 1);
        final bytes = _decodeCached(b64);
        if (bytes != null) {
          return Image.memory(
            bytes,
            fit: fit,
            gaplessPlayback: true,
            filterQuality: FilterQuality.low,
          );
        }
      }
      return fallback;
    }
    return Image.network(
      ref,
      fit: fit,
      gaplessPlayback: true,
      filterQuality: FilterQuality.low,
      loadingBuilder: (context, child, progress) {
        return SkeletonHandoff(
          isLoading: progress != null,
          duration: const Duration(milliseconds: 220),
          skeleton: SizedBox.expand(
            child: ShimmerBox(borderRadius: borderRadius),
          ),
          child: SizedBox.expand(child: child),
        );
      },
      errorBuilder: (_, _, _) => fallback,
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.storeTokens;

    Widget image;
    if (product.localImageBase64 != null &&
        product.localImageBase64!.isNotEmpty) {
      final bytes = _decodeCached(product.localImageBase64!);
      image = bytes != null
          ? Image.memory(
              bytes,
              fit: fit,
              gaplessPlayback: true,
              filterQuality: FilterQuality.low,
            )
          : _fallbackIcon(product.category);
    } else if (product.imageUrl.isNotEmpty) {
      image = buildImageRef(
        product.imageUrl,
        fit: fit,
        borderRadius: borderRadius,
        fallback: _fallbackIcon(product.category),
      );
    } else {
      image = _fallbackIcon(product.category);
    }

    // Universal Theme Rule: neutral light stage behind product photos
    return Container(
      decoration: BoxDecoration(
        color: tokens.productImageStage,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      clipBehavior: Clip.antiAlias,
      child: image,
    );
  }

  Widget _fallbackIcon(String category) {
    final icon = switch (category.toLowerCase()) {
      String c when c.contains('tech') => Icons.headphones_rounded,
      String c when c.contains('fashion') => Icons.checkroom_rounded,
      String c when c.contains('beauty') => Icons.spa_rounded,
      String c when c.contains('organic') => Icons.eco_rounded,
      String c when c.contains('home') => Icons.chair_rounded,
      _ => Icons.shopping_bag_rounded,
    };
    return Center(
      child: Icon(icon, size: 42, color: const Color(0xFF9CA3AF)),
    );
  }
}

class AnimatedNumericBadge extends StatelessWidget {
  const AnimatedNumericBadge({
    super.key,
    required this.count,
    required this.child,
    this.badgeColor,
  });

  final int count;
  final Widget child;
  final Color? badgeColor;

  @override
  Widget build(BuildContext context) {
    final tokens = context.storeTokens;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        if (count > 0)
          Positioned(
            right: -6,
            top: -5,
            child: TweenAnimationBuilder<double>(
              key: ValueKey(count),
              tween: Tween(begin: 1.35, end: 1.0),
              duration: const Duration(milliseconds: 260),
              curve: Curves.elasticOut,
              builder: (_, scale, badgeChild) =>
                  Transform.scale(scale: scale, child: badgeChild),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                decoration: BoxDecoration(
                  color: badgeColor ?? tokens.buyActionColor,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: tokens.isBrutalist
                        ? tokens.borderColor
                        : tokens.surfaceCard,
                    width: 1.5,
                  ),
                ),
                child: Text(
                  count > 99 ? '99+' : '$count',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: badgeColor == null
                        ? tokens.buyActionForeground
                        : Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class BuyPrimaryButton extends StatelessWidget {
  const BuyPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.compact = false,
    this.isLoading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool compact;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final tokens = context.storeTokens;
    final enabled = onPressed != null && !isLoading;

    return LiquidTouchSurface(
      mode: LiquidTouchMode.pill,
      borderRadius: tokens.buttonRadius,
      enabled: enabled,
      child: Container(
        decoration: tokens.isBrutalist && enabled
            ? BoxDecoration(
                borderRadius: BorderRadius.circular(tokens.buttonRadius),
                boxShadow: [
                  BoxShadow(
                    color: tokens.borderColor,
                    offset: const Offset(3, 3),
                  ),
                ],
              )
            : (enabled && tokens.buyGradient != null)
                ? BoxDecoration(
                    gradient: tokens.buyGradient,
                    borderRadius: BorderRadius.circular(tokens.buttonRadius),
                    boxShadow: [
                      BoxShadow(
                        color: tokens.buyGradient!.colors.last
                            .withValues(alpha: 0.28),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  )
                : null,
        child: ElevatedButton(
          onPressed: enabled ? onPressed : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: (enabled && tokens.buyGradient != null)
                ? Colors.transparent
                : tokens.buyActionColor,
            shadowColor: Colors.transparent,
            foregroundColor: tokens.buyActionForeground,
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 12 : 20,
              vertical: compact ? 10 : 14,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(tokens.buttonRadius),
              side: tokens.isBrutalist
                  ? BorderSide(color: tokens.borderColor, width: 2)
                  : BorderSide.none,
            ),
          ),
          child: isLoading
              ? SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: tokens.buyActionForeground,
                  ),
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: compact ? 16 : 18),
                      const SizedBox(width: 6),
                    ],
                    Flexible(
                      child: Text(
                        label,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: compact ? 12.5 : 14.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class StaggeredFadeSlide extends StatefulWidget {
  const StaggeredFadeSlide({
    super.key,
    required this.index,
    required this.child,
  });

  final int index;
  final Widget child;

  @override
  State<StaggeredFadeSlide> createState() => _StaggeredFadeSlideState();
}

class _StaggeredFadeSlideState extends State<StaggeredFadeSlide>
    with SingleTickerProviderStateMixin {
  AnimationController? _ctrl;
  Animation<double>? _fade;
  Animation<Offset>? _slide;

  @override
  void initState() {
    super.initState();
    // Only stagger above-the-fold cards; lower scroll items render immediately at 60/120fps.
    if (widget.index < 6 && MotionConfig.infiniteAnimations) {
      final delayMs = (widget.index * 32).clamp(0, 160);
      final ctrl = AnimationController(
        vsync: this,
        duration: Duration(milliseconds: 220 + delayMs),
      );
      final curved = CurvedAnimation(parent: ctrl, curve: Curves.easeOutCubic);
      _ctrl = ctrl;
      _fade = curved;
      _slide = Tween<Offset>(
        begin: const Offset(0, 0.05),
        end: Offset.zero,
      ).animate(curved);
      ctrl.forward();
    }
  }

  @override
  void dispose() {
    _ctrl?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_fade == null || _slide == null) {
      return RepaintBoundary(child: widget.child);
    }
    return RepaintBoundary(
      child: FadeTransition(
        opacity: _fade!,
        child: SlideTransition(
          position: _slide!,
          child: widget.child,
        ),
      ),
    );
  }
}

class ProductCard extends StatelessWidget {
  const ProductCard({
    super.key,
    required this.product,
    required this.onTap,
    this.heroPrefix = 'grid',
  });

  final Product product;
  final VoidCallback onTap;
  final String heroPrefix;

  @override
  Widget build(BuildContext context) {
    final tokens = context.storeTokens;
    final state = context.read<AppState>();
    final cardData = context.select<AppState, ({
      bool wishlisted,
      bool compared,
      int lowStockThreshold,
    })>(
      (s) => (
        wishlisted: s.isWishlisted(product.id),
        compared: s.isCompared(product.id),
        lowStockThreshold: s.lowStockThreshold,
      ),
    );
    final wishlisted = cardData.wishlisted;
    final compared = cardData.compared;
    final lowStock = product.stock > 0 && product.stock <= cardData.lowStockThreshold;

    return TactilePressWrapper(
      onTap: onTap,
      child: ThemeSurfaceCard(
        padding: const EdgeInsets.all(8),
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(
                  child: ProductVisual(product: product, borderRadius: 11),
                ),
                // Top row: slim delivery pill + delicate wishlist heart (never overlaps)
                Positioned(
                  left: 6,
                  right: 6,
                  top: 6,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2.5,
                          ),
                          decoration: BoxDecoration(
                            color: tokens.surfaceCard.withValues(alpha: 0.82),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: tokens.borderColor.withValues(alpha: 0.55),
                              width: tokens.isBrutalist ? 1.2 : 0.6,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.bolt_rounded,
                                size: 10,
                                color: tokens.secondaryAccent.withValues(
                                  alpha: 0.85,
                                ),
                              ),
                              const SizedBox(width: 2),
                              Flexible(
                                child: Text(
                                  product.deliveryTag,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w600,
                                    color: tokens.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      GestureDetector(
                        onTap: () => state.toggleWishlist(product.id),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: tokens.surfaceCard.withValues(alpha: 0.82),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: tokens.borderColor.withValues(alpha: 0.55),
                              width: tokens.isBrutalist ? 1.2 : 0.6,
                            ),
                          ),
                          child: AnimatedScale(
                            scale: wishlisted ? 1.15 : 1.0,
                            duration: const Duration(milliseconds: 200),
                            child: Icon(
                              wishlisted
                                  ? Icons.favorite_rounded
                                  : Icons.favorite_border_rounded,
                              size: 13.5,
                              color: wishlisted
                                  ? const Color(0xFFEF4444)
                                  : tokens.textMuted,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // Bottom row: subtle discount / stock pill + compact compare icon
                Positioned(
                  left: 6,
                  right: 6,
                  bottom: 6,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      if (product.discountPercent > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: tokens.buyGradient != null
                              ? BoxDecoration(
                                  gradient: tokens.buyGradient,
                                  borderRadius: BorderRadius.circular(8),
                                )
                              : BoxDecoration(
                                  color: tokens.surfaceCard.withValues(alpha: 0.86),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: tokens.ratingBadgeColor.withValues(
                                      alpha: 0.5,
                                    ),
                                    width: 0.7,
                                  ),
                                ),
                          child: Text(
                            '-${product.discountPercent}%',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              color: tokens.buyGradient != null
                                  ? tokens.buyActionForeground
                                  : tokens.textPrimary,
                            ),
                          ),
                        )
                      else if (lowStock || product.stock == 0)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: (product.stock == 0
                                    ? const Color(0xFFEF4444)
                                    : const Color(0xFFF59E0B))
                                .withValues(alpha: 0.88),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            product.stock == 0
                                ? 'Sold out'
                                : '${product.stock} left',
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              color: product.stock == 0
                                  ? Colors.white
                                  : Colors.black,
                            ),
                          ),
                        )
                      else
                        const SizedBox.shrink(),
                      GestureDetector(
                        onTap: () {
                          final err = state.toggleCompare(product);
                          if (err != null) {
                            ScaffoldMessenger.of(context).hideCurrentSnackBar();
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(err)),
                            );
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.all(4.5),
                          decoration: BoxDecoration(
                            color: compared
                                ? tokens.buyActionColor
                                : tokens.surfaceCard.withValues(alpha: 0.82),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: compared
                                  ? tokens.buyActionColor
                                  : tokens.borderColor.withValues(alpha: 0.55),
                              width: tokens.isBrutalist ? 1.2 : 0.6,
                            ),
                          ),
                          child: Icon(
                            Icons.compare_arrows_rounded,
                            size: 12,
                            color: compared
                                ? tokens.buyActionForeground
                                : tokens.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  product.brand,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    color: tokens.textMuted,
                  ),
                ),
              ),
              Icon(
                Icons.star_rounded,
                size: 12,
                color: tokens.ratingBadgeColor.withValues(alpha: 0.9),
              ),
              const SizedBox(width: 2),
              Text(
                product.rating.toStringAsFixed(1),
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: tokens.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          // Single-line starting name (Amazon / Flipkart style)
          Text(
            product.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: tokens.textPrimary,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  state.formatPrice(product.price),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: tokens.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Builder(
                builder: (btnCtx) {
                  final enabled = product.stock > 0;
                  return Material(
                    color: enabled
                        ? tokens.buyActionColor
                        : tokens.surfaceSubtle,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: enabled
                          ? () {
                              FlyToBag.launch(
                                fromContext: btnCtx,
                                ringColor: tokens.buyActionColor,
                                visual: ProductVisual(
                                  product: product,
                                  borderRadius: 12,
                                ),
                              );
                              state.addToCart(product);
                            }
                          : null,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9.5,
                          vertical: 5,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (enabled) ...[
                              Icon(
                                Icons.add_shopping_cart_rounded,
                                size: 12,
                                color: tokens.buyActionForeground,
                              ),
                              const SizedBox(width: 3),
                            ],
                            Text(
                              enabled ? 'Add' : 'Out',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: enabled
                                    ? tokens.buyActionForeground
                                    : tokens.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ],
      ),
      ),
    );
  }
}

class PushNotificationOverlay extends StatelessWidget {
  const PushNotificationOverlay({super.key, this.onTapBanner});

  final void Function(PushNotificationItem)? onTapBanner;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final banner = state.activePushBanner;
    final tokens = context.storeTokens;

    return IgnorePointer(
      ignoring: banner == null,
      child: AnimatedSlide(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutBack,
        offset: banner == null ? const Offset(0, -1.5) : Offset.zero,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 250),
          opacity: banner == null ? 0 : 1,
          child: banner == null
              ? const SizedBox.shrink()
              : SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                    child: GestureDetector(
                      onTap: () {
                        state.dismissPushBanner();
                        onTapBanner?.call(banner);
                      },
                      child: GlassContainer(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: tokens.buyActionColor,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.notifications_active_rounded,
                                size: 18,
                                color: tokens.buyActionForeground,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    banner.title,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13,
                                      color: tokens.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    banner.body,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: tokens.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close_rounded, size: 18),
                              onPressed: state.dismissPushBanner,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}

const Map<String, Color> _variantColorMap = {
  'black': Color(0xFF18181B),
  'obsidian': Color(0xFF18181B),
  'midnight': Color(0xFF0F172A),
  'graphite': Color(0xFF374151),
  'charcoal': Color(0xFF27272A),
  'slate': Color(0xFF475569),
  'silver': Color(0xFFC0C7D1),
  'titanium': Color(0xFF9CA3AF),
  'gray': Color(0xFF9CA3AF),
  'grey': Color(0xFF9CA3AF),
  'white': Color(0xFFF9FAFB),
  'ivory': Color(0xFFFAF7F0),
  'cream': Color(0xFFF5EFE6),
  'alabaster': Color(0xFFFAF9F6),
  'sand': Color(0xFFD6C5B3),
  'beige': Color(0xFFD9C7B2),
  'tan': Color(0xFFC29B70),
  'brown': Color(0xFF7C4D2B),
  'blue': Color(0xFF2563EB),
  'cobalt': Color(0xFF2563EB),
  'navy': Color(0xFF1E3A8A),
  'cyan': Color(0xFF00E5FF),
  'teal': Color(0xFF0D9488),
  'green': Color(0xFF10B981),
  'emerald': Color(0xFF10B981),
  'mint': Color(0xFF6EE7B7),
  'sage': Color(0xFF84A98C),
  'olive': Color(0xFF6B7F32),
  'lime': Color(0xFFC6FF00),
  'yellow': Color(0xFFFACC15),
  'gold': Color(0xFFD97706),
  'amber': Color(0xFFF59E0B),
  'orange': Color(0xFFF97316),
  'terracotta': Color(0xFFD96B43),
  'coral': Color(0xFFFF4D4D),
  'red': Color(0xFFEF4444),
  'crimson': Color(0xFFDC2626),
  'pink': Color(0xFFEC4899),
  'rose': Color(0xFFF43F5E),
  'lavender': Color(0xFFC084FC),
  'purple': Color(0xFF9333EA),
  'violet': Color(0xFF7C3AED),
};

/// Returns a matching swatch Color if the variant name contains a color word.
Color? resolveVariantSwatchColor(String variantName) {
  final lower = variantName.toLowerCase();
  for (final entry in _variantColorMap.entries) {
    if (RegExp('\\b${RegExp.escape(entry.key)}\\b').hasMatch(lower)) {
      return entry.value;
    }
  }
  return null;
}

class FloatingCompareBar extends StatelessWidget {
  const FloatingCompareBar({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final items = state.comparedProducts;
    if (items.isEmpty) return const SizedBox.shrink();
    final tokens = context.storeTokens;

    return GlassContainer(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      borderRadius: 24,
      enableBlur: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.compare_arrows_rounded,
            size: 18,
            color: tokens.buyActionColor,
          ),
          const SizedBox(width: 6),
          InkWell(
            onTap: () => showProductCompareSheet(context),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
              child: Text(
                items.length == 2
                    ? 'Compare 2 items'
                    : 'Compare (1/2) • Pick 1 more',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: tokens.textPrimary,
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          GestureDetector(
            onTap: state.clearCompare,
            child: Icon(Icons.close_rounded, size: 16, color: tokens.textMuted),
          ),
        ],
      ),
    );
  }
}

Future<void> showProductCompareSheet(BuildContext context) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => Consumer<AppState>(
      builder: (ctx, state, _) {
        final items = state.comparedProducts;
        final tokens = ctx.storeTokens;
        if (items.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: Text('Select up to 2 products to compare.')),
          );
        }

        final a = items.first;
        final b = items.length > 1 ? items[1] : null;

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Side-by-Side Comparison',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          state.clearCompare();
                          Navigator.pop(ctx);
                        },
                        child: const Text('Clear'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _CompareHeaderCard(product: a)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: b != null
                            ? _CompareHeaderCard(product: b)
                            : ThemeSurfaceCard(
                                padding: const EdgeInsets.all(14),
                                child: SizedBox(
                                  height: 170,
                                  child: Center(
                                    child: Text(
                                      'Tap the compare icon on another item to compare here.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: tokens.textMuted,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                      ),
                    ],
                  ),
                  if (b != null) ...[
                    const SizedBox(height: 14),
                    _CompareRow('Price', state.formatPrice(a.price), state.formatPrice(b.price)),
                    _CompareRow('Brand', a.brand, b.brand),
                    _CompareRow('Category', a.category, b.category),
                    _CompareRow(
                      'Rating',
                      '${a.rating}★ (${a.reviewCount})',
                      '${b.rating}★ (${b.reviewCount})',
                    ),
                    _CompareRow('Delivery', a.deliveryTag, b.deliveryTag),
                    _CompareRow(
                      'Stock',
                      a.stock > 0 ? '${a.stock} left' : 'Out of stock',
                      b.stock > 0 ? '${b.stock} left' : 'Out of stock',
                    ),
                    _CompareRow(
                      'Options',
                      a.variants.join(', '),
                      b.variants.join(', '),
                    ),
                    _CompareRow('Overview', a.description, b.description),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}

class _CompareHeaderCard extends StatelessWidget {
  const _CompareHeaderCard({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return ThemeSurfaceCard(
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 110,
            child: ProductVisual(product: product, borderRadius: 10),
          ),
          const SizedBox(height: 8),
          Text(
            product.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
          ),
          const SizedBox(height: 4),
          Text(
            state.formatPrice(product.price),
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
          ),
          const SizedBox(height: 6),
          BuyPrimaryButton(
            label: product.stock > 0 ? 'Add to Bag' : 'Out',
            compact: true,
            onPressed: product.stock > 0
                ? () => state.addToCart(product)
                : null,
          ),
        ],
      ),
    );
  }
}

class _CompareRow extends StatelessWidget {
  const _CompareRow(this.label, this.valA, this.valB);

  final String label;
  final String valA;
  final String valB;

  @override
  Widget build(BuildContext context) {
    final tokens = context.storeTokens;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: tokens.borderColor.withValues(alpha: 0.4)),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
              color: tokens.textMuted,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(valA, style: const TextStyle(fontSize: 12.5)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(valB, style: const TextStyle(fontSize: 12.5)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Animated Liquid Glass popup banner shown whenever an item is added to cart.
/// Replaces plain SnackBars across the app with product preview & 1-tap View Cart.
class AddedToCartPopupOverlay extends StatelessWidget {
  const AddedToCartPopupOverlay({
    super.key,
    required this.onViewCart,
    this.bottomOffset = 94,
  });

  final VoidCallback onViewCart;
  final double bottomOffset;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final data = state.activeCartPopup;
    final tokens = context.storeTokens;

    return IgnorePointer(
      ignoring: data == null,
      child: Align(
        alignment: Alignment.topCenter,
        child: SafeArea(
          bottom: false,
          child: AnimatedSlide(
            offset: data == null ? const Offset(0, -1.35) : Offset.zero,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
            child: AnimatedOpacity(
              opacity: data == null ? 0 : 1,
              duration: const Duration(milliseconds: 200),
              child: data == null
                  ? const SizedBox.shrink()
                  : Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: tokens.surfaceCard.withValues(alpha: 0.96),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: tokens.borderColor,
                              width: tokens.isBrutalist ? 1.8 : 1.0,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.14),
                                blurRadius: 18,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 40,
                                height: 40,
                                child: ProductVisual(
                                  product: data.product,
                                  borderRadius: 10,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Added to bag',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFF10B981),
                                      ),
                                    ),
                                    Text(
                                      data.product.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                        color: tokens.textPrimary,
                                      ),
                                    ),
                                    Text(
                                      '${data.variant} • ${state.formatPrice(data.product.price * data.quantity)}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: tokens.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 6),
                              BuyPrimaryButton(
                                label: 'View (${data.totalCartCount})',
                                compact: true,
                                onPressed: () {
                                  state.dismissCartPopup();
                                  onViewCart();
                                },
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(
                                  minWidth: 28,
                                  minHeight: 28,
                                ),
                                tooltip: 'Dismiss',
                                onPressed: state.dismissCartPopup,
                                icon: Icon(
                                  Icons.close_rounded,
                                  size: 16,
                                  color: tokens.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
