import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/liquid_glass_theme.dart';

/// Input dan kotak cari di atas permukaan kaca pekat (90%, tanpa blur), tinggi
/// 44 px, sudut 14 px, garis fokus toska (`#01A9F2`), dan keadaan kosong, fokus, salah.
class GlassInput extends StatefulWidget {
  const GlassInput({
    super.key,
    this.controller,
    this.focusNode,
    this.hintText,
    this.labelText,
    this.errorText,
    this.prefixIcon,
    this.suffixIcon,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.inputFormatters,
    this.onChanged,
    this.onSubmitted,
    this.enabled = true,
    this.readOnly = false,
    this.onTap,
    this.height,
    this.maxLines = 1,
    this.autofocus = false,
  });

  /// Konstruktor siap pakai untuk kotak pencarian dengan ikon kaca pembesar
  /// dan tombol hapus cepat saat ada teks.
  factory GlassInput.search({
    Key? key,
    TextEditingController? controller,
    FocusNode? focusNode,
    String hintText = 'Cari kode, nama pelanggan, atau unit',
    ValueChanged<String>? onChanged,
    ValueChanged<String>? onSubmitted,
    VoidCallback? onClear,
    String? errorText,
  }) {
    return GlassInput(
      key: key,
      controller: controller,
      focusNode: focusNode,
      hintText: hintText,
      errorText: errorText,
      prefixIcon: Icons.search_rounded,
      textInputAction: TextInputAction.search,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      suffixIcon: (onClear != null &&
              controller != null &&
              controller.text.isNotEmpty)
          ? IconButton(
              tooltip: 'Hapus pencarian',
              onPressed: onClear,
              icon: const Icon(Icons.close_rounded, size: 18),
            )
          : null,
    );
  }

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? hintText;
  final String? labelText;
  final String? errorText;
  final IconData? prefixIcon;
  final Widget? suffixIcon;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool enabled;
  final bool readOnly;
  final VoidCallback? onTap;
  final double? height;
  final int maxLines;
  final bool autofocus;

  @override
  State<GlassInput> createState() => _GlassInputState();
}

class _GlassInputState extends State<GlassInput> {
  FocusNode? _internalFocusNode;
  bool _focused = false;

  FocusNode get _effectiveFocusNode => widget.focusNode ?? _internalFocusNode!;

  @override
  void initState() {
    super.initState();
    if (widget.focusNode == null) {
      _internalFocusNode = FocusNode();
    }
    _effectiveFocusNode.addListener(_handleFocusChange);
    _focused = _effectiveFocusNode.hasFocus;
  }

  @override
  void didUpdateWidget(covariant GlassInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      (oldWidget.focusNode ?? _internalFocusNode)
          ?.removeListener(_handleFocusChange);
      if (widget.focusNode == null && _internalFocusNode == null) {
        _internalFocusNode = FocusNode();
      }
      _effectiveFocusNode.addListener(_handleFocusChange);
      _focused = _effectiveFocusNode.hasFocus;
    }
  }

  void _handleFocusChange() {
    if (!mounted) return;
    setState(() => _focused = _effectiveFocusNode.hasFocus);
  }

  @override
  void dispose() {
    _effectiveFocusNode.removeListener(_handleFocusChange);
    _internalFocusNode?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final glass = LiquidGlassTheme.of(context);
    final hasError = widget.errorText != null && widget.errorText!.isNotEmpty;
    final radius = glass.controlRadius;
    final effectiveHeight =
        widget.maxLines == 1 ? (widget.height ?? glass.controlHeight) : null;

    final borderColor = hasError
        ? glass.danger
        : _focused
            ? glass.sheenEnd
            : (glass.isDark
                ? Colors.white.withValues(alpha: 0.20)
                : glass.textPrimary.withValues(alpha: 0.14));

    final borderWidth = (hasError || _focused) ? 1.8 : 1.0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.labelText != null && widget.labelText!.isNotEmpty) ...[
          Text(
            widget.labelText!,
            style: glass.captionStyle(
              color: hasError ? glass.danger : glass.textSecondary,
              weight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
        ],
        AnimatedContainer(
          duration: glass.motionDuration(
            context,
            const Duration(milliseconds: 140),
          ),
          height: effectiveHeight,
          decoration: BoxDecoration(
            color: glass.fillFor(LiquidGlassTier.dense),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: borderColor, width: borderWidth),
            boxShadow: _focused && !hasError && !glass.powerSaving
                ? [
                    BoxShadow(
                      color: glass.sheenStart.withValues(
                        alpha: glass.isDark ? 0.26 : 0.24,
                      ),
                      blurRadius: 10,
                      spreadRadius: 0.5,
                    ),
                  ]
                : null,
          ),
          child: Center(
            child: TextField(
              controller: widget.controller,
              focusNode: _effectiveFocusNode,
              obscureText: widget.obscureText,
              keyboardType: widget.keyboardType,
              textInputAction: widget.textInputAction,
              inputFormatters: widget.inputFormatters,
              onChanged: widget.onChanged,
              onSubmitted: widget.onSubmitted,
              enabled: widget.enabled,
              readOnly: widget.readOnly,
              onTap: widget.onTap,
              maxLines: widget.maxLines,
              autofocus: widget.autofocus,
              textAlignVertical: widget.maxLines == 1
                  ? TextAlignVertical.center
                  : TextAlignVertical.top,
              style: glass.bodyStyle(
                color: widget.enabled
                    ? glass.textPrimary
                    : glass.textSecondary.withValues(alpha: 0.65),
                weight: FontWeight.w500,
              ),
              cursorColor: glass.primaryAccent,
              decoration: InputDecoration(
                isDense: true,
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                errorBorder: InputBorder.none,
                focusedErrorBorder: InputBorder.none,
                hintText: widget.hintText,
                hintStyle: glass.bodyStyle(
                  color: glass.textSecondary.withValues(alpha: 0.85),
                ),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: widget.prefixIcon != null ? 0 : 14,
                  vertical: widget.maxLines > 1 ? 12 : 10,
                ),
                prefixIcon: widget.prefixIcon != null
                    ? Icon(
                        widget.prefixIcon,
                        size: 20,
                        color: hasError
                            ? glass.danger
                            : _focused
                                ? glass.sheenEnd
                                : glass.textSecondary,
                      )
                    : null,
                prefixIconConstraints:
                    const BoxConstraints(minWidth: 42, minHeight: 40),
                suffixIcon: widget.suffixIcon,
                suffixIconConstraints:
                    const BoxConstraints(minWidth: 40, minHeight: 40),
              ),
            ),
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Row(
              children: [
                Icon(Icons.error_outline_rounded,
                    size: 13.5, color: glass.danger),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    widget.errorText!,
                    style: glass.captionStyle(
                      color: glass.danger,
                      weight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
