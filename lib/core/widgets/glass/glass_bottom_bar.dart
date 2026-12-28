import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../theme/liquid_glass_theme.dart';
import 'glass_sidebar.dart' show GlassNavItem;

/// Bar navigasi bawah melayang 12 px dari bawah untuk HP Android:
/// - Kaca tipis (55%) dengan **1 `BackdropFilter.grouped` (sigma 20)**.
/// - Saat [enableBlur] `false` atau `powerSaving` aktif, blur dimatikan dan
///   permukaan berubah pekat (tanpa biaya filter latar).
/// - Area sentuh tiap item >= 48 x 48 px.
class GlassBottomBar extends StatefulWidget {
  const GlassBottomBar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
    this.enableBlur = true,
    this.height = 64,
    this.horizontalMargin = 16,
  });

  /// Preset 4 menu utama HP sesuai PRD: Beranda, Servis, Jadwal, Lainnya.
  static const List<GlassNavItem> defaultMobileItems = [
    GlassNavItem(
      icon: Icons.dashboard_outlined,
      selectedIcon: Icons.dashboard_rounded,
      label: 'Beranda',
    ),
    GlassNavItem(
      icon: Icons.build_circle_outlined,
      selectedIcon: Icons.build_circle_rounded,
      label: 'Servis',
    ),
    GlassNavItem(
      icon: Icons.alarm_outlined,
      selectedIcon: Icons.alarm_rounded,
      label: 'Jadwal',
    ),
    GlassNavItem(
      icon: Icons.more_horiz_rounded,
      selectedIcon: Icons.apps_rounded,
      label: 'Lainnya',
    ),
  ];

  final List<GlassNavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final bool enableBlur;
  final double height;
  final double horizontalMargin;

  @override
  State<GlassBottomBar> createState() => _GlassBottomBarState();
}

class _GlassBottomBarState extends State<GlassBottomBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  double _fromIndex = 0;
  double _toIndex = 0;

  double _currentIndexValue() {
    final t = LiquidGlassTheme.liquidBackCurve.transform(_controller.value);
    return _fromIndex + (_toIndex - _fromIndex) * t;
  }

  @override
  void initState() {
    super.initState();
    _fromIndex = widget.selectedIndex.toDouble();
    _toIndex = _fromIndex;
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
      value: 1.0,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final glass = LiquidGlassTheme.of(context);
    _controller.duration = glass.motionDuration(
      context,
      glass.activePillDuration,
    );
  }

  @override
  void didUpdateWidget(covariant GlassBottomBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final next = widget.selectedIndex.toDouble();
    if (next != _toIndex) {
      final glass = LiquidGlassTheme.of(context);
      _controller.duration = glass.motionDuration(
        context,
        glass.activePillDuration,
      );
      _fromIndex = _currentIndexValue();
      _toIndex = next;
      _controller.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final glass = LiquidGlassTheme.of(context);
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final useBlur =
        widget.enableBlur && !glass.powerSaving && glass.blurSigma > 0;
    final radius = glass.panelRadius;

    final innerContent = SizedBox(
      height: widget.height,
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final count = math.max(1, widget.items.length);
            final slotWidth = constraints.maxWidth / count;

            return Stack(
              children: [
                if (widget.items.isNotEmpty)
                  AnimatedBuilder(
                    animation: _controller,
                    builder: (context, _) {
                      final progress = _controller.value;
                      final curved = reducedMotion
                          ? progress
                          : LiquidGlassTheme.liquidBackCurve
                              .transform(progress);
                      final posIndex =
                          _fromIndex + (_toIndex - _fromIndex) * curved;
                      final travel = (_toIndex - _fromIndex).abs();
                      final stretch = (!reducedMotion && travel > 0.01)
                          ? math.sin(progress * math.pi) *
                              math.min(12.0, travel * 8.0)
                          : 0.0;
                      final pillLeft = (posIndex * slotWidth) - stretch * 0.5;
                      final pillWidth = slotWidth + stretch;

                      return Positioned(
                        left: pillLeft.clamp(0.0, constraints.maxWidth),
                        top: 0,
                        bottom: 0,
                        width: math.min(pillWidth, constraints.maxWidth),
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: glass.primaryGradient,
                              borderRadius: BorderRadius.circular(radius - 6),
                              boxShadow: glass.powerSaving
                                  ? null
                                  : [
                                      BoxShadow(
                                        color: glass.primaryAccent
                                            .withValues(alpha: 0.28),
                                        blurRadius: 12,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                Row(
                  children: [
                    for (var i = 0; i < widget.items.length; i++)
                      Expanded(
                        child: _BottomBarItemTile(
                          item: widget.items[i],
                          selected: i == widget.selectedIndex,
                          onTap: () => widget.onSelected(i),
                        ),
                      ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );

    final decorated = Container(
      height: widget.height,
      decoration: BoxDecoration(
        color: glass.fillFor(LiquidGlassTier.thin),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: glass.glassBorderColor, width: 1),
      ),
      child: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 14,
            child: GlassTopSheen(radius: radius, height: 14),
          ),
          Positioned.fill(child: innerContent),
        ],
      ),
    );

    return Padding(
      padding: EdgeInsets.fromLTRB(
        widget.horizontalMargin,
        0,
        widget.horizontalMargin,
        glass.bottomBarMarginBottom,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          boxShadow: glass.glassShadows,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: useBlur
              ? BackdropFilter.grouped(
                  filter: ImageFilter.blur(
                    sigmaX: glass.blurSigma,
                    sigmaY: glass.blurSigma,
                  ),
                  child: decorated,
                )
              : decorated,
        ),
      ),
    );
  }
}

class _BottomBarItemTile extends StatelessWidget {
  const _BottomBarItemTile({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final GlassNavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final glass = LiquidGlassTheme.of(context);
    final color = selected ? Colors.white : glass.textSecondary;

    return Semantics(
      selected: selected,
      button: true,
      label: item.label,
      child: InkWell(
        borderRadius: BorderRadius.circular(glass.panelRadius - 6),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: glass.minTouchTarget,
            minHeight: glass.minTouchTarget,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(
                    selected ? item.selectedIcon : item.icon,
                    size: 21,
                    color: color,
                  ),
                  if (item.badgeCount > 0)
                    Positioned(
                      right: -8,
                      top: -5,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: selected ? Colors.white : glass.danger,
                          borderRadius: BorderRadius.circular(glass.chipRadius),
                        ),
                        child: Text(
                          '${item.badgeCount}',
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            color: selected ? glass.primaryAccent : Colors.white,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: glass
                    .captionStyle(
                      color: color,
                      weight: selected ? FontWeight.w700 : FontWeight.w600,
                    )
                    .copyWith(fontSize: 11, height: 1.0),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
