import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';

/// Controls whether infinite ambient loops run (always true in production;
/// can be toggled in widget tests for deterministic pumpAndSettle).
class MotionConfig {
  static bool infiniteAnimations = true;
}

/// Simple, crisp page transition combining a quick fade and tiny slide.
class MotionRoute {
  static Route<T> slideFade<T>(Widget page) {
    return PageRouteBuilder<T>(
      transitionDuration: const Duration(milliseconds: 220),
      reverseTransitionDuration: const Duration(milliseconds: 180),
      pageBuilder: (_, _, _) => page,
      transitionsBuilder: (_, animation, _, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.03, 0),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  /// Simple, consistent route transition (no heavy morphing or Hero conflicts).
  static Route<T> containerMorph<T>({
    required BuildContext sourceContext,
    required Widget page,
    double startRadius = 18,
    Color? scrimColor,
  }) {
    return slideFade<T>(page);
  }
}

/// Smooth metallic shimmer placeholder (theme-aware & repaint-isolated).
class ShimmerBox extends StatefulWidget {
  const ShimmerBox({
    super.key,
    this.borderRadius = 12,
    this.baseColor,
    this.highlightColor,
  });

  final double borderRadius;
  final Color? baseColor;
  final Color? highlightColor;

  @override
  State<ShimmerBox> createState() => _ShimmerBoxState();
}

class _ShimmerBoxState extends State<ShimmerBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1250),
    );
    if (MotionConfig.infiniteAnimations) {
      _ctrl.repeat();
    } else {
      _ctrl.value = 0.5;
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tokens = context.storeTokens;
    final base = widget.baseColor ??
        (isDark ? tokens.surfaceSubtle : const Color(0xFFE6E9EE));
    final highlight = widget.highlightColor ??
        (isDark
            ? Color.lerp(tokens.surfaceSubtle, Colors.white, 0.14)!
            : const Color(0xFFF7F8FA));

    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (_, _) {
          final slide = _ctrl.value * 2 - 0.5;
          return DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(widget.borderRadius),
              gradient: LinearGradient(
                begin: Alignment(slide - 1, -0.25),
                end: Alignment(slide + 1, 0.25),
                colors: [base, highlight, base],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Smooth crossfade + subtle scale handoff between a loading skeleton and content.
class SkeletonHandoff extends StatelessWidget {
  const SkeletonHandoff({
    super.key,
    required this.isLoading,
    required this.skeleton,
    required this.child,
    this.duration = const Duration(milliseconds: 260),
  });

  final bool isLoading;
  final Widget skeleton;
  final Widget child;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: duration,
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (currentChild, previousChildren) => Stack(
        fit: StackFit.passthrough,
        alignment: Alignment.center,
        children: [
          ...previousChildren,
          ?currentChild,
        ],
      ),
      transitionBuilder: (w, anim) => FadeTransition(
        opacity: anim,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.985, end: 1.0).animate(anim),
          child: w,
        ),
      ),
      child: isLoading
          ? KeyedSubtree(key: const ValueKey('skeleton'), child: skeleton)
          : KeyedSubtree(key: const ValueKey('content'), child: child),
    );
  }
}

/// Theme-aware skeleton card matching ProductCard proportions for smooth loading.
class ProductCardSkeleton extends StatelessWidget {
  const ProductCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.storeTokens;
    return RepaintBoundary(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: tokens.surfaceCard,
          borderRadius: BorderRadius.circular(tokens.cardRadius),
          border: Border.all(color: tokens.borderColor, width: 1),
        ),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: SizedBox.expand(
                  child: ShimmerBox(
                    borderRadius: math.max(8, tokens.cardRadius - 6),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              const SizedBox(
                height: 12,
                width: double.infinity,
                child: ShimmerBox(borderRadius: 6),
              ),
              const SizedBox(height: 6),
              const SizedBox(
                height: 10,
                width: 84,
                child: ShimmerBox(borderRadius: 5),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: const [
                  SizedBox(
                    height: 16,
                    width: 62,
                    child: ShimmerBox(borderRadius: 6),
                  ),
                  SizedBox(
                    height: 30,
                    width: 30,
                    child: ShimmerBox(borderRadius: 10),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tactile toggle switch with elastic squash-and-stretch thumb physics.
class SquashSwitch extends StatefulWidget {
  const SquashSwitch({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  State<SquashSwitch> createState() => _SquashSwitchState();
}

class _SquashSwitchState extends State<SquashSwitch>
    with TickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final AnimationController _pressCtrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
      value: widget.value ? 1.0 : 0.0,
    );
    _pressCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 140),
      value: 0.0,
    );
  }

  @override
  void didUpdateWidget(covariant SquashSwitch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      if (widget.value) {
        _ctrl.forward();
      } else {
        _ctrl.reverse();
      }
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _pressCtrl.dispose();
    super.dispose();
  }

  void _handleToggle() {
    final cb = widget.onChanged;
    if (cb == null) return;
    HapticFeedback.selectionClick();
    cb(!widget.value);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.storeTokens;
    final enabled = widget.onChanged != null;
    final activeTrack = tokens.buyActionColor;
    final inactiveTrack = tokens.surfaceSubtle;
    final offThumbColor = Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFFE5E7EB)
        : Colors.white;
    final onThumbColor = tokens.buyActionForeground;

    const trackW = 56.0;
    const trackH = 32.0;
    const pad = 3.0;
    const baseThumb = trackH - pad * 2; // 26.0
    const innerW = trackW - pad * 2; // 50.0

    return RepaintBoundary(
      child: Opacity(
        opacity: enabled ? 1.0 : 0.45,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: enabled ? (_) => _pressCtrl.forward() : null,
          onTapUp: enabled ? (_) => _pressCtrl.reverse() : null,
          onTapCancel: enabled ? () => _pressCtrl.reverse() : null,
          onTap: enabled ? _handleToggle : null,
          child: Semantics(
            toggled: widget.value,
            enabled: enabled,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: AnimatedBuilder(
                animation: Listenable.merge([_ctrl, _pressCtrl]),
                builder: (_, _) {
                  // Smooth S-curve slide progress (0 = off, 1 = on)
                  final slideT = Curves.easeInOutCubic.transform(_ctrl.value);
                  // Noticeable bell-shaped squash impulse peaking mid-slide + press boost
                  final slidePulse = math.sin(_ctrl.value * math.pi);
                  final pressT = Curves.easeOutCubic.transform(_pressCtrl.value);
                  final stretch = (slidePulse * 0.56) + (pressT * 0.34);

                  final thumbW =
                      (baseThumb * (1 + stretch)).clamp(baseThumb, innerW - 6);
                  final thumbH =
                      (baseThumb * (1 - stretch * 0.28)).clamp(17.5, baseThumb);

                  // Compute exact x so the pill expands smoothly from its leading edge
                  final travel = innerW - thumbW;
                  final x = travel * slideT;
                  final y = (baseThumb - thumbH) / 2;

                  final trackColor =
                      Color.lerp(inactiveTrack, activeTrack, slideT)!;
                  final borderColor = tokens.isBrutalist
                      ? tokens.borderColor
                      : Color.lerp(tokens.borderColor, activeTrack, slideT)!;
                  final thumbColor =
                      Color.lerp(offThumbColor, onThumbColor, slideT)!;

                  return Container(
                    width: trackW,
                    height: trackH,
                    padding: const EdgeInsets.all(pad),
                    decoration: BoxDecoration(
                      color: trackColor,
                      borderRadius: BorderRadius.circular(trackH / 2),
                      border: Border.all(
                        color: borderColor,
                        width: tokens.isBrutalist ? 2 : 1,
                      ),
                    ),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Transform.translate(
                          offset: Offset(x, y),
                          child: Container(
                            width: thumbW,
                            height: thumbH,
                            decoration: BoxDecoration(
                              color: thumbColor,
                              borderRadius: BorderRadius.circular(thumbH / 2),
                              border: tokens.isBrutalist
                                  ? Border.all(
                                      color: tokens.borderColor,
                                      width: 1.5,
                                    )
                                  : null,
                              boxShadow: tokens.isBrutalist
                                  ? null
                                  : [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                          alpha: 0.20,
                                        ),
                                        blurRadius: 6,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Drop-in ListTile wrapper using [SquashSwitch] for consistent settings rows.
class SquashSwitchListTile extends StatelessWidget {
  const SquashSwitchListTile({
    super.key,
    required this.value,
    required this.onChanged,
    required this.title,
    this.subtitle,
    this.secondary,
    this.contentPadding,
    this.dense = false,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final Widget title;
  final Widget? subtitle;
  final Widget? secondary;
  final EdgeInsetsGeometry? contentPadding;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final enabled = onChanged != null;
    return ListTile(
      dense: dense,
      enabled: enabled,
      contentPadding: contentPadding,
      leading: secondary,
      title: title,
      subtitle: subtitle,
      trailing: SquashSwitch(value: value, onChanged: onChanged),
      onTap: enabled
          ? () {
              HapticFeedback.selectionClick();
              onChanged!(!value);
            }
          : null,
    );
  }
}

/// Descriptor for a tab item in [SlidingPillNavBar].
class NavPillItem {
  const NavPillItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    this.badgeCount = 0,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final int badgeCount;
}

/// High-FPS gliding pill bottom navigation bar.
/// Uses equal-width slots + a single GPU-translated pill inside its own
/// [RepaintBoundary] so tapping never shifts sibling layout or re-blurs glass.
class SlidingPillNavBar extends StatefulWidget {
  const SlidingPillNavBar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onTap,
    this.iconSize = 21,
    this.labelFontSize = 10.5,
  });

  final List<NavPillItem> items;
  final int selectedIndex;
  final ValueChanged<int> onTap;
  final double iconSize;
  final double labelFontSize;

  @override
  State<SlidingPillNavBar> createState() => _SlidingPillNavBarState();
}

class _SlidingPillNavBarState extends State<SlidingPillNavBar>
    with TickerProviderStateMixin {
  late final AnimationController _glideCtrl;
  late final AnimationController _touchCtrl;
  double _fromIndex = 0;
  double _toIndex = 0;
  bool _pointerActive = false;
  double _dragPullX = 0.0;
  double _dragPullY = 0.0;
  double _slotW = 72.0;
  Offset _touchLocal = Offset.zero;
  int? _activePointer;
  int _hoveredIndex = 0;
  int _downIndex = 0;
  final ValueNotifier<int> _dragTick = ValueNotifier<int>(0);

  @override
  void initState() {
    super.initState();
    _fromIndex = widget.selectedIndex.toDouble();
    _toIndex = _fromIndex;
    _hoveredIndex = widget.selectedIndex;
    _glideCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
      value: 1.0,
    );
    _touchCtrl = AnimationController.unbounded(vsync: this, value: 0.0);
  }

  @override
  void didUpdateWidget(covariant SlidingPillNavBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedIndex != widget.selectedIndex) {
      final t = Curves.easeInOutCubic.transform(_glideCtrl.value);
      _fromIndex = _fromIndex + (_toIndex - _fromIndex) * t;
      _toIndex = widget.selectedIndex.toDouble();
      _hoveredIndex = widget.selectedIndex;
      final distance = (_toIndex - _fromIndex).abs();
      // Scale glide duration smoothly with distance so jumping 1 or 4 tabs always feels fluid
      final ms = (280 + distance * 65).round().clamp(340, 520);
      _glideCtrl.duration = Duration(milliseconds: ms);
      _glideCtrl.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _glideCtrl.dispose();
    _touchCtrl.dispose();
    _dragTick.dispose();
    super.dispose();
  }

  double _elastic(double raw, double maxVal, double resistance) {
    if (raw == 0 || maxVal <= 0) return 0;
    return maxVal * (raw / (raw.abs() + resistance));
  }

  void _onPointerDown(PointerDownEvent e, int count) {
    if (_activePointer != null) return;
    _activePointer = e.pointer;
    _pointerActive = true;
    _touchLocal = e.localPosition;
    _hoveredIndex = (e.localPosition.dx / _slotW).floor().clamp(0, count - 1);
    _downIndex = _hoveredIndex;
    _dragPullX = 0.0;
    _dragPullY = 0.0;
    _dragTick.value++;
    _touchCtrl.animateWith(
      SpringSimulation(
        const SpringDescription(mass: 1.0, stiffness: 520.0, damping: 28.0),
        _touchCtrl.value,
        1.0,
        0.0,
      ),
    );
  }

  void _onPointerMove(PointerMoveEvent e, int count) {
    if (e.pointer != _activePointer) return;
    _touchLocal = e.localPosition;
    final idx = (e.localPosition.dx / _slotW).floor().clamp(0, count - 1);
    final slotCenter = (idx + 0.5) * _slotW;
    _dragPullX = _elastic(e.localPosition.dx - slotCenter, 9.0, 26.0);
    _dragPullY = _elastic(e.localPosition.dy - 26.0, 5.5, 22.0);
    if (idx != _hoveredIndex) {
      _hoveredIndex = idx;
      HapticFeedback.selectionClick();
      final t = Curves.easeInOutCubic.transform(_glideCtrl.value);
      _fromIndex = _fromIndex + (_toIndex - _fromIndex) * t;
      _toIndex = idx.toDouble();
      _glideCtrl.duration = const Duration(milliseconds: 220);
      _glideCtrl.forward(from: 0.0);
    }
    _dragTick.value++;
  }

  void _onPointerEnd(int pointer, {bool commit = true, int count = 5}) {
    if (pointer != _activePointer) return;
    _activePointer = null;
    _pointerActive = false;
    final targetIdx = _hoveredIndex.clamp(0, count - 1);
    final draggedToOther = targetIdx != _downIndex;
    _dragPullX = 0.0;
    _dragPullY = 0.0;
    _touchCtrl.animateWith(
      SpringSimulation(
        const SpringDescription(mass: 1.0, stiffness: 420.0, damping: 21.0),
        _touchCtrl.value,
        0.0,
        -0.4,
      ),
    );
    _dragTick.value++;
    if (commit && draggedToOther && targetIdx != widget.selectedIndex) {
      widget.onTap(targetIdx);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.storeTokens;
    final count = widget.items.length;
    final merged = Listenable.merge([_glideCtrl, _touchCtrl, _dragTick]);

    return RepaintBoundary(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final slotW = constraints.maxWidth / count;
          _slotW = slotW;
          const barHeight = 52.0;
          const vPad = 2.0;
          final basePillW = slotW - 4;
          const pillH = barHeight - vPad * 2;

          final pillBase = DecoratedBox(
            decoration: BoxDecoration(
              color: tokens.buyActionColor,
              borderRadius: BorderRadius.circular(18),
              border: tokens.isBrutalist
                  ? Border.all(color: tokens.borderColor, width: 1.5)
                  : null,
            ),
            child: const SizedBox.expand(),
          );

          return Listener(
            behavior: HitTestBehavior.translucent,
            onPointerDown: (e) => _onPointerDown(e, count),
            onPointerMove: (e) => _onPointerMove(e, count),
            onPointerUp: (e) => _onPointerEnd(e.pointer, commit: true, count: count),
            onPointerCancel: (e) =>
                _onPointerEnd(e.pointer, commit: false, count: count),
            child: SizedBox(
              height: barHeight,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  // Pure GPU Transform-composited gliding liquid pill with stretch & magnetic follow
                  AnimatedBuilder(
                    animation: merged,
                    child: pillBase,
                    builder: (_, child) {
                      final eased = Curves.easeInOutCubic.transform(_glideCtrl.value);
                      final current = _fromIndex + (_toIndex - _fromIndex) * eased;
                      final pulse = math.sin(_glideCtrl.value * math.pi);
                      final distance = (_toIndex - _fromIndex).abs().clamp(0.0, 4.0);
                      final touch = _touchCtrl.value;
                      final touchClamped = touch.clamp(0.0, 1.0);
                      final pullNormX = (_dragPullX.abs() / 9.0).clamp(0.0, 1.0);
                      final pullNormY = (_dragPullY.abs() / 5.5).clamp(0.0, 1.0);

                      final pressScale = 1.0 + touch * 0.085;
                      final stretchX = (1.0 +
                              pulse * (0.14 + 0.04 * distance).clamp(0.0, 0.28) +
                              pullNormX * 0.10 * touchClamped -
                              pullNormY * 0.04 * touchClamped) *
                          pressScale;
                      final squashY = (1.0 -
                              pulse * 0.12 +
                              pullNormY * 0.10 * touchClamped -
                              pullNormX * 0.04 * touchClamped) *
                          pressScale;

                      final x = current * slotW + 2.0 + _dragPullX * touchClamped;
                      final y = vPad + _dragPullY * touchClamped;
                      final pillLocalX = (_touchLocal.dx - x).clamp(0.0, basePillW);
                      final pillLocalY = (_touchLocal.dy - y).clamp(0.0, pillH);

                      return Transform.translate(
                        offset: Offset(x, y),
                        child: SizedBox(
                          width: basePillW,
                          height: pillH,
                          child: Transform.scale(
                            scaleX: stretchX.clamp(0.85, 1.40),
                            scaleY: squashY.clamp(0.85, 1.25),
                            child: CustomPaint(
                              foregroundPainter: touchClamped > 0.01
                                  ? _LiquidSpecularPainter(
                                      intensity: touchClamped,
                                      localPosition: Offset(pillLocalX, pillLocalY),
                                      radius: 18,
                                      isDark: true,
                                      tint: Colors.white,
                                    )
                                  : null,
                              child: child,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  // Fixed-slot tab buttons (zero layout shift on tap!)
                  Row(
                    children: List.generate(count, (i) {
                      final item = widget.items[i];
                      final selected = _pointerActive
                          ? i == _hoveredIndex
                          : i == widget.selectedIndex;
                      final fg =
                          selected ? tokens.buyActionForeground : tokens.textMuted;

                      return Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            if (i != widget.selectedIndex) {
                              HapticFeedback.selectionClick();
                            }
                            widget.onTap(i);
                          },
                          child: Center(
                            child: AnimatedScale(
                              scale: selected ? 1.06 : 0.96,
                              duration: const Duration(milliseconds: 180),
                              curve: Curves.easeOutCubic,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _BadgeDotWrapper(
                                    count: item.badgeCount,
                                    child: Icon(
                                      selected ? item.activeIcon : item.icon,
                                      size: widget.iconSize,
                                      color: fg,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    item.label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: widget.labelFontSize,
                                      fontWeight: selected
                                          ? FontWeight.w800
                                          : FontWeight.w600,
                                      color: fg,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _BadgeDotWrapper extends StatelessWidget {
  const _BadgeDotWrapper({required this.count, required this.child});

  final int count;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (count <= 0) return child;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        Positioned(
          top: -4,
          right: -7,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
            constraints: const BoxConstraints(minWidth: 15, minHeight: 15),
            decoration: const BoxDecoration(
              color: Color(0xFFEF4444),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                count > 9 ? '9+' : '$count',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 8.5,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Preset tuning profiles for [LiquidTouchSurface].
enum LiquidTouchMode {
  /// Elastic magnetic stretch, inflate & luminous rim (pills, buttons, chips).
  pill,

  /// Gentle magnetic drift, subtle 3D tilt & scroll-safe release (cards, banners).
  card,

  /// Snappy pop, magnetic follow & crisp specular highlight (floating icons).
  icon,
}

/// Apple Liquid Glass / ColorOS-style elastic magnetic touch response wrapper.
///
/// Uses raw [Listener] pointer events so it never steals taps or fights
/// scrollables. Animates purely via GPU [Transform] + a lightweight specular
/// [CustomPaint] rim/spotlight driven by a damped [SpringSimulation].
class LiquidTouchSurface extends StatefulWidget {
  const LiquidTouchSurface({
    super.key,
    required this.child,
    this.mode = LiquidTouchMode.pill,
    this.borderRadius,
    this.enabled = true,
    this.enableHaptic,
    this.onTap,
    this.glowColor,
  });

  final Widget child;
  final LiquidTouchMode mode;
  final double? borderRadius;
  final bool enabled;
  final bool? enableHaptic;
  final VoidCallback? onTap;
  final Color? glowColor;

  @override
  State<LiquidTouchSurface> createState() => _LiquidTouchSurfaceState();
}

class _LiquidTouchSurfaceState extends State<LiquidTouchSurface>
    with TickerProviderStateMixin {
  late final AnimationController _springCtrl;
  late final AnimationController _rippleCtrl;
  final ValueNotifier<int> _paintTick = ValueNotifier<int>(0);
  late final Listenable _animListenable;
  Offset _downGlobal = Offset.zero;
  Offset _localPos = Offset.zero;
  Offset _rippleOrigin = Offset.zero;
  Offset _dragOffset = Offset.zero;
  Offset _releaseOrigin = Offset.zero;
  Size _widgetSize = Size.zero;
  bool _pressing = false;
  bool _releasedByScroll = false;
  bool _hovered = false;
  int? _activePointer;

  double get _pressScale => switch (widget.mode) {
        LiquidTouchMode.pill => 1.055,
        LiquidTouchMode.card => 1.028,
        LiquidTouchMode.icon => 1.095,
      };

  double get _maxDrag => switch (widget.mode) {
        LiquidTouchMode.pill => 12.0,
        LiquidTouchMode.card => 7.5,
        LiquidTouchMode.icon => 10.0,
      };

  double get _dragResistance => switch (widget.mode) {
        LiquidTouchMode.pill => 36.0,
        LiquidTouchMode.card => 44.0,
        LiquidTouchMode.icon => 30.0,
      };

  double get _maxStretch => switch (widget.mode) {
        LiquidTouchMode.pill => 0.13,
        LiquidTouchMode.card => 0.042,
        LiquidTouchMode.icon => 0.10,
      };

  bool get _releaseOnScroll => widget.mode == LiquidTouchMode.card;

  bool get _useHaptic =>
      widget.enableHaptic ?? (widget.mode != LiquidTouchMode.card);

  @override
  void initState() {
    super.initState();
    _springCtrl = AnimationController.unbounded(vsync: this, value: 0.0);
    _rippleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
    _animListenable = Listenable.merge([_springCtrl, _rippleCtrl, _paintTick]);
  }

  @override
  void dispose() {
    _springCtrl.dispose();
    _rippleCtrl.dispose();
    _paintTick.dispose();
    super.dispose();
  }

  double _elastic(double raw) {
    if (raw == 0) return 0;
    return _maxDrag * (raw / (raw.abs() + _dragResistance));
  }

  void _measureSize() {
    final ro = context.findRenderObject();
    if (ro is RenderBox && ro.hasSize) {
      _widgetSize = ro.size;
    }
  }

  void _onDown(PointerDownEvent e) {
    if (!widget.enabled || _activePointer != null) return;
    _measureSize();
    _activePointer = e.pointer;
    _pressing = true;
    _releasedByScroll = false;
    _downGlobal = e.position;
    _localPos = e.localPosition;
    _rippleOrigin = e.localPosition;
    _dragOffset = Offset.zero;
    _releaseOrigin = Offset.zero;
    if (_useHaptic) {
      HapticFeedback.selectionClick();
    }
    _rippleCtrl.forward(from: 0.0);
    _springCtrl.animateWith(
      SpringSimulation(
        const SpringDescription(mass: 1.0, stiffness: 520.0, damping: 28.0),
        _springCtrl.value,
        1.0,
        0.0,
      ),
    );
  }

  void _onMove(PointerMoveEvent e) {
    if (!widget.enabled || e.pointer != _activePointer || !_pressing) return;
    final rawDelta = e.position - _downGlobal;
    if (_releaseOnScroll && rawDelta.distance > 18.0) {
      _releasedByScroll = true;
      _release(e.pointer);
      return;
    }
    _localPos = e.localPosition;
    _dragOffset = Offset(_elastic(rawDelta.dx), _elastic(rawDelta.dy));
    _paintTick.value++;
  }

  void _release(int pointer) {
    if (pointer != _activePointer) return;
    _activePointer = null;
    if (!_pressing) return;
    _pressing = false;
    _releaseOrigin = _dragOffset;
    _dragOffset = Offset.zero;
    _springCtrl.animateWith(
      SpringSimulation(
        const SpringDescription(mass: 1.0, stiffness: 420.0, damping: 20.5),
        _springCtrl.value,
        0.0,
        -0.35,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.storeTokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final radius = widget.borderRadius ??
        switch (widget.mode) {
          LiquidTouchMode.pill => tokens.buttonRadius,
          LiquidTouchMode.card => tokens.cardRadius,
          LiquidTouchMode.icon => 18.0,
        };

    final inner = widget.onTap != null
        ? GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onTap,
            child: widget.child,
          )
        : widget.child;

    return RepaintBoundary(
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: _onDown,
          onPointerMove: _onMove,
          onPointerUp: (e) => _release(e.pointer),
          onPointerCancel: (e) => _release(e.pointer),
          child: AnimatedBuilder(
            animation: _animListenable,
            child: inner,
            builder: (_, child) {
              final p = _springCtrl.value;
              final pClamped = p.clamp(0.0, 1.0);
              final activeOffset = _pressing
                  ? _dragOffset
                  : _releaseOrigin * p;
              final maxD = _maxDrag;
              final nx = (activeOffset.dx.abs() / maxD).clamp(0.0, 1.0);
              final ny = (activeOffset.dy.abs() / maxD).clamp(0.0, 1.0);

              final hoverLift = (_hovered && !_pressing && pClamped < 0.02)
                  ? 1.012
                  : 1.0;
              final baseScale =
                  (1.0 + (_pressScale - 1.0) * p) * hoverLift;
              final sx = (baseScale *
                      (1.0 +
                          _maxStretch * nx -
                          _maxStretch * 0.42 * ny))
                  .clamp(0.90, 1.30);
              final sy = (baseScale *
                      (1.0 +
                          _maxStretch * ny -
                          _maxStretch * 0.42 * nx))
                  .clamp(0.90, 1.30);

              final matrix = Matrix4.identity();
              if (widget.mode == LiquidTouchMode.card &&
                  (activeOffset.dx.abs() > 0.1 ||
                      activeOffset.dy.abs() > 0.1)) {
                matrix.setEntry(3, 2, 0.0012);
                matrix.rotateX(-(activeOffset.dy / maxD) * 0.045);
                matrix.rotateY((activeOffset.dx / maxD) * 0.045);
              }
              matrix.translateByDouble(
                activeOffset.dx,
                activeOffset.dy,
                0.0,
                1.0,
              );
              matrix.scaleByDouble(sx, sy, 1.0, 1.0);

              final glowStrength =
                  _releasedByScroll ? pClamped * 0.35 : pClamped;
              final rippleT = _rippleCtrl.isAnimating ? _rippleCtrl.value : 0.0;

              return Transform(
                alignment: Alignment.center,
                transform: matrix,
                child: CustomPaint(
                  foregroundPainter: (glowStrength > 0.01 || rippleT > 0.001)
                      ? _LiquidSpecularPainter(
                          intensity: glowStrength,
                          localPosition: _localPos == Offset.zero
                              ? Offset(
                                  _widgetSize.width / 2,
                                  _widgetSize.height / 2,
                                )
                              : _localPos,
                          rippleOrigin: _rippleOrigin,
                          rippleProgress: rippleT,
                          radius: radius,
                          isDark: isDark,
                          tint: widget.glowColor ?? Colors.white,
                          causticTint: tokens.glassHighlight,
                        )
                      : null,
                  child: child,
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _LiquidSpecularPainter extends CustomPainter {
  const _LiquidSpecularPainter({
    required this.intensity,
    required this.localPosition,
    required this.radius,
    required this.isDark,
    required this.tint,
    this.rippleOrigin,
    this.rippleProgress = 0.0,
    this.causticTint,
  });

  final double intensity;
  final Offset localPosition;
  final double radius;
  final bool isDark;
  final Color tint;
  final Offset? rippleOrigin;
  final double rippleProgress;
  final Color? causticTint;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    if (intensity <= 0.01 && rippleProgress <= 0.001) return;
    final rect = Offset.zero & size;
    final clampedR = radius.clamp(0.0, math.min(size.width, size.height) / 2);
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(clampedR));

    // Normalized touch alignment (-1..1) for directional rim sheen
    final ax = ((localPosition.dx / size.width) * 2.0 - 1.0).clamp(-1.4, 1.4);
    final ay = ((localPosition.dy / size.height) * 2.0 - 1.0).clamp(-1.4, 1.4);

    canvas.save();
    canvas.clipRRect(rrect);

    if (intensity > 0.01) {
      // Soft luminous radial glass spotlight following finger
      final spotRadius = math.max(size.width, size.height) * 0.85;
      final spotAlpha = (isDark ? 0.24 : 0.36) * intensity;
      final spotPaint = Paint()
        ..shader = RadialGradient(
          radius: 1.0,
          colors: [
            tint.withValues(alpha: spotAlpha),
            tint.withValues(alpha: spotAlpha * 0.32),
            tint.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.45, 1.0],
        ).createShader(
          Rect.fromCircle(center: localPosition, radius: spotRadius),
        );
      canvas.drawRect(rect, spotPaint);

      // Subtle overall lift brightness on press
      canvas.drawRect(
        rect,
        Paint()
          ..color = tint.withValues(alpha: (isDark ? 0.06 : 0.08) * intensity),
      );
    }

    // Internal water-droplet concentric refraction ripples
    if (rippleProgress > 0.001 && rippleProgress < 0.999) {
      final eased = Curves.easeOutCubic.transform(rippleProgress);
      final fade = (1.0 - rippleProgress) * (1.0 - rippleProgress * 0.35);
      final origin = rippleOrigin ?? localPosition;
      final maxR = math.max(size.width, size.height) * 1.15 + 18.0;
      final ringR = maxR * (0.12 + 0.88 * eased);
      final accent = causticTint ?? tint;

      // Primary water crest ring
      canvas.drawCircle(
        origin,
        ringR,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = (2.6 - 1.6 * eased).clamp(0.8, 2.6)
          ..color = tint.withValues(alpha: (isDark ? 0.46 : 0.62) * fade),
      );
      // Soft trailing caustic ring
      if (ringR > 10) {
        canvas.drawCircle(
          origin,
          ringR * 0.68,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.1
            ..color = accent.withValues(alpha: (isDark ? 0.24 : 0.28) * fade),
        );
      }
      // Subtle watery inner bloom
      canvas.drawCircle(
        origin,
        ringR * 0.92,
        Paint()
          ..shader = RadialGradient(
            colors: [
              tint.withValues(alpha: 0.0),
              accent.withValues(alpha: (isDark ? 0.14 : 0.16) * fade),
              tint.withValues(alpha: 0.0),
            ],
            stops: const [0.55, 0.88, 1.0],
          ).createShader(Rect.fromCircle(center: origin, radius: ringR * 0.92)),
      );
    }

    canvas.restore();

    if (intensity > 0.01) {
      // Crisp luminous liquid-glass rim highlight oriented toward touch point
      const strokeW = 1.5;
      final insetRect = rect.deflate(strokeW / 2);
      final insetRRect = RRect.fromRectAndRadius(
        insetRect,
        Radius.circular(math.max(0.0, clampedR - strokeW / 2)),
      );
      final rimAlpha = (isDark ? 0.66 : 0.92) * intensity;
      final rimPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW
        ..shader = LinearGradient(
          begin: Alignment(ax, ay),
          end: Alignment(-ax, -ay),
          stops: const [0.0, 0.45, 1.0],
          colors: [
            tint.withValues(alpha: rimAlpha),
            tint.withValues(alpha: rimAlpha * 0.30),
            tint.withValues(alpha: rimAlpha * 0.08),
          ],
        ).createShader(insetRect);
      canvas.drawRRect(insetRRect, rimPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _LiquidSpecularPainter oldDelegate) =>
      oldDelegate.intensity != intensity ||
      oldDelegate.localPosition != localPosition ||
      oldDelegate.rippleOrigin != rippleOrigin ||
      oldDelegate.rippleProgress != rippleProgress ||
      oldDelegate.radius != radius ||
      oldDelegate.isDark != isDark ||
      oldDelegate.tint != tint ||
      oldDelegate.causticTint != causticTint;
}

/// Tactile liquid-glass press/hover micro-interaction wrapper (compositor-accelerated).
class TactilePressWrapper extends StatelessWidget {
  const TactilePressWrapper({
    super.key,
    required this.child,
    this.onTap,
    this.mode = LiquidTouchMode.card,
    this.borderRadius,
  });

  final Widget child;
  final VoidCallback? onTap;
  final LiquidTouchMode mode;
  final double? borderRadius;

  @override
  Widget build(BuildContext context) {
    return LiquidTouchSurface(
      mode: mode,
      borderRadius: borderRadius,
      onTap: onTap,
      child: child,
    );
  }
}

/// Smoothly counts numeric values from 0 -> target.
class AnimatedNumberText extends StatelessWidget {
  const AnimatedNumberText({
    super.key,
    required this.value,
    required this.formatter,
    this.style,
    this.maxLines = 1,
  });

  final double value;
  final String Function(double) formatter;
  final TextStyle? style;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutExpo,
      builder: (_, animatedVal, _) => Text(
        formatter(animatedVal),
        maxLines: maxLines,
        overflow: TextOverflow.ellipsis,
        style: style,
      ),
    );
  }
}

/// Concentric pulsing radar beacon for live tracking, voice mic, and support.
class PulsingBeacon extends StatefulWidget {
  const PulsingBeacon({
    super.key,
    required this.color,
    required this.child,
    this.size = 38,
    this.active = true,
  });

  final Color color;
  final Widget child;
  final double size;
  final bool active;

  @override
  State<PulsingBeacon> createState() => _PulsingBeaconState();
}

class _PulsingBeaconState extends State<PulsingBeacon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
    _syncAnimation();
  }

  @override
  void didUpdateWidget(covariant PulsingBeacon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active != widget.active) {
      _syncAnimation();
    }
  }

  void _syncAnimation() {
    if (widget.active && MotionConfig.infiniteAnimations) {
      _ctrl.repeat();
    } else {
      _ctrl.stop();
      _ctrl.value = 0.0;
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (widget.active)
            AnimatedBuilder(
              animation: _ctrl,
              builder: (_, _) {
                return CustomPaint(
                  size: Size(widget.size, widget.size),
                  painter: _BeaconPainter(
                    progress: _ctrl.value,
                    color: widget.color,
                  ),
                );
              },
            ),
          widget.child,
        ],
      ),
    );
  }
}

class _BeaconPainter extends CustomPainter {
  _BeaconPainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxR = size.width / 2;

    for (final shift in [0.0, 0.45]) {
      final p = (progress + shift) % 1.0;
      final radius = maxR * (0.45 + 0.55 * p);
      final paint = Paint()
        ..color = color.withValues(alpha: (1 - p) * 0.45)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(center, radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _BeaconPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}

/// Drifting ambient background gradient orbs that give frosted Liquid Glass
/// panels living color to refract.
class FloatingAmbientBackdrop extends StatefulWidget {
  const FloatingAmbientBackdrop({super.key, this.subtle = false});

  final bool subtle;

  @override
  State<FloatingAmbientBackdrop> createState() =>
      _FloatingAmbientBackdropState();
}

class _FloatingAmbientBackdropState extends State<FloatingAmbientBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    );
    if (MotionConfig.infiniteAnimations) {
      _ctrl.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.storeTokens;
    final customGradient = widget.subtle
        ? tokens.backgroundGradient
        : (tokens.authBackgroundGradient ?? tokens.backgroundGradient);

    // Themes with an explicit calm background gradient render it even with glass off,
    // without loud drifting orbs competing with product photos or gradient buy buttons.
    if (customGradient != null) {
      final isDark = Theme.of(context).brightness == Brightness.dark;
      return IgnorePointer(
        child: Stack(
          fit: StackFit.expand,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(gradient: customGradient),
            ),
            if (tokens.hasGraffitiBackdrop)
              RepaintBoundary(
                child: CustomPaint(
                  painter: _MinimalGraffitiPainter(
                    isDark: isDark,
                    inkColor: tokens.textPrimary,
                    accentColor: tokens.buyActionColor,
                    secondaryColor: tokens.secondaryAccent,
                    subtle: widget.subtle,
                  ),
                ),
              ),
          ],
        ),
      );
    }

    if (!tokens.glassEnabled) {
      return const SizedBox.shrink();
    }

    final scale = (widget.subtle ? 0.72 : 1.0) *
        (0.45 + tokens.glassStrength * 0.65);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final darkBoost = isDark ? 1.15 : 1.0;

    final topOrb = RepaintBoundary(
      child: _RadialOrb(
        size: widget.subtle ? 320 : 280,
        color: tokens.buyActionColor.withValues(
          alpha: (0.20 * scale * darkBoost).clamp(0.0, 0.34),
        ),
      ),
    );
    final midOrb = RepaintBoundary(
      child: _RadialOrb(
        size: widget.subtle ? 300 : 250,
        color: tokens.glassHighlight.withValues(
          alpha: (0.28 * scale * darkBoost).clamp(0.0, 0.40),
        ),
      ),
    );
    final bottomOrb = RepaintBoundary(
      child: _RadialOrb(
        size: widget.subtle ? 340 : 310,
        color: tokens.secondaryAccent.withValues(
          alpha: (0.18 * scale * darkBoost).clamp(0.0, 0.30),
        ),
      ),
    );

    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  tokens.background,
                  Color.lerp(
                    tokens.background,
                    tokens.buyActionColor,
                    (isDark ? 0.06 : 0.035) * scale,
                  )!,
                  Color.lerp(
                    tokens.background,
                    tokens.secondaryAccent,
                    (isDark ? 0.05 : 0.03) * scale,
                  )!,
                ],
              ),
            ),
          ),
          Positioned(
            top: -95,
            left: -70,
            child: AnimatedBuilder(
              animation: _ctrl,
              builder: (_, child) {
                final t = _ctrl.value;
                return Transform.translate(
                  offset: Offset(
                    math.sin(t * math.pi * 2) * 28,
                    math.cos(t * math.pi * 2) * 22,
                  ),
                  child: child,
                );
              },
              child: topOrb,
            ),
          ),
          Positioned(
            top: widget.subtle ? 260 : 180,
            right: -95,
            child: AnimatedBuilder(
              animation: _ctrl,
              builder: (_, child) {
                final t = _ctrl.value;
                return Transform.translate(
                  offset: Offset(
                    math.cos(t * math.pi * 2) * 20,
                    math.sin(t * math.pi * 2) * 24,
                  ),
                  child: child,
                );
              },
              child: midOrb,
            ),
          ),
          Positioned(
            bottom: -100,
            left: widget.subtle ? -40 : null,
            right: widget.subtle ? null : -55,
            child: AnimatedBuilder(
              animation: _ctrl,
              builder: (_, child) {
                final t = _ctrl.value;
                return Transform.translate(
                  offset: Offset(
                    -math.sin(t * math.pi * 2) * 24,
                    -math.cos(t * math.pi * 2) * 18,
                  ),
                  child: child,
                );
              },
              child: bottomOrb,
            ),
          ),
        ],
      ),
    );
  }
}

class _MinimalGraffitiPainter extends CustomPainter {
  const _MinimalGraffitiPainter({
    required this.isDark,
    required this.inkColor,
    required this.accentColor,
    required this.secondaryColor,
    required this.subtle,
  });

  final bool isDark;
  final Color inkColor;
  final Color accentColor;
  final Color secondaryColor;
  final bool subtle;

  void _drawSpark(Canvas canvas, Offset c, double r, Paint paint) {
    final p = Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx + r * 0.14, c.dy - r * 0.14, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx + r * 0.14, c.dy + r * 0.14, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx - r * 0.14, c.dy + r * 0.14, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx - r * 0.14, c.dy - r * 0.14, c.dx, c.dy - r)
      ..close();
    canvas.drawPath(p, paint);
  }

  void _drawCrown(Canvas canvas, Offset center, double width, Paint paint) {
    final h = width * 0.56;
    final left = center.dx - width / 2;
    final right = center.dx + width / 2;
    final top = center.dy - h / 2;
    final bottom = center.dy + h / 2;
    final path = Path()
      ..moveTo(left + width * 0.08, bottom)
      ..lineTo(left, top + h * 0.25)
      ..lineTo(left + width * 0.28, top + h * 0.58)
      ..lineTo(center.dx, top)
      ..lineTo(right - width * 0.28, top + h * 0.58)
      ..lineTo(right, top + h * 0.25)
      ..lineTo(right - width * 0.08, bottom)
      ..quadraticBezierTo(center.dx, bottom + h * 0.10, left + width * 0.08, bottom);
    canvas.drawPath(path, paint);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final baseBoost = subtle ? 1.0 : 1.28;
    final inkAlpha = ((isDark ? 0.068 : 0.052) * baseBoost).clamp(0.0, 0.11);
    final accentAlpha = ((isDark ? 0.095 : 0.070) * baseBoost).clamp(0.0, 0.14);

    final fineInk = Paint()
      ..color = inkColor.withValues(alpha: inkAlpha)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final boldArc = Paint()
      ..color = accentColor.withValues(alpha: accentAlpha)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;

    final dotPaint = Paint()
      ..color = secondaryColor.withValues(alpha: accentAlpha * 0.9)
      ..style = PaintingStyle.fill;

    final sparkPaint = Paint()
      ..color = accentColor.withValues(alpha: accentAlpha * 1.1)
      ..style = PaintingStyle.fill;

    // 1. Top-right sweeping spray-stroke double curve
    final topRightArc = Path()
      ..moveTo(w * 0.64, h * -0.02)
      ..cubicTo(w * 0.72, h * 0.09, w * 0.90, h * 0.07, w * 1.04, h * 0.16);
    canvas.drawPath(topRightArc, boldArc);

    final topRightGhost = Path()
      ..moveTo(w * 0.70, h * -0.01)
      ..cubicTo(w * 0.78, h * 0.07, w * 0.92, h * 0.05, w * 1.05, h * 0.12);
    canvas.drawPath(topRightGhost, fineInk..strokeWidth = 1.1);

    // 2. Top-left diagonal hatch ticks (minimal streetwear cadence)
    for (int i = 0; i < 4; i++) {
      final ox = 16.0 + i * 11.0;
      canvas.drawLine(
        Offset(ox, h * 0.07 + i * 2.5),
        Offset(ox + 9.0, h * 0.05 + i * 2.5),
        fineInk..strokeWidth = 1.4,
      );
    }

    // 3. Minimalist hollow street crown rotated slightly on upper-right edge
    canvas.save();
    canvas.translate(w * 0.88, h * 0.24);
    canvas.rotate(0.22);
    _drawCrown(canvas, Offset.zero, 34, fineInk..strokeWidth = 1.5);
    canvas.restore();

    // 4. Mid-left faint spray halftone dot cluster
    const cols = 4;
    const rows = 5;
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        final radius = (1.9 - (r + c) * 0.18).clamp(0.7, 2.0);
        canvas.drawCircle(
          Offset(14.0 + c * 11.0, h * 0.42 + r * 11.0),
          radius,
          dotPaint,
        );
      }
    }

    // 5. Lower-right subtle geometric stencil ring & crosshair
    final ringCenter = Offset(w * 0.94, h * 0.68);
    canvas.drawCircle(ringCenter, 46, fineInk..strokeWidth = 1.2);
    canvas.drawCircle(
      ringCenter,
      26,
      Paint()
        ..color = accentColor.withValues(alpha: accentAlpha * 0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    canvas.drawLine(
      ringCenter + const Offset(-10, 0),
      ringCenter + const Offset(10, 0),
      fineInk..strokeWidth = 1.1,
    );
    canvas.drawLine(
      ringCenter + const Offset(0, -10),
      ringCenter + const Offset(0, 10),
      fineInk..strokeWidth = 1.1,
    );

    // 6. Bottom-left dynamic tag swoosh underline
    final swoosh = Path()
      ..moveTo(w * -0.04, h * 0.84)
      ..cubicTo(w * 0.14, h * 0.78, w * 0.28, h * 0.88, w * 0.46, h * 0.82);
    canvas.drawPath(swoosh, boldArc..strokeWidth = 2.0);
    final swooshEcho = Path()
      ..moveTo(w * 0.02, h * 0.87)
      ..quadraticBezierTo(w * 0.18, h * 0.84, w * 0.34, h * 0.86);
    canvas.drawPath(swooshEcho, fineInk..strokeWidth = 1.1);

    // 7. Crisp 4-point editorial sparkles
    _drawSpark(canvas, Offset(w * 0.16, h * 0.15), 8.5, sparkPaint);
    _drawSpark(canvas, Offset(w * 0.82, h * 0.46), 7.0, sparkPaint);
    _drawSpark(canvas, Offset(w * 0.24, h * 0.72), 6.0, sparkPaint);
    _drawSpark(canvas, Offset(w * 0.72, h * 0.89), 9.0, sparkPaint);
  }

  @override
  bool shouldRepaint(covariant _MinimalGraffitiPainter oldDelegate) =>
      oldDelegate.isDark != isDark ||
      oldDelegate.inkColor != inkColor ||
      oldDelegate.accentColor != accentColor ||
      oldDelegate.secondaryColor != secondaryColor ||
      oldDelegate.subtle != subtle;
}

class _RadialOrb extends StatelessWidget {
  const _RadialOrb({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color, color.withValues(alpha: 0)],
        ),
      ),
    );
  }
}

/// 3D Flipping Payment Card for Checkout (flips smoothly when CVV is focused).
class InteractiveCreditCard3D extends StatelessWidget {
  const InteractiveCreditCard3D({
    super.key,
    required this.cardNumber,
    required this.holderName,
    required this.expiry,
    required this.cvv,
    required this.showBack,
  });

  final String cardNumber;
  final String holderName;
  final String expiry;
  final String cvv;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    final tokens = context.storeTokens;
    final cleanDigits = cardNumber.replaceAll(RegExp(r'\D'), '');
    final padded = cleanDigits.padRight(16, 'â€¢');
    final formattedNum =
        '${padded.substring(0, 4)}  ${padded.substring(4, 8)}  ${padded.substring(8, 12)}  ${padded.substring(12, 16)}';

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: showBack ? math.pi : 0),
      duration: const Duration(milliseconds: 520),
      curve: Curves.easeInOutCubic,
      builder: (_, angle, _) {
        final isBackVisible = angle > math.pi / 2;
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0012)
            ..rotateY(angle),
          child: Container(
            height: 174,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  tokens.buyActionColor,
                  tokens.secondaryAccent,
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: tokens.buyActionColor.withValues(alpha: 0.28),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: isBackVisible
                ? Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.rotationY(math.pi),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          height: 36,
                          color: Colors.black87,
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                cvv.isEmpty ? 'CVV â€¢â€¢â€¢' : 'CVV $cvv',
                                style: const TextStyle(
                                  color: Colors.black,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Text(
                          '256-BIT ENCRYPTED CHECKOUT',
                          style: TextStyle(
                            color: tokens.buyActionForeground
                                .withValues(alpha: 0.75),
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ],
                    ),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Icon(
                            Icons.contactless_rounded,
                            color: tokens.buyActionForeground,
                            size: 26,
                          ),
                          Text(
                            cleanDigits.startsWith('4')
                                ? 'VISA'
                                : (cleanDigits.startsWith('5')
                                    ? 'MASTERCARD'
                                    : 'CARD'),
                            style: TextStyle(
                              color: tokens.buyActionForeground,
                              fontWeight: FontWeight.w900,
                              fontSize: 15,
                              letterSpacing: 1.4,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        formattedNum,
                        style: TextStyle(
                          color: tokens.buyActionForeground,
                          fontSize: 17.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.4,
                        ),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'CARDHOLDER',
                                  style: TextStyle(
                                    color: tokens.buyActionForeground
                                        .withValues(alpha: 0.7),
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  holderName.trim().isEmpty
                                      ? 'YOUR NAME'
                                      : holderName.trim().toUpperCase(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: tokens.buyActionForeground,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                'EXPIRES',
                                style: TextStyle(
                                  color: tokens.buyActionForeground
                                      .withValues(alpha: 0.7),
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                expiry.trim().isEmpty ? 'MM/YY' : expiry.trim(),
                                style: TextStyle(
                                  color: tokens.buyActionForeground,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
          ),
        );
      },
    );
  }
}

/// Particle burst confetti animation for order confirmation celebration.
class ConfettiBurstOverlay extends StatefulWidget {
  const ConfettiBurstOverlay({super.key, this.height = 140});

  final double height;

  @override
  State<ConfettiBurstOverlay> createState() => _ConfettiBurstOverlayState();
}

class _ConfettiBurstOverlayState extends State<ConfettiBurstOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final List<_ConfettiParticle> _particles;

  @override
  void initState() {
    super.initState();
    final rng = math.Random(42);
    const palette = [
      Color(0xFF10B981),
      Color(0xFFF59E0B),
      Color(0xFF2563EB),
      Color(0xFFD96B43),
      Color(0xFFC6FF00),
      Color(0xFFEC4899),
    ];
    _particles = List.generate(28, (i) {
      final angle = -math.pi + rng.nextDouble() * math.pi;
      final speed = 50 + rng.nextDouble() * 95;
      return _ConfettiParticle(
        vx: math.cos(angle) * speed,
        vy: math.sin(angle) * speed,
        size: 5 + rng.nextDouble() * 5,
        color: palette[i % palette.length],
        spin: (rng.nextDouble() - 0.5) * 8,
      );
    });
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (_, _) => CustomPaint(
          painter: _ConfettiPainter(
            t: _ctrl.value,
            particles: _particles,
          ),
        ),
      ),
    );
  }
}

class _ConfettiParticle {
  const _ConfettiParticle({
    required this.vx,
    required this.vy,
    required this.size,
    required this.color,
    required this.spin,
  });

  final double vx;
  final double vy;
  final double size;
  final Color color;
  final double spin;
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter({required this.t, required this.particles});

  final double t;
  final List<_ConfettiParticle> particles;

  @override
  void paint(Canvas canvas, Size size) {
    final origin = Offset(size.width / 2, size.height * 0.62);
    const gravity = 150.0;
    final opacity = (1 - Curves.easeIn.transform(t)).clamp(0.0, 1.0);

    for (final p in particles) {
      final dx = origin.dx + p.vx * t;
      final dy = origin.dy + p.vy * t + 0.5 * gravity * t * t;
      canvas.save();
      canvas.translate(dx, dy);
      canvas.rotate(p.spin * t);
      final paint = Paint()..color = p.color.withValues(alpha: opacity);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset.zero,
            width: p.size,
            height: p.size * 0.6,
          ),
          const Radius.circular(2),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) =>
      oldDelegate.t != t;
}

/// Smooth progressive Bezier Revenue Area Chart for Admin Store Overview.
class AnimatedRevenueChart extends StatelessWidget {
  const AnimatedRevenueChart({
    super.key,
    required this.points,
    required this.labels,
  });

  final List<double> points;
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    final tokens = context.storeTokens;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (_, progress, _) {
        return Column(
          children: [
            SizedBox(
              height: 140,
              width: double.infinity,
              child: CustomPaint(
                painter: _RevenueChartPainter(
                  points: points,
                  progress: progress,
                  lineColor: tokens.buyActionColor,
                  accentColor: tokens.secondaryAccent,
                  gridColor: tokens.borderColor,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: labels
                  .map(
                    (l) => Text(
                      l,
                      style: TextStyle(
                        fontSize: 10.5,
                        color: tokens.textMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
        );
      },
    );
  }
}

class _RevenueChartPainter extends CustomPainter {
  _RevenueChartPainter({
    required this.points,
    required this.progress,
    required this.lineColor,
    required this.accentColor,
    required this.gridColor,
  });

  final List<double> points;
  final double progress;
  final Color lineColor;
  final Color accentColor;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    // Baseline & grid lines
    final gridPaint = Paint()
      ..color = gridColor.withValues(alpha: 0.45)
      ..strokeWidth = 1;
    for (int i = 1; i <= 3; i++) {
      final y = size.height * (i / 4);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    if (points.length < 2) return;
    final maxVal = points.reduce(math.max);
    final effectiveMax = maxVal <= 0 ? 1.0 : maxVal * 1.15;

    final coords = <Offset>[];
    for (int i = 0; i < points.length; i++) {
      final x = (i / (points.length - 1)) * size.width;
      final normalized = (points[i] / effectiveMax).clamp(0.0, 1.0);
      final y = size.height - (normalized * (size.height - 20)) - 10;
      coords.add(Offset(x, y));
    }

    final path = Path()..moveTo(coords.first.dx, coords.first.dy);
    for (int i = 0; i < coords.length - 1; i++) {
      final p0 = coords[i];
      final p1 = coords[i + 1];
      final midX = (p0.dx + p1.dx) / 2;
      path.cubicTo(midX, p0.dy, midX, p1.dy, p1.dx, p1.dy);
    }

    // Progressive path reveal
    final metric = path.computeMetrics().first;
    final extracted = metric.extractPath(0, metric.length * progress);

    final fillPath = Path.from(extracted)
      ..lineTo(
        coords.first.dx + (size.width * progress),
        size.height,
      )
      ..lineTo(0, size.height)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          lineColor.withValues(alpha: 0.28),
          lineColor.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(fillPath, fillPaint);

    final strokePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(extracted, strokePaint);

    // Draw data dots up to current reveal progress
    final dotFill = Paint()..color = accentColor;
    final dotBorder = Paint()
      ..color = Colors.white
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    for (int i = 0; i < coords.length; i++) {
      final threshold = i / (coords.length - 1);
      if (progress >= threshold) {
        canvas.drawCircle(coords[i], 4.5, dotFill);
        canvas.drawCircle(coords[i], 4.5, dotBorder);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _RevenueChartPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.points != points;
}

/// Visual scanner laser line over uploaded images during Image Search.
class ImageScanLaserOverlay extends StatefulWidget {
  const ImageScanLaserOverlay({super.key, required this.child});

  final Widget child;

  @override
  State<ImageScanLaserOverlay> createState() => _ImageScanLaserOverlayState();
}

class _ImageScanLaserOverlayState extends State<ImageScanLaserOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    if (MotionConfig.infiniteAnimations) {
      _ctrl.repeat(reverse: true);
    } else {
      _ctrl.value = 0.5;
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accent = context.storeTokens.buyActionColor;
    return Stack(
      children: [
        widget.child,
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _ctrl,
              builder: (_, _) {
                return Align(
                  alignment: Alignment(0, _ctrl.value * 2 - 1),
                  child: Container(
                    height: 3,
                    decoration: BoxDecoration(
                      color: accent,
                      boxShadow: [
                        BoxShadow(
                          color: accent.withValues(alpha: 0.8),
                          blurRadius: 10,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

// ============================================================================
// #1: FLYING PRODUCT ARC TO BAG ENGINE
// ============================================================================

/// Coordinates active Bag targets and launches GPU-accelerated Bezier flights.
class FlyToBag {
  static final List<_BagTargetRegistration> _targets = [];

  static void register(GlobalKey key, VoidCallback onLanded) {
    _targets.removeWhere((t) => t.key == key);
    _targets.add(_BagTargetRegistration(key: key, onLanded: onLanded));
  }

  static void unregister(GlobalKey key) {
    _targets.removeWhere((t) => t.key == key);
  }

  static _BagTargetRegistration? _activeTarget() {
    for (final t in _targets.reversed) {
      final ctx = t.key.currentContext;
      if (ctx == null || !ctx.mounted) continue;
      final ro = ctx.findRenderObject();
      if (ro is RenderBox && ro.hasSize && ro.attached) {
        return t;
      }
    }
    return null;
  }

  /// Launches a flying visual from [fromContext] along a quadratic Bezier arc
  /// straight into the most recently active Bag icon.
  static void launch({
    required BuildContext fromContext,
    required Widget visual,
    Color? ringColor,
  }) {
    final overlay = Overlay.maybeOf(fromContext, rootOverlay: true);
    final target = _activeTarget();
    if (overlay == null || target == null) return;

    final overlayBox = overlay.context.findRenderObject();
    final fromBox = fromContext.findRenderObject();
    final toBox = target.key.currentContext?.findRenderObject();
    if (overlayBox is! RenderBox ||
        fromBox is! RenderBox ||
        toBox is! RenderBox ||
        !fromBox.hasSize ||
        !toBox.hasSize) {
      target.onLanded();
      return;
    }

    final fromOffset = fromBox.localToGlobal(Offset.zero, ancestor: overlayBox);
    final toOffset = toBox.localToGlobal(Offset.zero, ancestor: overlayBox);
    final startCenter = fromOffset +
        Offset(fromBox.size.width / 2, fromBox.size.height / 2);
    final endCenter =
        toOffset + Offset(toBox.size.width / 2, toBox.size.height / 2);

    HapticFeedback.lightImpact();

    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _FlyingArcItem(
        start: startCenter,
        end: endCenter,
        ringColor: ringColor ?? const Color(0xFFFF4D2D),
        visual: visual,
        onImpact: () {
          HapticFeedback.mediumImpact();
          target.onLanded();
        },
        onComplete: () {
          if (entry.mounted) entry.remove();
        },
      ),
    );
    overlay.insert(entry);
  }
}

class _BagTargetRegistration {
  _BagTargetRegistration({required this.key, required this.onLanded});
  final GlobalKey key;
  final VoidCallback onLanded;
}

/// Wraps any Bag icon/button so flying products target it and trigger a squash bounce.
class FlyToBagTarget extends StatefulWidget {
  const FlyToBagTarget({super.key, required this.child});

  final Widget child;

  @override
  State<FlyToBagTarget> createState() => _FlyToBagTargetState();
}

class _FlyToBagTargetState extends State<FlyToBagTarget>
    with SingleTickerProviderStateMixin {
  final _key = GlobalKey();
  late final AnimationController _bounceCtrl;

  @override
  void initState() {
    super.initState();
    _bounceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
    FlyToBag.register(_key, _triggerBounce);
  }

  void _triggerBounce() {
    if (!mounted) return;
    _bounceCtrl.forward(from: 0.0);
  }

  @override
  void dispose() {
    FlyToBag.unregister(_key);
    _bounceCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _bounceCtrl,
      builder: (_, child) {
        final t = _bounceCtrl.value;
        final wave = math.sin(t * math.pi * 2.5) * (1.0 - t);
        final scaleX = 1.0 + wave * 0.22;
        final scaleY = 1.0 - wave * 0.18;
        return Transform(
          key: _key,
          alignment: Alignment.center,
          transform: Matrix4.diagonal3Values(scaleX, scaleY, 1.0),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

class _FlyingArcItem extends StatefulWidget {
  const _FlyingArcItem({
    required this.start,
    required this.end,
    required this.ringColor,
    required this.visual,
    required this.onImpact,
    required this.onComplete,
  });

  final Offset start;
  final Offset end;
  final Color ringColor;
  final Widget visual;
  final VoidCallback onImpact;
  final VoidCallback onComplete;

  @override
  State<_FlyingArcItem> createState() => _FlyingArcItemState();
}

class _FlyingArcItemState extends State<_FlyingArcItem>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  bool _impacted = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 620),
    );
    _ctrl.addListener(() {
      if (!_impacted && _ctrl.value >= 0.84) {
        _impacted = true;
        widget.onImpact();
      }
    });
    _ctrl.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        widget.onComplete();
      }
    });
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dist = (widget.start - widget.end).distance;
    final arcLift = (dist * 0.28).clamp(80.0, 190.0);
    final control = Offset(
      (widget.start.dx + widget.end.dx) * 0.5,
      math.min(widget.start.dy, widget.end.dy) - arcLift,
    );

    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (_, child) {
          final raw = _ctrl.value;
          final t = Curves.easeInOutQuart.transform(raw);
          final inv = 1.0 - t;
          final dx = inv * inv * widget.start.dx +
              2 * inv * t * control.dx +
              t * t * widget.end.dx;
          final dy = inv * inv * widget.start.dy +
              2 * inv * t * control.dy +
              t * t * widget.end.dy;

          final scale = raw < 0.20
              ? 0.92 + Curves.easeOutBack.transform(raw / 0.20) * 0.34
              : 1.26 - Curves.easeInCubic.transform((raw - 0.20) / 0.80) * 0.98;
          final rotation = math.sin(t * math.pi) * 0.30;
          final opacity =
              raw > 0.82 ? (1.0 - (raw - 0.82) / 0.18).clamp(0.0, 1.0) : 1.0;

          return Stack(
            children: [
              Positioned(
                left: dx - 30,
                top: dy - 30,
                width: 60,
                height: 60,
                child: Opacity(
                  opacity: opacity,
                  child: Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..rotateZ(rotation)
                      ..scaleByDouble(scale, scale, 1.0, 1.0),
                    child: child,
                  ),
                ),
              ),
            ],
          );
        },
        child: RepaintBoundary(
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: widget.ringColor, width: 2),
              boxShadow: [
                BoxShadow(
                  color: widget.ringColor.withValues(alpha: 0.35),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: widget.visual,
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// #4: SMOOTH GPU CROSS-DISSOLVE THEME TRANSITION
// ============================================================================

/// Wraps the root MaterialApp child to perform a silky GPU cross-dissolve when
/// switching between light and dark themes (zero ClipPath/mask jank).
class ThemeRevealScope extends StatefulWidget {
  const ThemeRevealScope({super.key, required this.child});

  final Widget child;

  static _ThemeRevealScopeState? _active;

  /// Captures the current frame, invokes [toggleTheme], and smoothly dissolves
  /// the previous theme away to reveal the new theme underneath.
  static Future<void> toggleWithReveal({
    BuildContext? originContext,
    required Future<void> Function() toggleTheme,
  }) async {
    final state = _active;
    if (state == null || !state.mounted) {
      await toggleTheme();
      return;
    }
    await state._startDissolve(toggleTheme);
  }

  @override
  State<ThemeRevealScope> createState() => _ThemeRevealScopeState();
}

class _ThemeRevealScopeState extends State<ThemeRevealScope>
    with SingleTickerProviderStateMixin {
  final _boundaryKey = GlobalKey();
  late final AnimationController _ctrl;
  ui.Image? _snapshot;
  bool _animating = false;

  @override
  void initState() {
    super.initState();
    ThemeRevealScope._active = this;
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );
    _ctrl.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        final old = _snapshot;
        if (mounted) {
          setState(() {
            _snapshot = null;
            _animating = false;
          });
        }
        old?.dispose();
      }
    });
  }

  Future<void> _startDissolve(Future<void> Function() toggleTheme) async {
    if (_animating) {
      await toggleTheme();
      return;
    }
    ui.Image? captured;
    try {
      final ro = _boundaryKey.currentContext?.findRenderObject();
      if (ro is RenderRepaintBoundary) {
        final dpr = MediaQuery.maybeDevicePixelRatioOf(context) ?? 2.0;
        captured = await ro.toImage(pixelRatio: math.min(dpr, 1.5));
      }
    } catch (_) {
      captured = null;
    }

    if (captured == null || !mounted) {
      await toggleTheme();
      return;
    }

    setState(() {
      _snapshot = captured;
      _animating = true;
    });
    HapticFeedback.selectionClick();
    await toggleTheme();
    await WidgetsBinding.instance.endOfFrame;
    if (mounted) {
      _ctrl.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    if (identical(ThemeRevealScope._active, this)) {
      ThemeRevealScope._active = null;
    }
    _snapshot?.dispose();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        RepaintBoundary(key: _boundaryKey, child: widget.child),
        if (_snapshot != null)
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _ctrl,
                builder: (_, child) {
                  final t = Curves.easeInOutCubic.transform(_ctrl.value);
                  final opacity = (1.0 - t).clamp(0.0, 1.0);
                  final scale = 1.0 + (t * 0.012);
                  return Opacity(
                    opacity: opacity,
                    child: Transform.scale(
                      scale: scale,
                      alignment: Alignment.center,
                      child: child,
                    ),
                  );
                },
                child: RawImage(
                  image: _snapshot,
                  fit: BoxFit.cover,
                  filterQuality: FilterQuality.low,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

// ============================================================================
// #6: DIRECTIONAL DEPTH TAB TRANSITIONS
// ============================================================================

/// Smooth directional slide + depth scale transition between IndexedStack tabs.
/// Keeps every tab's state & scroll position alive while matching nav pill direction.
class DirectionalTabStack extends StatefulWidget {
  const DirectionalTabStack({
    super.key,
    required this.index,
    required this.children,
  });

  final int index;
  final List<Widget> children;

  @override
  State<DirectionalTabStack> createState() => _DirectionalTabStackState();
}

class _DirectionalTabStackState extends State<DirectionalTabStack>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
      value: 1.0,
    );
  }

  @override
  void didUpdateWidget(covariant DirectionalTabStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index) {
      _ctrl.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (_, child) {
          final t = Curves.easeOutCubic.transform(_ctrl.value);
          return Opacity(
            opacity: 0.85 + 0.15 * t,
            child: child,
          );
        },
        child: IndexedStack(
          index: widget.index,
          children: [
            for (final child in widget.children) RepaintBoundary(child: child),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// SCROLL GESTURE: SIMPLE ZERO-JANK PASS-THROUGH
// ============================================================================

/// Keeps scrolling completely native and lag-free across long product grids.
class ScrollWaveCard extends StatelessWidget {
  const ScrollWaveCard({
    super.key,
    required this.index,
    required this.child,
  });

  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

// ============================================================================
// GLOBAL WATER-GLASS TOUCH RIPPLE & LIQUID WAKE OVERLAY
// ============================================================================

class _WaterDrop {
  _WaterDrop({
    required this.origin,
    required this.bornAt,
    required this.maxRadius,
    required this.lifetimeMs,
    this.isWake = false,
  });

  final Offset origin;
  final Duration bornAt;
  final double maxRadius;
  final double lifetimeMs;
  final bool isWake;
}

/// App-wide non-blocking liquid water-glass touch ripple & trailing wake overlay.
///
/// Mount once in `MaterialApp.builder`. Every tap/press anywhere in the app
/// spawns concentric glass-water refraction ripples; dragging leaves a delicate
/// fading wake of luminous droplets. Stops its ticker completely when idle.
class WaterGlassTouchOverlay extends StatefulWidget {
  const WaterGlassTouchOverlay({super.key, required this.child});

  final Widget child;

  @override
  State<WaterGlassTouchOverlay> createState() => _WaterGlassTouchOverlayState();
}

class _WaterGlassTouchOverlayState extends State<WaterGlassTouchOverlay>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final List<_WaterDrop> _drops = [];
  Duration _elapsed = Duration.zero;
  Offset? _lastWakePos;
  Offset? _heldPos;
  bool _running = false;
  int _paintVersion = 0;
  final ValueNotifier<int> _tickNotifier = ValueNotifier<int>(0);

  static const int _maxDrops = 16;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
  }

  @override
  void dispose() {
    _ticker.dispose();
    _tickNotifier.dispose();
    super.dispose();
  }

  void _ensureRunning() {
    if (!_running && mounted) {
      _running = true;
      _elapsed = Duration.zero;
      _ticker.start();
    }
  }

  void _onTick(Duration elapsed) {
    _elapsed = elapsed;
    _drops.removeWhere((d) {
      final age = (_elapsed - d.bornAt).inMicroseconds / 1000.0;
      return age >= d.lifetimeMs;
    });
    _paintVersion++;
    _tickNotifier.value = _paintVersion;
    if (_drops.isEmpty && _heldPos == null && _running) {
      _running = false;
      _ticker.stop();
      _elapsed = Duration.zero;
    }
  }

  void _spawnDrop(Offset pos, {bool isWake = false}) {
    if (_drops.length >= _maxDrops) {
      _drops.removeAt(0);
    }
    _ensureRunning();
    _drops.add(
      _WaterDrop(
        origin: pos,
        bornAt: _elapsed,
        maxRadius: isWake ? 38.0 : 88.0,
        lifetimeMs: isWake ? 420.0 : 660.0,
        isWake: isWake,
      ),
    );
    _paintVersion++;
    _tickNotifier.value = _paintVersion;
  }

  void _onDown(PointerDownEvent e, bool enabled) {
    if (!enabled) return;
    _heldPos = e.position;
    _lastWakePos = e.position;
    _spawnDrop(e.position);
  }

  void _onMove(PointerMoveEvent e, bool enabled) {
    if (!enabled) return;
    _heldPos = e.position;
    final last = _lastWakePos;
    if (last == null || (e.position - last).distance >= 22.0) {
      _lastWakePos = e.position;
      _spawnDrop(e.position, isWake: true);
    }
  }

  void _onUpOrCancel(PointerEvent _) {
    _heldPos = null;
    _lastWakePos = null;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.storeTokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final enabled = tokens.glassEnabled && MotionConfig.infiniteAnimations;

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (e) => _onDown(e, enabled),
      onPointerMove: (e) => _onMove(e, enabled),
      onPointerUp: _onUpOrCancel,
      onPointerCancel: _onUpOrCancel,
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          widget.child,
          if (enabled)
            Positioned.fill(
              child: IgnorePointer(
                child: RepaintBoundary(
                  child: AnimatedBuilder(
                    animation: _tickNotifier,
                    builder: (_, _) => CustomPaint(
                      painter: _WaterGlassPainter(
                        drops: _drops,
                        elapsed: _elapsed,
                        heldPos: _heldPos,
                        isDark: isDark,
                        strength: tokens.glassStrength,
                        accent: tokens.glassHighlight,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _WaterGlassPainter extends CustomPainter {
  const _WaterGlassPainter({
    required this.drops,
    required this.elapsed,
    required this.heldPos,
    required this.isDark,
    required this.strength,
    required this.accent,
  });

  final List<_WaterDrop> drops;
  final Duration elapsed;
  final Offset? heldPos;
  final bool isDark;
  final double strength;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    if (drops.isEmpty && heldPos == null) return;
    final power = (0.55 + strength * 0.45).clamp(0.45, 1.0);

    // Subtle liquid lens sheen right under a held finger
    final held = heldPos;
    if (held != null) {
      const lensR = 34.0;
      canvas.drawCircle(
        held,
        lensR,
        Paint()
          ..shader = RadialGradient(
            colors: [
              Colors.white.withValues(alpha: (isDark ? 0.22 : 0.34) * power),
              accent.withValues(alpha: (isDark ? 0.14 : 0.16) * power),
              Colors.transparent,
            ],
            stops: const [0.0, 0.55, 1.0],
          ).createShader(Rect.fromCircle(center: held, radius: lensR)),
      );
      canvas.drawCircle(
        held,
        14.0,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.15
          ..color = Colors.white.withValues(alpha: (isDark ? 0.38 : 0.62) * power),
      );
    }

    for (final d in drops) {
      final ageMs = (elapsed - d.bornAt).inMicroseconds / 1000.0;
      if (ageMs < 0 || ageMs >= d.lifetimeMs) continue;
      final t = (ageMs / d.lifetimeMs).clamp(0.0, 1.0);
      final eased = Curves.easeOutCubic.transform(t);
      final fade = (1.0 - t) * (1.0 - t * 0.25) * power;
      final r = d.maxRadius * (d.isWake ? (0.18 + 0.82 * eased) : (0.09 + 0.91 * eased));

      // Delicate refraction shadow edge for visibility on light glass/white cards
      if (!isDark) {
        canvas.drawCircle(
          d.origin + const Offset(0, 1.0),
          r + 0.8,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = d.isWake ? 1.0 : 1.6
            ..color = Colors.black.withValues(alpha: (d.isWake ? 0.05 : 0.09) * fade),
        );
      }

      // Outer luminous water-crest ring
      canvas.drawCircle(
        d.origin,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = (d.isWake ? 1.4 : 2.3) * (1.0 - 0.55 * eased)
          ..color = Colors.white.withValues(
            alpha: (isDark ? (d.isWake ? 0.32 : 0.52) : (d.isWake ? 0.55 : 0.82)) * fade,
          ),
      );

      // Inner tinted caustic ring on primary tap droplets
      if (!d.isWake && r > 12.0) {
        final innerR = r * 0.64;
        canvas.drawCircle(
          d.origin,
          innerR,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.15
            ..color = accent.withValues(alpha: (isDark ? 0.30 : 0.38) * fade),
        );

        // Specular glint arc on top-left of water droplet
        final arcRect = Rect.fromCircle(center: d.origin, radius: r - 0.5);
        canvas.drawArc(
          arcRect,
          -math.pi * 0.82,
          math.pi * 0.42,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = 2.0 * (1.0 - 0.5 * eased)
            ..color = Colors.white.withValues(alpha: (isDark ? 0.55 : 0.88) * fade),
        );
      }

      // Soft watery gradient shimmer inside expanding ring
      if (r > 6.0) {
        canvas.drawCircle(
          d.origin,
          r,
          Paint()
            ..shader = RadialGradient(
              colors: [
                Colors.transparent,
                accent.withValues(
                  alpha: (isDark ? (d.isWake ? 0.08 : 0.14) : (d.isWake ? 0.09 : 0.15)) * fade,
                ),
                Colors.white.withValues(
                  alpha: (isDark ? 0.06 : 0.12) * fade,
                ),
                Colors.transparent,
              ],
              stops: const [0.48, 0.78, 0.94, 1.0],
            ).createShader(Rect.fromCircle(center: d.origin, radius: r)),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _WaterGlassPainter oldDelegate) => true;
}
