import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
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

/// iOS 26-style Liquid Glass toggle switch used across the entire app.
///
/// Features the signature wide pill thumb at rest that inflates taller than
/// the track into a crystal-clear translucent glass lens while pressed or
/// dragged, revealing the theme-colored track right underneath — keeping all
/// of SnapMart's exact theme colors (`tokens.buyActionColor`).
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
  late final AnimationController _slideCtrl;
  late final AnimationController _liftCtrl;
  bool _dragging = false;
  bool _pressed = false;
  double _dragStartVal = 0.0;
  double _dragStartX = 0.0;
  int? _activePointer;
  final ValueNotifier<int> _paintTick = ValueNotifier<int>(0);

  static const double _trackW = 62.0;
  static const double _trackH = 29.0;
  static const double _pad = 2.5;
  static const double _restThumbW = 36.0;
  static const double _restThumbH = _trackH - _pad * 2; // 24.0
  static const double _innerW = _trackW - _pad * 2; // 57.0

  @override
  void initState() {
    super.initState();
    _slideCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
      value: widget.value ? 1.0 : 0.0,
    );
    _liftCtrl = AnimationController.unbounded(vsync: this, value: 0.0);
  }

  @override
  void didUpdateWidget(covariant SquashSwitch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value && !_dragging) {
      final target = widget.value ? 1.0 : 0.0;
      _slideCtrl.animateTo(
        target,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
      );
      if (!_pressed) {
        _pulseTapLift();
      }
    }
  }

  Future<void> _pulseTapLift() async {
    if (!mounted) return;
    await _liftCtrl.animateWith(
      SpringSimulation(
        const SpringDescription(mass: 0.9, stiffness: 640.0, damping: 30.0),
        _liftCtrl.value,
        0.92,
        0.0,
      ),
    );
    if (!mounted || _pressed || _dragging) return;
    await _liftCtrl.animateWith(
      SpringSimulation(
        const SpringDescription(mass: 0.9, stiffness: 460.0, damping: 26.0),
        _liftCtrl.value,
        0.0,
        0.0,
      ),
    );
  }

  @override
  void dispose() {
    _slideCtrl.dispose();
    _liftCtrl.dispose();
    _paintTick.dispose();
    super.dispose();
  }

  void _handleToggle() {
    final cb = widget.onChanged;
    if (cb == null) return;
    HapticFeedback.selectionClick();
    final next = !widget.value;
    _slideCtrl.animateTo(
      next ? 1.0 : 0.0,
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
    );
    cb(next);
  }

  void _onPointerDown(PointerDownEvent e) {
    if (widget.onChanged == null || _activePointer != null) return;
    _activePointer = e.pointer;
    _pressed = true;
    _dragging = false;
    _dragStartX = e.localPosition.dx;
    _dragStartVal = _slideCtrl.value;
    _liftCtrl.animateWith(
      SpringSimulation(
        const SpringDescription(mass: 0.9, stiffness: 620.0, damping: 29.0),
        _liftCtrl.value,
        1.0,
        0.0,
      ),
    );
  }

  void _onPointerMove(PointerMoveEvent e) {
    if (e.pointer != _activePointer || widget.onChanged == null) return;
    final dx = e.localPosition.dx - _dragStartX;
    if (dx.abs() > 4.0) {
      _dragging = true;
    }
    if (_dragging) {
      const travel = _innerW - _restThumbW;
      _slideCtrl.value = (_dragStartVal + dx / travel).clamp(0.0, 1.0);
      _paintTick.value++;
    }
  }

  void _onPointerEnd(PointerEvent e, {required bool cancelled}) {
    if (e.pointer != _activePointer) return;
    _activePointer = null;
    final wasDragging = _dragging;
    final endVal = _slideCtrl.value;
    _pressed = false;
    _dragging = false;

    _liftCtrl.animateWith(
      SpringSimulation(
        const SpringDescription(mass: 1.0, stiffness: 360.0, damping: 23.0),
        _liftCtrl.value,
        0.0,
        -0.3,
      ),
    );

    if (!cancelled && wasDragging && widget.onChanged != null) {
      final next = endVal >= 0.5;
      _slideCtrl.animateTo(
        next ? 1.0 : 0.0,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
      if (next != widget.value) {
        HapticFeedback.selectionClick();
        widget.onChanged!(next);
      }
    } else if (!cancelled && !wasDragging) {
      // Wait for GestureDetector.onTap to toggle cleanly without double-fire
      _slideCtrl.animateTo(
        widget.value ? 1.0 : 0.0,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.storeTokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final enabled = widget.onChanged != null;
    final activeTrack = tokens.buyActionColor;
    final inactiveTrack = isDark
        ? Colors.white.withValues(alpha: 0.20)
        : Colors.black.withValues(alpha: 0.14);
    final merged = Listenable.merge([_slideCtrl, _liftCtrl, _paintTick]);

    return RepaintBoundary(
      child: Opacity(
        opacity: enabled ? 1.0 : 0.45,
        child: Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: enabled ? _onPointerDown : null,
          onPointerMove: enabled ? _onPointerMove : null,
          onPointerUp: enabled ? (e) => _onPointerEnd(e, cancelled: false) : null,
          onPointerCancel:
              enabled ? (e) => _onPointerEnd(e, cancelled: true) : null,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: enabled ? _handleToggle : null,
            child: Semantics(
              toggled: widget.value,
              enabled: enabled,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
                child: AnimatedBuilder(
                  animation: merged,
                  builder: (_, _) {
                    final slideT =
                        Curves.easeInOutCubic.transform(_slideCtrl.value);
                    final liftRaw = _liftCtrl.value;
                    final lift = liftRaw.clamp(0.0, 1.0);

                    // Signature iOS 26 thumb swell: wide pill expands taller
                    // & wider, breaking cleanly above & below the track edge.
                    final thumbW = (_restThumbW + 7.0 * liftRaw)
                        .clamp(_restThumbW - 2.0, _restThumbW + 10.0);
                    final thumbH = (_restThumbH + 14.0 * liftRaw)
                        .clamp(_restThumbH - 2.0, _restThumbH + 18.0);

                    // Keep thumb centered on its rest endpoint while inflating
                    const restTravel = _innerW - _restThumbW;
                    final restCenterX =
                        _pad + _restThumbW / 2 + restTravel * slideT;
                    final x = restCenterX - thumbW / 2;
                    final y = (_trackH - thumbH) / 2;

                    final trackColor =
                        Color.lerp(inactiveTrack, activeTrack, slideT)!;

                    // Morph thumb from crisp white (rest) -> clear Liquid Glass
                    // magnifying droplet (pressed/sliding) showing track beneath!
                    final restThumbFill = isDark
                        ? const Color(0xFFF3F4F6)
                        : Colors.white;
                    final glassThumbFill = isDark
                        ? Colors.white.withValues(alpha: 0.18)
                        : Colors.white.withValues(alpha: 0.34);
                    final thumbFill =
                        Color.lerp(restThumbFill, glassThumbFill, lift)!;

                    return SizedBox(
                      width: _trackW,
                      height: _trackH,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          // Stadium track (keeps exact SnapMart theme accent!)
                          Positioned.fill(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: trackColor,
                                borderRadius:
                                    BorderRadius.circular(_trackH / 2),
                                border: tokens.isBrutalist
                                    ? Border.all(
                                        color: tokens.borderColor,
                                        width: 2,
                                      )
                                    : null,
                              ),
                            ),
                          ),
                          // Wide pill / floating Liquid Glass magnifying thumb
                          Positioned(
                            left: x,
                            top: y,
                            width: thumbW,
                            height: thumbH,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: thumbFill,
                                borderRadius:
                                    BorderRadius.circular(thumbH / 2),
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
                                            alpha: 0.18 + 0.10 * lift,
                                          ),
                                          blurRadius: 5.0 + 9.0 * lift,
                                          spreadRadius: -0.5,
                                          offset: Offset(0, 1.5 + 2.5 * lift),
                                        ),
                                      ],
                              ),
                              child: CustomPaint(
                                foregroundPainter: _LiquidGlassLensPainter(
                                  radius: thumbH / 2,
                                  intensity: 0.18 + 0.82 * lift,
                                  isDark: isDark,
                                ),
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
    // Only touching or dragging the SquashSwitch button itself toggles the row;
    // tapping the title/subtitle text will never accidentally flip the switch.
    return ListTile(
      dense: dense,
      enabled: enabled,
      contentPadding: contentPadding,
      leading: secondary,
      title: title,
      subtitle: subtitle,
      trailing: SquashSwitch(value: value, onChanged: onChanged),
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
    this.iconSize = 23,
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
  late final AnimationController _liftCtrl;
  double _fromIndex = 0;
  double _toIndex = 0;
  bool _pointerActive = false;
  bool _isDragging = false;
  double _dragCenterX = 0.0;
  double _dragPullY = 0.0;
  double _dragVelocityX = 0.0;
  double _slotW = 72.0;
  double _barW = 360.0;
  Offset _touchLocal = Offset.zero;
  int? _activePointer;
  int _hoveredIndex = 0;
  int _downIndex = 0;
  double _downX = 0.0;
  final ValueNotifier<int> _dragTick = ValueNotifier<int>(0);

  @override
  void initState() {
    super.initState();
    _fromIndex = widget.selectedIndex.toDouble();
    _toIndex = _fromIndex;
    _hoveredIndex = widget.selectedIndex;
    _glideCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
      value: 1.0,
    );
    _liftCtrl = AnimationController.unbounded(vsync: this, value: 0.0);
  }

  @override
  void didUpdateWidget(covariant SlidingPillNavBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedIndex != widget.selectedIndex) {
      final target = widget.selectedIndex.toDouble();
      // If a drag-release just started gliding to this exact target, keep it seamless.
      if (_glideCtrl.isAnimating && (_toIndex - target).abs() < 0.001) {
        _hoveredIndex = widget.selectedIndex;
        return;
      }
      final t = Curves.easeInOutCubic.transform(_glideCtrl.value);
      _fromIndex = _fromIndex + (_toIndex - _fromIndex) * t;
      _toIndex = target;
      _hoveredIndex = widget.selectedIndex;
      final distance = (_toIndex - _fromIndex).abs();
      final ms = (280 + distance * 55).round().clamp(300, 480);
      _glideCtrl.duration = Duration(milliseconds: ms);
      _glideCtrl.forward(from: 0.0);
      if (!_pointerActive) {
        _pulseTapLift();
      }
    }
  }

  Future<void> _pulseTapLift() async {
    if (!mounted) return;
    await _liftCtrl.animateWith(
      SpringSimulation(
        const SpringDescription(mass: 1.0, stiffness: 520.0, damping: 28.0),
        _liftCtrl.value,
        0.72,
        0.0,
      ),
    );
    if (!mounted || _pointerActive) return;
    await _liftCtrl.animateWith(
      SpringSimulation(
        const SpringDescription(mass: 1.0, stiffness: 360.0, damping: 24.0),
        _liftCtrl.value,
        0.0,
        0.0,
      ),
    );
  }

  @override
  void dispose() {
    _glideCtrl.dispose();
    _liftCtrl.dispose();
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
    _isDragging = false;
    _downX = e.localPosition.dx;
    _touchLocal = e.localPosition;
    _hoveredIndex = (e.localPosition.dx / _slotW).floor().clamp(0, count - 1);
    _downIndex = _hoveredIndex;
    _dragCenterX = (_hoveredIndex + 0.5) * _slotW;
    _dragPullY = 0.0;
    _dragVelocityX = 0.0;
    _dragTick.value++;
    _liftCtrl.animateWith(
      SpringSimulation(
        const SpringDescription(mass: 1.0, stiffness: 480.0, damping: 26.0),
        _liftCtrl.value,
        1.0,
        0.0,
      ),
    );
  }

  void _onPointerMove(PointerMoveEvent e, int count) {
    if (e.pointer != _activePointer) return;
    final prevX = _touchLocal.dx;
    _touchLocal = e.localPosition;
    final dxMove = e.localPosition.dx - prevX;
    _dragVelocityX = (_dragVelocityX * 0.65 + dxMove * 0.35).clamp(-18.0, 18.0);
    if ((e.localPosition.dx - _downX).abs() > 6.0) {
      _isDragging = true;
    }

    // Smoothly track finger across the entire capsule with gentle edge bounds
    final minX = _slotW * 0.44;
    final maxX = _barW - _slotW * 0.44;
    final rawClamped = e.localPosition.dx.clamp(minX, maxX);
    final overflow = e.localPosition.dx - rawClamped;
    _dragCenterX = rawClamped + _elastic(overflow, 8.0, 26.0);
    _dragPullY = _elastic(e.localPosition.dy - 28.0, 2.5, 30.0);

    final idx = (e.localPosition.dx / _slotW).floor().clamp(0, count - 1);
    if (idx != _hoveredIndex) {
      _hoveredIndex = idx;
      HapticFeedback.selectionClick();
    }
    _dragTick.value++;
  }

  void _onPointerEnd(int pointer, {bool commit = true, int count = 5}) {
    if (pointer != _activePointer) return;
    final targetIdx = _hoveredIndex.clamp(0, count - 1);
    final wasDragging = _isDragging;
    final draggedToOther = wasDragging && targetIdx != _downIndex;
    final releaseCenter = _dragCenterX;
    final releaseIdx =
        (releaseCenter / _slotW - 0.5).clamp(0.0, (count - 1).toDouble());

    _activePointer = null;
    _pointerActive = false;
    _isDragging = false;
    _dragPullY = 0.0;
    _dragVelocityX = 0.0;

    // Only glide from finger-lift position after an actual drag.
    // For pure taps, leave _fromIndex/_toIndex untouched so didUpdateWidget
    // smoothly glides the pill from the currently active tab to the tapped tab.
    if (wasDragging) {
      final dest = commit ? targetIdx.toDouble() : widget.selectedIndex.toDouble();
      _fromIndex = releaseIdx;
      _toIndex = dest;
      final distance = (_toIndex - _fromIndex).abs();
      final ms = (240 + distance * 50).round().clamp(240, 420);
      _glideCtrl.duration = Duration(milliseconds: ms);
      _glideCtrl.forward(from: 0.0);
    }

    _liftCtrl.animateWith(
      SpringSimulation(
        const SpringDescription(mass: 1.0, stiffness: 360.0, damping: 23.0),
        _liftCtrl.value,
        0.0,
        -0.3,
      ),
    );
    _dragTick.value++;

    if (commit && draggedToOther && targetIdx != widget.selectedIndex) {
      widget.onTap(targetIdx);
    }
  }

  Widget _buildTabRow({
    required BuildContext context,
    required StoreThemeTokens tokens,
    required int count,
    required bool magnifiedLayer,
    required double lift,
  }) {
    return Row(
      children: List.generate(count, (i) {
        final item = widget.items[i];
        final isActiveSlot = _pointerActive
            ? i == _hoveredIndex
            : i == widget.selectedIndex;

        final Color fg;
        if (magnifiedLayer) {
          // Exact iOS 26 App Store look: active icon & label ALWAYS use
          // SnapMart's exact accent color (`buyActionColor`) inside the
          // translucent glass capsule (rest & while dragging).
          fg = tokens.buyActionColor;
        } else {
          // Crisp high-contrast inactive icons/labels (matches reference white on dark)
          fg = tokens.textPrimary.withValues(alpha: 0.90);
        }

        final iconData = (magnifiedLayer || isActiveSlot)
            ? item.activeIcon
            : item.icon;
        final fontWeight = (magnifiedLayer || isActiveSlot)
            ? FontWeight.w800
            : FontWeight.w600;

        final content = Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _BadgeDotWrapper(
                count: item.badgeCount,
                child: Icon(iconData, size: widget.iconSize, color: fg),
              ),
              const SizedBox(height: 2),
              Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: widget.labelFontSize,
                  fontWeight: fontWeight,
                  color: fg,
                ),
              ),
            ],
          ),
        );

        if (magnifiedLayer) {
          return Expanded(child: IgnorePointer(child: content));
        }
        return Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              if (i != widget.selectedIndex) {
                HapticFeedback.selectionClick();
              }
              widget.onTap(i);
            },
            child: content,
          ),
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.storeTokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final count = widget.items.length;
    final merged = Listenable.merge([_glideCtrl, _liftCtrl, _dragTick]);

    return RepaintBoundary(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final barW = constraints.maxWidth;
          final slotW = barW / count;
          _barW = barW;
          _slotW = slotW;
          const barHeight = 56.0;
          const baseVPad = 2.0;

          // Both rows are static during glides/drags: build ONCE and cache as
          // GPU textures inside RepaintBoundary so 60/120fps frames only composite.
          final baseRow = RepaintBoundary(
            child: _buildTabRow(
              context: context,
              tokens: tokens,
              count: count,
              magnifiedLayer: false,
              lift: 0.0,
            ),
          );
          final magnifiedRow = RepaintBoundary(
            child: SizedBox(
              width: barW,
              height: barHeight,
              child: _buildTabRow(
                context: context,
                tokens: tokens,
                count: count,
                magnifiedLayer: true,
                lift: 0.0,
              ),
            ),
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
                  AnimatedBuilder(
                    animation: merged,
                    child: baseRow,
                    builder: (_, cachedBaseRow) {
                      final eased = Curves.easeInOutCubic.transform(_glideCtrl.value);
                      final animIdx = _fromIndex + (_toIndex - _fromIndex) * eased;
                      final centerX = _pointerActive && _isDragging
                          ? _dragCenterX
                          : (animIdx + 0.5) * slotW;
                      final liftRaw = _liftCtrl.value;
                      final lift = liftRaw.clamp(0.0, 1.0);
                      final pulse = math.sin(_glideCtrl.value * math.pi);
                      final velStretch =
                          (_dragVelocityX.abs() / 18.0).clamp(0.0, 1.0);
                      final stretchX =
                          1.0 + (pulse * 0.14 + velStretch * 0.12) * (0.4 + 0.6 * lift);

                      final baseW = slotW;
                      final baseH = barHeight - baseVPad * 2;
                      final lensW = ((baseW + 22.0 * liftRaw) * stretchX)
                          .clamp(baseW - 4.0, baseW + 48.0);
                      final lensH = (baseH + 14.0 * liftRaw)
                          .clamp(baseH - 2.0, baseH + 20.0);
                      final lensLeft = centerX - lensW / 2;
                      final lensTop = (barHeight - lensH) / 2 + _dragPullY * lift;
                      final lensRadius = lensH / 2;
                      final lensRect = Rect.fromLTWH(
                        lensLeft,
                        lensTop,
                        lensW,
                        lensH,
                      );

                      // Subtle, crisp optical magnification (keeps labels aligned!)
                      final mag = 1.0 + 0.13 * lift;

                      // Exact iOS 26 App Store translucent active capsule:
                      // Base row is cut out beneath the lens so icons NEVER double-ghost!
                      final restingFill = isDark
                          ? Colors.white.withValues(alpha: 0.11)
                          : tokens.textPrimary.withValues(alpha: 0.065);
                      final glassFill = isDark
                          ? Colors.white.withValues(alpha: 0.16)
                          : Colors.white.withValues(alpha: 0.28);
                      final fillColor = Color.lerp(restingFill, glassFill, lift)!;
                      final tx = barW / 2 - centerX;

                      return Stack(
                        clipBehavior: Clip.none,
                        children: [
                          // 1. Base row cleanly CUT OUT under the lens (zero ghosting/overlap!)
                          Positioned.fill(
                            child: ClipPath(
                              clipper: _OutsideLensClipper(
                                lensRect: lensRect,
                                radius: lensRadius,
                              ),
                              child: cachedBaseRow,
                            ),
                          ),
                          // 2. Floating iOS 26 Liquid Glass Magnifying Lens Pill
                          // Shadow is painted strictly OUTSIDE the lens so no grey
                          // ever bleeds through the translucent glass bubble.
                          Positioned(
                            left: lensLeft,
                            top: lensTop,
                            width: lensW,
                            height: lensH,
                            child: IgnorePointer(
                              child: ExcludeSemantics(
                                child: CustomPaint(
                                  painter: lift > 0.02
                                      ? _OuterLensShadowPainter(
                                          radius: lensRadius,
                                          shadowColor: Colors.black.withValues(
                                            alpha: (isDark ? 0.38 : 0.14) * lift,
                                          ),
                                          // Fixed cached blur sigma avoids per-frame
                                          // shader recompilation while alpha smoothly fades.
                                          blurSigma: 8.0,
                                          offset: Offset(0, 4 * lift),
                                        )
                                      : null,
                                  child: ClipRRect(
                                    borderRadius:
                                        BorderRadius.circular(lensRadius),
                                    child: CustomPaint(
                                      foregroundPainter:
                                          _LiquidGlassLensPainter(
                                        radius: lensRadius,
                                        intensity: 0.36 + 0.64 * lift,
                                        isDark: isDark,
                                      ),
                                      child: DecoratedBox(
                                        decoration: BoxDecoration(
                                          color: fillColor,
                                          borderRadius: BorderRadius.circular(
                                            lensRadius,
                                          ),
                                          border: tokens.isBrutalist
                                              ? Border.all(
                                                  color: tokens.borderColor,
                                                  width: 1.5,
                                                )
                                              : null,
                                        ),
                                        child: OverflowBox(
                                          maxWidth: barW,
                                          minWidth: barW,
                                          maxHeight: barHeight,
                                          minHeight: barHeight,
                                          alignment: Alignment.center,
                                          child: Transform(
                                            alignment: Alignment.center,
                                            transform:
                                                Matrix4.diagonal3Values(
                                              mag,
                                              mag,
                                              1.0,
                                            )..translateByDouble(
                                                    tx,
                                                    0.0,
                                                    0.0,
                                                    1.0,
                                                  ),
                                            child: magnifiedRow,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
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

/// Clips everything EXCEPT the floating Liquid Glass lens oval so base
/// icons never ghost or double-overlap underneath the magnified glass pill.
class _OutsideLensClipper extends CustomClipper<Path> {
  const _OutsideLensClipper({
    required this.lensRect,
    required this.radius,
  });

  final Rect lensRect;
  final double radius;

  @override
  Path getClip(Size size) {
    final outer = Rect.fromLTRB(-24, -24, size.width + 24, size.height + 24);
    final clampedR = radius.clamp(0.0, math.min(lensRect.width, lensRect.height) / 2);
    return Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(outer)
      ..addRRect(RRect.fromRectAndRadius(lensRect, Radius.circular(clampedR)));
  }

  @override
  bool shouldReclip(covariant _OutsideLensClipper oldClipper) =>
      oldClipper.lensRect != lensRect || oldClipper.radius != radius;
}

/// Draws the soft floating shadow strictly OUTSIDE the translucent glass lens
/// so dark shadow pixels never bleed through the glass interior.
class _OuterLensShadowPainter extends CustomPainter {
  const _OuterLensShadowPainter({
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
    final clampedR = radius.clamp(0.0, math.min(size.width, size.height) / 2);
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(clampedR));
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
  bool shouldRepaint(covariant _OuterLensShadowPainter oldDelegate) =>
      oldDelegate.radius != radius ||
      oldDelegate.shadowColor != shadowColor ||
      oldDelegate.blurSigma != blurSigma ||
      oldDelegate.offset != offset;
}

/// Paints the curved specular glass lip & soft edge sheen on the floating
/// iOS 26-style Liquid Glass tab lens (no BackdropFilter, locked 120fps).
class _LiquidGlassLensPainter extends CustomPainter {
  const _LiquidGlassLensPainter({
    required this.radius,
    required this.intensity,
    required this.isDark,
  });

  final double radius;
  final double intensity;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0 || intensity <= 0.01) return;
    final rect = Offset.zero & size;
    final clampedR = radius.clamp(0.0, math.min(size.width, size.height) / 2);
    final outerRRect = RRect.fromRectAndRadius(
      rect.deflate(0.45),
      Radius.circular(math.max(0.0, clampedR - 0.45)),
    );
    final insetRect = rect.deflate(1.0);
    final insetRRect = RRect.fromRectAndRadius(
      insetRect,
      Radius.circular(math.max(0.0, clampedR - 1.0)),
    );

    // Subtle dark outer glass refraction hairline so the capsule stays crisp
    // even over pure white/cream cards (like Profile & Settings pages).
    canvas.drawRRect(
      outerRRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.85
        ..color = Colors.black.withValues(
          alpha: (isDark ? 0.28 : 0.12) * intensity,
        ),
    );

    // Subtle curved inner glass reflection gradient (top & bottom sheen)
    canvas.drawRRect(
      insetRRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const [0.0, 0.26, 0.74, 1.0],
          colors: [
            Colors.white.withValues(alpha: (isDark ? 0.24 : 0.62) * intensity),
            Colors.white.withValues(alpha: 0.0),
            Colors.white.withValues(alpha: 0.0),
            Colors.white.withValues(alpha: (isDark ? 0.12 : 0.30) * intensity),
          ],
        ).createShader(rect),
    );

    // Crisp luminous outer glass rim (top-left brightest -> soft bottom bounce)
    canvas.drawRRect(
      insetRRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.35
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: const [0.0, 0.35, 0.65, 1.0],
          colors: [
            Colors.white.withValues(alpha: (isDark ? 0.82 : 0.96) * intensity),
            Colors.white.withValues(alpha: (isDark ? 0.18 : 0.36) * intensity),
            Colors.white.withValues(alpha: (isDark ? 0.14 : 0.30) * intensity),
            Colors.white.withValues(alpha: (isDark ? 0.60 : 0.84) * intensity),
          ],
        ).createShader(insetRect),
    );
  }

  @override
  bool shouldRepaint(covariant _LiquidGlassLensPainter oldDelegate) =>
      oldDelegate.radius != radius ||
      oldDelegate.intensity != intensity ||
      oldDelegate.isDark != isDark;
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
    with SingleTickerProviderStateMixin {
  late final AnimationController _springCtrl;
  final ValueNotifier<int> _paintTick = ValueNotifier<int>(0);
  late final Listenable _animListenable;
  Offset _downGlobal = Offset.zero;
  Offset _localPos = Offset.zero;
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
    _animListenable = Listenable.merge([_springCtrl, _paintTick]);
  }

  @override
  void dispose() {
    _springCtrl.dispose();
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
    _dragOffset = Offset.zero;
    _releaseOrigin = Offset.zero;
    if (_useHaptic) {
      HapticFeedback.selectionClick();
    }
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

              return Transform(
                alignment: Alignment.center,
                transform: matrix,
                child: CustomPaint(
                  foregroundPainter: glowStrength > 0.01
                      ? _LiquidSpecularPainter(
                          intensity: glowStrength,
                          localPosition: _localPos == Offset.zero
                              ? Offset(
                                  _widgetSize.width / 2,
                                  _widgetSize.height / 2,
                                )
                              : _localPos,
                          radius: radius,
                          isDark: isDark,
                          tint: widget.glowColor ?? Colors.white,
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
  });

  final double intensity;
  final Offset localPosition;
  final double radius;
  final bool isDark;
  final Color tint;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0 || intensity <= 0.01) return;
    final rect = Offset.zero & size;
    final clampedR = radius.clamp(0.0, math.min(size.width, size.height) / 2);
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(clampedR));

    // Normalized touch alignment (-1..1) for directional rim sheen
    final ax = ((localPosition.dx / size.width) * 2.0 - 1.0).clamp(-1.4, 1.4);
    final ay = ((localPosition.dy / size.height) * 2.0 - 1.0).clamp(-1.4, 1.4);

    canvas.save();
    canvas.clipRRect(rrect);

    // Soft luminous radial glass spotlight following finger
    final spotRadius = math.max(size.width, size.height) * 0.85;
    final spotAlpha = (isDark ? 0.22 : 0.34) * intensity;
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
        ..color = tint.withValues(alpha: (isDark ? 0.05 : 0.07) * intensity),
    );
    canvas.restore();

    // Crisp luminous liquid-glass rim highlight oriented toward touch point
    const strokeW = 1.4;
    final insetRect = rect.deflate(strokeW / 2);
    final insetRRect = RRect.fromRectAndRadius(
      insetRect,
      Radius.circular(math.max(0.0, clampedR - strokeW / 2)),
    );
    final rimAlpha = (isDark ? 0.62 : 0.88) * intensity;
    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeW
      ..shader = LinearGradient(
        begin: Alignment(ax, ay),
        end: Alignment(-ax, -ay),
        stops: const [0.0, 0.45, 1.0],
        colors: [
          tint.withValues(alpha: rimAlpha),
          tint.withValues(alpha: rimAlpha * 0.28),
          tint.withValues(alpha: rimAlpha * 0.08),
        ],
      ).createShader(insetRect);
    canvas.drawRRect(insetRRect, rimPaint);
  }

  @override
  bool shouldRepaint(covariant _LiquidSpecularPainter oldDelegate) =>
      oldDelegate.intensity != intensity ||
      oldDelegate.localPosition != localPosition ||
      oldDelegate.radius != radius ||
      oldDelegate.isDark != isDark ||
      oldDelegate.tint != tint;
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
    final darkBoost = 1.0 + tokens.darkFactor * 0.15;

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
                    ui.lerpDouble(0.035, 0.06, tokens.darkFactor)! * scale,
                  )!,
                  Color.lerp(
                    tokens.background,
                    tokens.secondaryAccent,
                    ui.lerpDouble(0.03, 0.05, tokens.darkFactor)! * scale,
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
// #4: INSTANT CRISP 120FPS THEME SWITCH
// ============================================================================

/// Zero-overhead theme toggle scope. Fires a crisp haptic tick and swaps the
/// theme immediately in ONE frame (zero black/white flash, zero screenshot
/// readback, zero offscreen saveLayer, keeps Ultra glass intact).
class ThemeRevealScope extends StatelessWidget {
  const ThemeRevealScope({super.key, required this.child});

  final Widget child;

  static Future<void> toggleWithReveal({
    BuildContext? originContext,
    required Future<void> Function() toggleTheme,
    Color? targetColor,
  }) async {
    HapticFeedback.selectionClick();
    await toggleTheme();
  }

  @override
  Widget build(BuildContext context) => child;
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
          if (_ctrl.value >= 0.999) return child!;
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
