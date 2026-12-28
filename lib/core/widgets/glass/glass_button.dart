import 'package:flutter/material.dart';

import '../../theme/liquid_glass_theme.dart';

/// Varian tombol Liquid Glass sesuai PRD:
/// - [primary]: gradasi biru laut `#0052F5 -> #172D9D`, teks putih (kontras 5,96:1+).
/// - [secondary]: kaca bergaris tipis.
/// - [danger]: merah solid `#B42318` tanpa kaca, teks putih.
enum GlassButtonVariant { primary, secondary, danger }

/// Tombol seragam tinggi 44 px, sudut 14 px, skala tekan 0,97 (100 ms easeOut),
/// mendukung keadaan normal, hover, ditekan, nonaktif, dan memuat.
class GlassButton extends StatefulWidget {
  const GlassButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = GlassButtonVariant.primary,
    this.icon,
    this.isLoading = false,
    this.expand = false,
    this.height,
    this.padding,
  });

  final String label;
  final VoidCallback? onPressed;
  final GlassButtonVariant variant;
  final IconData? icon;
  final bool isLoading;
  final bool expand;
  final double? height;
  final EdgeInsetsGeometry? padding;

  @override
  State<GlassButton> createState() => _GlassButtonState();
}

class _GlassButtonState extends State<GlassButton> {
  bool _hovered = false;
  bool _pressed = false;

  bool get _enabled => widget.onPressed != null && !widget.isLoading;

  void _setPressed(bool value) {
    if (!_enabled) return;
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final glass = LiquidGlassTheme.of(context);
    final effectiveHeight = widget.height ?? glass.controlHeight;
    final radius = glass.controlRadius;
    final scaleDuration = glass.motionDuration(
      context,
      glass.buttonPressDuration,
    );

    final fgColor = switch (widget.variant) {
      GlassButtonVariant.primary => Colors.white,
      GlassButtonVariant.danger => Colors.white,
      GlassButtonVariant.secondary => glass.textPrimary,
    };

    BoxDecoration decoration;
    switch (widget.variant) {
      case GlassButtonVariant.primary:
        decoration = BoxDecoration(
          gradient: glass.primaryGradient,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(
            color: Colors.white.withValues(alpha: _hovered ? 0.36 : 0.18),
            width: 1,
          ),
          boxShadow: _enabled && !glass.powerSaving
              ? [
                  BoxShadow(
                    color: glass.primaryAccent.withValues(
                      alpha: _hovered ? 0.34 : 0.24,
                    ),
                    blurRadius: _hovered ? 18 : 12,
                    offset: Offset(0, _hovered ? 6 : 4),
                  ),
                ]
              : null,
        );
      case GlassButtonVariant.secondary:
        decoration = glass.glassDecoration(
          tier: LiquidGlassTier.dense,
          radius: radius,
          showShadow: false,
          borderColor: glass.isDark
              ? Colors.white.withValues(alpha: _hovered ? 0.42 : 0.26)
              : glass.primaryAccent.withValues(alpha: _hovered ? 0.42 : 0.22),
          overrideColor: _hovered
              ? (glass.isDark
                  ? Color.lerp(glass.fillFor(LiquidGlassTier.dense),
                      Colors.white, 0.08)
                  : Colors.white.withValues(alpha: 0.96))
              : glass.fillFor(LiquidGlassTier.dense),
        );
      case GlassButtonVariant.danger:
        decoration = BoxDecoration(
          color: _hovered
              ? Color.lerp(glass.danger, Colors.black, 0.10)
              : glass.danger,
          borderRadius: BorderRadius.circular(radius),
          boxShadow: _enabled && !glass.powerSaving
              ? [
                  BoxShadow(
                    color: glass.danger.withValues(alpha: 0.26),
                    blurRadius: _hovered ? 16 : 10,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        );
    }

    final inner = Row(
      mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.isLoading) ...[
          SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              valueColor: AlwaysStoppedAnimation<Color>(fgColor),
            ),
          ),
          const SizedBox(width: 8),
        ] else if (widget.icon != null) ...[
          Icon(widget.icon, size: 18, color: fgColor),
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Text(
            widget.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: glass
                .bodyStyle(color: fgColor, weight: FontWeight.w600)
                .copyWith(height: 1.0),
          ),
        ),
      ],
    );

    final buttonBody = AnimatedOpacity(
      duration: scaleDuration,
      opacity: (!widget.isLoading && widget.onPressed == null) ? 0.48 : 1.0,
      child: AnimatedScale(
        scale: (_enabled && _pressed) ? glass.pressedScale : 1.0,
        duration: scaleDuration,
        curve: glass.motionCurve(context, Curves.easeOut),
        child: AnimatedContainer(
          duration: scaleDuration,
          height: effectiveHeight,
          width: widget.expand ? double.infinity : null,
          decoration: decoration,
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(radius),
            child: InkWell(
              borderRadius: BorderRadius.circular(radius),
              onTap: _enabled ? widget.onPressed : null,
              onHighlightChanged: _setPressed,
              hoverColor: widget.variant == GlassButtonVariant.secondary
                  ? glass.hoverOverlayColor
                  : Colors.white.withValues(alpha: 0.10),
              splashColor: Colors.white.withValues(alpha: 0.18),
              child: Padding(
                padding: widget.padding ??
                    const EdgeInsets.symmetric(horizontal: 18),
                child: Center(widthFactor: widget.expand ? null : 1, child: inner),
              ),
            ),
          ),
        ),
      ),
    );

    return MouseRegion(
      cursor:
          _enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() {
        _hovered = false;
        _pressed = false;
      }),
      child: buttonBody,
    );
  }
}
