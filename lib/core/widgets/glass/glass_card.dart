import 'package:flutter/material.dart';

import '../../theme/liquid_glass_theme.dart';

/// Kartu kaca tanpa `BackdropFilter` (sesuai aturan performa PRD: kartu memakai
/// tiruan kaca dari warna tembus pandang, garis tepi putih 60%, kilau atas,
/// dan bayangan biru 12%).
///
/// Saat [hoverable] atau [onTap] aktif, kartu naik 2 px ketika di-hover.
class GlassCard extends StatefulWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding,
    this.radius,
    this.tier = LiquidGlassTier.medium,
    this.onTap,
    this.hoverable = false,
    this.showShadow = true,
    this.borderColor,
    this.overrideColor,
    this.width,
    this.height,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double? radius;
  final LiquidGlassTier tier;
  final VoidCallback? onTap;
  final bool hoverable;
  final bool showShadow;
  final Color? borderColor;
  final Color? overrideColor;
  final double? width;
  final double? height;

  @override
  State<GlassCard> createState() => _GlassCardState();
}

class _GlassCardState extends State<GlassCard> {
  bool _hovered = false;

  bool get _interactive => widget.onTap != null || widget.hoverable;

  @override
  Widget build(BuildContext context) {
    final glass = LiquidGlassTheme.of(context);
    final effectiveRadius = widget.radius ?? glass.cardRadius;
    final effectivePadding =
        widget.padding ?? EdgeInsets.all(glass.cardPadding);
    final riseY = (_interactive && _hovered) ? -2.0 : 0.0;
    final duration = glass.motionDuration(
      context,
      const Duration(milliseconds: 160),
    );

    final decoration = glass.glassDecoration(
      tier: widget.tier,
      radius: effectiveRadius,
      showShadow: widget.showShadow,
      borderColor: widget.borderColor ??
          (_interactive && _hovered && !glass.powerSaving
              ? (glass.isDark
                  ? Colors.white.withValues(alpha: 0.42)
                  : Colors.white.withValues(alpha: 0.92))
              : null),
      overrideColor: widget.overrideColor,
    );

    Widget content = Stack(
      children: [
        Padding(
          padding: effectivePadding,
          child: widget.child,
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: 14,
          child: GlassTopSheen(radius: effectiveRadius, height: 14),
        ),
      ],
    );

    if (widget.onTap != null) {
      content = Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(effectiveRadius),
        child: InkWell(
          borderRadius: BorderRadius.circular(effectiveRadius),
          hoverColor: glass.hoverOverlayColor,
          splashColor: glass.primaryAccent.withValues(alpha: 0.10),
          onTap: widget.onTap,
          child: content,
        ),
      );
    }

    return MouseRegion(
      cursor: widget.onTap != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onEnter: _interactive ? (_) => setState(() => _hovered = true) : null,
      onExit: _interactive ? (_) => setState(() => _hovered = false) : null,
      child: AnimatedContainer(
        duration: duration,
        curve: glass.motionCurve(context, Curves.easeOutCubic),
        width: widget.width,
        height: widget.height,
        transform: Matrix4.translationValues(0, riseY, 0),
        decoration: decoration,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(effectiveRadius),
          child: content,
        ),
      ),
    );
  }
}
