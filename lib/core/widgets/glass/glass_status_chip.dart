import 'package:flutter/material.dart';

import '../../theme/liquid_glass_theme.dart';

/// Chip filter / badge status bulat penuh (`radius: 999`) dengan teks wajib.
/// - Mode filter default: aktif memakai gradasi biru laut + teks putih;
///   tidak aktif memakai kaca pekat/sedang bergaris tipis.
/// - Mode status ([GlassStatusChip.status]): mempertahankan warna status tetap
///   (Diterima, Proses Cek, Pengerjaan, Selesai, Sudah Diambil, Cancel) dengan
///   kontras >= 4,5:1 baik di mode terang maupun mode gelap.
class GlassStatusChip extends StatefulWidget {
  const GlassStatusChip({
    super.key,
    required this.label,
    this.selected = false,
    this.onTap,
    this.icon,
    this.statusColor,
    this.isStatusBadge = false,
    this.compact = false,
  });

  /// Badge status servis semantik dengan warna status tetap dan teks wajib.
  const GlassStatusChip.status({
    super.key,
    required this.label,
    required Color color,
    this.selected = false,
    this.onTap,
    this.icon,
    this.compact = true,
  })  : statusColor = color,
        isStatusBadge = true;

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;
  final Color? statusColor;
  final bool isStatusBadge;
  final bool compact;

  @override
  State<GlassStatusChip> createState() => _GlassStatusChipState();
}

class _GlassStatusChipState extends State<GlassStatusChip> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final glass = LiquidGlassTheme.of(context);
    final duration = glass.motionDuration(
      context,
      const Duration(milliseconds: 140),
    );

    BoxDecoration decoration;
    Color textColor;

    if (widget.isStatusBadge && widget.statusColor != null) {
      final base = widget.statusColor!;
      if (widget.selected) {
        decoration = BoxDecoration(
          color: base,
          borderRadius: BorderRadius.circular(glass.chipRadius),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.25),
            width: 1,
          ),
        );
        textColor = Colors.white;
      } else {
        decoration = BoxDecoration(
          color: base.withValues(alpha: glass.isDark ? 0.24 : 0.13),
          borderRadius: BorderRadius.circular(glass.chipRadius),
          border: Border.all(
            color: base.withValues(alpha: glass.isDark ? 0.45 : 0.30),
            width: 1,
          ),
        );
        textColor = glass.readableStatusTextColor(base);
      }
    } else if (widget.selected) {
      decoration = BoxDecoration(
        gradient: glass.primaryGradient,
        borderRadius: BorderRadius.circular(glass.chipRadius),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.22),
          width: 1,
        ),
        boxShadow: glass.powerSaving
            ? null
            : [
                BoxShadow(
                  color: glass.primaryAccent.withValues(alpha: 0.22),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
      );
      textColor = Colors.white;
    } else {
      decoration = BoxDecoration(
        color: _hovered
            ? glass.fillFor(LiquidGlassTier.dense)
            : glass.fillFor(LiquidGlassTier.medium),
        borderRadius: BorderRadius.circular(glass.chipRadius),
        border: Border.all(
          color: glass.isDark
              ? Colors.white.withValues(alpha: _hovered ? 0.34 : 0.20)
              : glass.textPrimary.withValues(alpha: _hovered ? 0.20 : 0.10),
          width: 1,
        ),
      );
      textColor = glass.textPrimary;
    }

    final padH = widget.compact ? 11.0 : 15.0;
    final padV = widget.compact ? 5.5 : 8.5;

    final pill = AnimatedContainer(
      duration: duration,
      padding: EdgeInsets.symmetric(horizontal: padH, vertical: padV),
      decoration: decoration,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.icon != null) ...[
            Icon(widget.icon, size: widget.compact ? 13 : 15, color: textColor),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              widget.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: glass
                  .captionStyle(
                    color: textColor,
                    weight: widget.selected ? FontWeight.w700 : FontWeight.w600,
                  )
                  .copyWith(fontSize: widget.compact ? 11.5 : 12.5, height: 1.1),
            ),
          ),
        ],
      ),
    );

    if (widget.onTap == null) {
      return pill;
    }

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: pill,
      ),
    );
  }
}
