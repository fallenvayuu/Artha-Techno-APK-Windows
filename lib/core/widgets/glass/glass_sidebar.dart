import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/liquid_glass_theme.dart';

/// Item navigasi bersama untuk [GlassSidebar] dan [GlassBottomBar].
@immutable
class GlassNavItem {
  const GlassNavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    this.badgeCount = 0,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final int badgeCount;
}

/// Sidebar Windows Liquid Glass lebar 240 px, memakai lapisan kaca tipis (55%)
/// **tanpa `BackdropFilter` blur** (sesuai PRD performa), dengan pil aktif
/// beraksen gradasi biru laut yang meluncur halus tanpa antrean animasi.
class GlassSidebar extends StatefulWidget {
  const GlassSidebar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
    this.header,
    this.footer,
    this.dividerBeforeIndex,
    this.width,
  });

  final List<GlassNavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final Widget? header;
  final Widget? footer;
  final int? dividerBeforeIndex;
  final double? width;

  @override
  State<GlassSidebar> createState() => _GlassSidebarState();
}

class _GlassSidebarState extends State<GlassSidebar>
    with SingleTickerProviderStateMixin {
  static const double _itemHeight = 44.0;
  static const double _itemGap = 4.0;
  static const double _dividerSlotHeight = 17.0;

  late final AnimationController _controller;
  double _fromTop = 0.0;
  double _toTop = 0.0;
  int? _hoveredIndex;

  double _offsetForIndex(int index) {
    if (widget.items.isEmpty) return 0.0;
    final clamped = index.clamp(0, widget.items.length - 1);
    var offset = clamped * (_itemHeight + _itemGap);
    final div = widget.dividerBeforeIndex;
    if (div != null && div > 0 && clamped >= div) {
      offset += _dividerSlotHeight;
    }
    return offset;
  }

  double _currentTop() {
    final t = LiquidGlassTheme.liquidBackCurve.transform(_controller.value);
    return _fromTop + (_toTop - _fromTop) * t;
  }

  @override
  void initState() {
    super.initState();
    _toTop = _offsetForIndex(widget.selectedIndex);
    _fromTop = _toTop;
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
  void didUpdateWidget(covariant GlassSidebar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextTop = _offsetForIndex(widget.selectedIndex);
    if (nextTop != _toTop) {
      final glass = LiquidGlassTheme.of(context);
      _controller.duration = glass.motionDuration(
        context,
        glass.activePillDuration,
      );
      _fromTop = _currentTop();
      _toTop = nextTop;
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
    final effectiveWidth = widget.width ?? glass.sidebarWidth;

    return Container(
      width: effectiveWidth,
      decoration: BoxDecoration(
        color: glass.fillFor(LiquidGlassTier.thin),
        border: Border(
          right: BorderSide(color: glass.glassBorderColor, width: 1),
        ),
        boxShadow: glass.powerSaving
            ? null
            : [
                BoxShadow(
                  color: glass.shadowColor.withValues(
                    alpha: glass.isDark ? 0.30 : 0.08,
                  ),
                  blurRadius: 20,
                  offset: const Offset(4, 0),
                ),
              ],
      ),
      child: Stack(
        children: [
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 22,
            child: GlassTopSheen(radius: 0, height: 22),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.header != null) widget.header!,
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  child: Stack(
                    children: [
                      // Pil aktif meluncur halus seperti cairan
                      if (widget.items.isNotEmpty)
                        AnimatedBuilder(
                          animation: _controller,
                          builder: (context, _) {
                            final progress = _controller.value;
                            final curved = reducedMotion
                                ? progress
                                : LiquidGlassTheme.liquidBackCurve
                                    .transform(progress);
                            final top = _fromTop + (_toTop - _fromTop) * curved;
                            final travel = (_toTop - _fromTop).abs();
                            final stretch = (!reducedMotion && travel > 1)
                                ? math.sin(progress * math.pi) *
                                    math.min(10.0, travel * 0.08)
                                : 0.0;
                            final adjustedTop = top - stretch * 0.5;
                            final adjustedHeight = _itemHeight + stretch;

                            return Positioned(
                              left: 0,
                              right: 0,
                              top: adjustedTop,
                              height: adjustedHeight,
                              child: IgnorePointer(
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: glass.primaryGradient,
                                    borderRadius: BorderRadius.circular(
                                      glass.chipRadius,
                                    ),
                                    boxShadow: glass.powerSaving
                                        ? null
                                        : [
                                            BoxShadow(
                                              color: glass.primaryAccent
                                                  .withValues(alpha: 0.28),
                                              blurRadius: 14,
                                              offset: const Offset(0, 5),
                                            ),
                                          ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),

                      // Daftar tombol navigasi
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (var i = 0; i < widget.items.length; i++) ...[
                            if (widget.dividerBeforeIndex == i)
                              SizedBox(
                                height: _dividerSlotHeight,
                                child: Center(
                                  child: Divider(
                                    height: 1,
                                    thickness: 1,
                                    indent: 8,
                                    endIndent: 8,
                                    color: glass.subtleDividerColor,
                                  ),
                                ),
                              ),
                            Padding(
                              padding: EdgeInsets.only(
                                bottom: i == widget.items.length - 1
                                    ? 0
                                    : _itemGap,
                              ),
                              child: _SidebarItemTile(
                                item: widget.items[i],
                                height: _itemHeight,
                                selected: i == widget.selectedIndex,
                                hovered: _hoveredIndex == i,
                                onHoverChanged: (hovering) {
                                  setState(() {
                                    if (hovering) {
                                      _hoveredIndex = i;
                                    } else if (_hoveredIndex == i) {
                                      _hoveredIndex = null;
                                    }
                                  });
                                },
                                onTap: () => widget.onSelected(i),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              if (widget.footer != null) widget.footer!,
            ],
          ),
        ],
      ),
    );
  }
}

class _SidebarItemTile extends StatelessWidget {
  const _SidebarItemTile({
    required this.item,
    required this.height,
    required this.selected,
    required this.hovered,
    required this.onHoverChanged,
    required this.onTap,
  });

  final GlassNavItem item;
  final double height;
  final bool selected;
  final bool hovered;
  final ValueChanged<bool> onHoverChanged;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final glass = LiquidGlassTheme.of(context);
    final fgColor = selected
        ? Colors.white
        : hovered
            ? glass.textPrimary
            : glass.textSecondary;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => onHoverChanged(true),
      onExit: (_) => onHoverChanged(false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: glass.motionDuration(
            context,
            const Duration(milliseconds: 140),
          ),
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: !selected && hovered
                ? glass.hoverOverlayColor
                : Colors.transparent,
            borderRadius: BorderRadius.circular(glass.chipRadius),
          ),
          child: Row(
            children: [
              Icon(
                selected ? item.selectedIcon : item.icon,
                size: 20,
                color: selected ? Colors.white : (hovered ? glass.primaryAccent : glass.textSecondary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: glass
                      .bodyStyle(
                        color: fgColor,
                        weight: selected ? FontWeight.w700 : FontWeight.w600,
                      )
                      .copyWith(fontSize: 13.5, height: 1.0),
                ),
              ),
              if (item.badgeCount > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: selected ? Colors.white : glass.danger,
                    borderRadius: BorderRadius.circular(glass.chipRadius),
                  ),
                  child: Text(
                    '${item.badgeCount}',
                    style: glass
                        .captionStyle(
                          color: selected ? glass.primaryAccent : Colors.white,
                          weight: FontWeight.w800,
                        )
                        .copyWith(fontSize: 11, height: 1.0),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
