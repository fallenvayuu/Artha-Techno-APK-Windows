import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../theme/liquid_glass_theme.dart';
import 'glass_button.dart';

/// Definisi satu kolom pada [GlassDataTable].
@immutable
class GlassTableColumn<T> {
  const GlassTableColumn({
    required this.label,
    required this.cellBuilder,
    this.flex = 1,
    this.width,
    this.alignment = Alignment.centerLeft,
  });

  final String label;
  final Widget Function(BuildContext context, T item, int index) cellBuilder;
  final int flex;
  final double? width;
  final AlignmentGeometry alignment;
}

/// Tabel / daftar kaca pekat (90%) dengan:
/// - Baris tepat **52 px** (`glass.tableRowHeight`).
/// - **Header menempel (sticky header)** memakai 1 `BackdropFilter.grouped`
///   ketika [enableBlur] aktif & mode hemat mati.
/// - Rendering malas memakai `SliverList.builder` agar tetap 60 fps pada data banyak.
/// - Keadaan normal, hover, terpilih, dan kosong (ikon + kalimat + 1 tombol aksi).
class GlassDataTable<T> extends StatefulWidget {
  const GlassDataTable({
    super.key,
    required this.items,
    required this.columns,
    this.onRowTap,
    this.selectedIndex,
    this.headerHeight = 44,
    this.enableBlur = true,
    this.scrollController,
    this.onScrollNearEnd,
    this.emptyIcon = Icons.inbox_outlined,
    this.emptyMessage = 'Belum ada data untuk ditampilkan.',
    this.emptyActionLabel,
    this.onEmptyAction,
    this.minWidth,
    this.bottomPadding = 0,
  });

  final List<T> items;
  final List<GlassTableColumn<T>> columns;
  final void Function(T item, int index)? onRowTap;
  final int? selectedIndex;
  final double headerHeight;
  final bool enableBlur;
  final ScrollController? scrollController;
  final VoidCallback? onScrollNearEnd;
  final IconData emptyIcon;
  final String emptyMessage;
  final String? emptyActionLabel;
  final VoidCallback? onEmptyAction;
  final double? minWidth;
  final double bottomPadding;

  @override
  State<GlassDataTable<T>> createState() => _GlassDataTableState<T>();
}

class _GlassDataTableState<T> extends State<GlassDataTable<T>> {
  int? _hoveredIndex;
  bool _nearEndFired = false;

  @override
  Widget build(BuildContext context) {
    final glass = LiquidGlassTheme.of(context);
    final radius = glass.cardRadius;
    final useBlur =
        widget.enableBlur && !glass.powerSaving && glass.blurSigma > 0;

    final containerDecoration = glass.glassDecoration(
      tier: LiquidGlassTier.dense,
      radius: radius,
      showShadow: true,
    );

    if (widget.items.isEmpty) {
      return Container(
        decoration: containerDecoration,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: glass.primaryAccent.withValues(alpha: 0.10),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  widget.emptyIcon,
                  size: 32,
                  color: glass.primaryAccent,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                widget.emptyMessage,
                textAlign: TextAlign.center,
                style: glass.bodyStyle(
                  color: glass.textSecondary,
                  weight: FontWeight.w500,
                ),
              ),
              if (widget.emptyActionLabel != null &&
                  widget.onEmptyAction != null) ...[
                const SizedBox(height: 16),
                GlassButton(
                  label: widget.emptyActionLabel!,
                  onPressed: widget.onEmptyAction,
                  icon: Icons.add_rounded,
                ),
              ],
            ],
          ),
        ),
      );
    }

    final Widget innerScrollView = NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (widget.onScrollNearEnd != null) {
          final metrics = notification.metrics;
          if (metrics.maxScrollExtent > 0 &&
              metrics.pixels >= metrics.maxScrollExtent - 160) {
            if (!_nearEndFired) {
              _nearEndFired = true;
              widget.onScrollNearEnd!();
            }
          } else {
            _nearEndFired = false;
          }
        }
        return false;
      },
      child: CustomScrollView(
        controller: widget.scrollController,
        slivers: [
          SliverPersistentHeader(
            pinned: true,
            delegate: _StickyHeaderDelegate<T>(
              height: widget.headerHeight,
              columns: widget.columns,
              glass: glass,
              useBlur: useBlur,
            ),
          ),
          SliverList.builder(
            itemCount: widget.items.length,
            itemBuilder: (context, index) {
              final item = widget.items[index];
              final isSelected = widget.selectedIndex == index;
              final isHovered = _hoveredIndex == index;
              final isLast = index == widget.items.length - 1;

              final rowBg = isSelected
                  ? glass.selectedTintColor
                  : isHovered
                      ? glass.hoverOverlayColor
                      : Colors.transparent;

              return MouseRegion(
                cursor: widget.onRowTap != null
                    ? SystemMouseCursors.click
                    : SystemMouseCursors.basic,
                onEnter: (_) => setState(() => _hoveredIndex = index),
                onExit: (_) {
                  if (_hoveredIndex == index) {
                    setState(() => _hoveredIndex = null);
                  }
                },
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: widget.onRowTap == null
                      ? null
                      : () => widget.onRowTap!(item, index),
                  child: Container(
                    height: glass.tableRowHeight,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: rowBg,
                      border: isLast
                          ? null
                          : Border(
                              bottom: BorderSide(
                                color: glass.subtleDividerColor,
                                width: 1,
                              ),
                            ),
                    ),
                    child: Row(
                      children: [
                        for (final col in widget.columns)
                          _buildCellWrapper(
                            col,
                            DefaultTextStyle.merge(
                              style: glass.bodyStyle(
                                color: glass.textPrimary,
                                weight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                              child: col.cellBuilder(context, item, index),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
          if (widget.bottomPadding > 0)
            SliverToBoxAdapter(child: SizedBox(height: widget.bottomPadding)),
        ],
      ),
    );

    final Widget scrollView = widget.minWidth != null
        ? LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth >= widget.minWidth!) {
                return innerScrollView;
              }
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: widget.minWidth!,
                  height: constraints.maxHeight,
                  child: innerScrollView,
                ),
              );
            },
          )
        : innerScrollView;

    return Container(
      decoration: containerDecoration,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: scrollView,
      ),
    );
  }
}

Widget _buildCellWrapper<T>(GlassTableColumn<T> col, Widget child) {
  final aligned = Padding(
    padding: const EdgeInsets.symmetric(horizontal: 6),
    child: Align(
      alignment: col.alignment,
      child: child,
    ),
  );
  if (col.width != null) {
    return SizedBox(width: col.width, child: aligned);
  }
  return Expanded(flex: col.flex, child: aligned);
}

class _StickyHeaderDelegate<T> extends SliverPersistentHeaderDelegate {
  const _StickyHeaderDelegate({
    required this.height,
    required this.columns,
    required this.glass,
    required this.useBlur,
  });

  final double height;
  final List<GlassTableColumn<T>> columns;
  final LiquidGlassTheme glass;
  final bool useBlur;

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final fillColor = useBlur && overlapsContent
        ? glass.glassBaseColor.withValues(
            alpha: (glass.denseAlpha - 0.14).clamp(0.72, 0.90),
          )
        : glass.fillFor(LiquidGlassTier.dense);

    final header = Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: fillColor,
        border: Border(
          bottom: BorderSide(
            color: overlapsContent
                ? glass.glassBorderColor
                : glass.subtleDividerColor,
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          for (final col in columns)
            _buildCellWrapper(
              col,
              Text(
                col.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: glass.captionStyle(
                  color: glass.textSecondary,
                  weight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );

    if (!useBlur) {
      return header;
    }

    return ClipRect(
      child: BackdropFilter.grouped(
        filter: ImageFilter.blur(
          sigmaX: glass.blurSigma,
          sigmaY: glass.blurSigma,
        ),
        child: header,
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _StickyHeaderDelegate<T> oldDelegate) {
    return height != oldDelegate.height ||
        useBlur != oldDelegate.useBlur ||
        glass != oldDelegate.glass ||
        columns != oldDelegate.columns;
  }
}
