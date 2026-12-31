import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/liquid_glass_theme.dart';
import '../../../../core/utils/platform_info.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/glass/glass.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../models/dot_matrix_models.dart';
import '../../models/nota_print_model.dart';
import '../../providers/dot_matrix_provider.dart';
import '../../services/escp_logo_encoder.dart';
import '../../services/nota_layout_engine.dart';
import '../../services/nota_privacy_guard.dart';

/// Jendela **Print Preview** gaya Master-detail (FR-06):
/// - Font monospace `Courier New` + gambar logo 1-bit di posisi yang sama (WYSIWYG).
/// - Toolbar: `|< < # > >|`, **Print**, **Cari**, **Simpan PDF**, **Simpan TXT**, **Zoom**, **Ruler 1–80**.
Future<void> showDotMatrixPreviewDialog(
  BuildContext context, {
  required NotaPrintModel model,
  DotMatrixSettings? settingsOverride,
}) {
  return GlassTransitions.showScaleDialog<void>(
    context: context,
    builder: (_) => _DotMatrixPreviewDialog(
      model: model,
      settingsOverride: settingsOverride,
    ),
  );
}

class _DotMatrixPreviewDialog extends ConsumerStatefulWidget {
  const _DotMatrixPreviewDialog({
    required this.model,
    this.settingsOverride,
  });

  final NotaPrintModel model;
  final DotMatrixSettings? settingsOverride;

  @override
  ConsumerState<_DotMatrixPreviewDialog> createState() =>
      _DotMatrixPreviewDialogState();
}

class _DotMatrixPreviewDialogState
    extends ConsumerState<_DotMatrixPreviewDialog> {
  int _pageIndex = 0;
  double _zoom = 1.0;
  bool _showRuler = true;
  bool _showSearch = false;
  String _searchQuery = '';
  bool _printing = false;

  EncodedEscpLogo? _logo;
  List<String> _logoWarnings = const [];
  NotaLayoutDocument? _doc;
  String? _privacyError;

  @override
  void initState() {
    super.initState();
    _prepare();
  }

  DotMatrixSettings get _settings =>
      widget.settingsOverride ??
      ref.read<DotMatrixSettings>(dotMatrixSettingsProvider);

  Future<void> _prepare() async {
    final settings = _settings;
    final svc = ref.read(dotMatrixServiceProvider);
    final lw = <String>[];
    final logo = await svc.loadEncodedLogo(settings, warningsOut: lw);

    try {
      final doc = NotaLayoutEngine.buildNota(
        widget.model,
        settings: settings,
        runPrivacyGuard: true,
      );
      if (mounted) {
        setState(() {
          _logo = logo;
          _logoWarnings = lw;
          _doc = doc;
          _privacyError = null;
        });
      }
    } on NotaPrivacyViolationException catch (e) {
      if (mounted) {
        setState(() {
          _logo = logo;
          _logoWarnings = lw;
          _privacyError = e.message;
        });
      }
    }
  }

  Future<void> _printNow() async {
    final settings = _settings;
    final actor = ref.read(currentUserProvider)?.name ?? 'Kasir';
    setState(() => _printing = true);
    try {
      final res = await ref.read(dotMatrixServiceProvider).enqueueNota(
            widget.model,
            actor: actor,
            settingsOverride: settings,
            isReprint: widget.model.isReprint,
          );
      ref.invalidate(dotMatrixHistoryProvider);
      if (!mounted) return;
      showAppSnackBar(
        context,
        res.message,
        isError: !res.success,
      );
    } finally {
      if (mounted) setState(() => _printing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final glass = LiquidGlassTheme.of(context);
    final settings = _settings;
    final doc = _doc;
    final totalPages = doc?.pages.length ?? 1;
    final currentPage =
        doc == null ? null : doc.pages[_pageIndex.clamp(0, totalPages - 1)];

    final allWarnings = <String>[
      ..._logoWarnings,
      if (doc != null) ...doc.warnings,
    ];

    return Dialog(
      backgroundColor: glass.fillFor(LiquidGlassTier.dense),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(glass.panelRadius),
        side: BorderSide(color: glass.glassBorderColor),
      ),
      insetPadding: const EdgeInsets.all(20),
      child: SizedBox(
        width: 980,
        height: 700,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header & Toolbar Master-detail
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 12, 10),
              child: Row(
                children: [
                  Icon(Icons.preview_rounded, color: glass.sheenEnd),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Pratinjau Nota LX-300+II — ${widget.model.noRef}',
                      style: glass.subtitleStyle(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: glass.isDark
                    ? Colors.black.withValues(alpha: 0.22)
                    : glass.primaryAccent.withValues(alpha: 0.05),
                border: Border.symmetric(
                  horizontal: BorderSide(color: glass.subtleDividerColor),
                ),
              ),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  // Navigasi halaman |< < # > >|
                  IconButton(
                    tooltip: 'Halaman Pertama',
                    visualDensity: VisualDensity.compact,
                    onPressed: _pageIndex > 0
                        ? () => setState(() => _pageIndex = 0)
                        : null,
                    icon: const Icon(Icons.first_page_rounded, size: 20),
                  ),
                  IconButton(
                    tooltip: 'Sebelumnya',
                    visualDensity: VisualDensity.compact,
                    onPressed: _pageIndex > 0
                        ? () => setState(() => _pageIndex--)
                        : null,
                    icon: const Icon(Icons.chevron_left_rounded, size: 20),
                  ),
                  Text(
                    'Hal. ${_pageIndex + 1}/$totalPages',
                    style: glass.captionStyle(
                      color: glass.textPrimary,
                      weight: FontWeight.w700,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Berikutnya',
                    visualDensity: VisualDensity.compact,
                    onPressed: _pageIndex < totalPages - 1
                        ? () => setState(() => _pageIndex++)
                        : null,
                    icon: const Icon(Icons.chevron_right_rounded, size: 20),
                  ),
                  IconButton(
                    tooltip: 'Halaman Terakhir',
                    visualDensity: VisualDensity.compact,
                    onPressed: _pageIndex < totalPages - 1
                        ? () => setState(() => _pageIndex = totalPages - 1)
                        : null,
                    icon: const Icon(Icons.last_page_rounded, size: 20),
                  ),
                  const SizedBox(width: 8),
                  // Zoom
                  IconButton(
                    tooltip: 'Perkecil',
                    visualDensity: VisualDensity.compact,
                    onPressed: _zoom > 0.75
                        ? () => setState(() => _zoom = (_zoom - 0.15).clamp(0.75, 1.8))
                        : null,
                    icon: const Icon(Icons.zoom_out_rounded, size: 19),
                  ),
                  Text(
                    '${(_zoom * 100).round()}%',
                    style: glass.captionStyle(weight: FontWeight.w700),
                  ),
                  IconButton(
                    tooltip: 'Perbesar',
                    visualDensity: VisualDensity.compact,
                    onPressed: _zoom < 1.8
                        ? () => setState(() => _zoom = (_zoom + 0.15).clamp(0.75, 1.8))
                        : null,
                    icon: const Icon(Icons.zoom_in_rounded, size: 19),
                  ),
                  GlassStatusChip(
                    label: 'Ruler 1–80',
                    selected: _showRuler,
                    compact: true,
                    onTap: () => setState(() => _showRuler = !_showRuler),
                  ),
                  GlassStatusChip(
                    label: 'Cari',
                    icon: Icons.search_rounded,
                    selected: _showSearch,
                    compact: true,
                    onTap: () => setState(() {
                      _showSearch = !_showSearch;
                      if (!_showSearch) _searchQuery = '';
                    }),
                  ),
                  const SizedBox(width: 8),
                  GlassButton(
                    label: 'Simpan PDF',
                    variant: GlassButtonVariant.secondary,
                    icon: Icons.picture_as_pdf_outlined,
                    height: 36,
                    onPressed: _privacyError != null
                        ? null
                        : () async {
                            final path = await ref
                                .read(dotMatrixServiceProvider)
                                .saveOrShareNotaPdf(
                                  model: widget.model,
                                  settings: settings,
                                );
                            if (context.mounted &&
                                PlatformInfo.isWindows &&
                                path != null) {
                              showAppSnackBar(
                                context,
                                'PDF tersimpan di: $path',
                              );
                            }
                          },
                  ),
                  if (PlatformInfo.isWindows)
                    GlassButton(
                      label: 'Simpan TXT',
                      variant: GlassButtonVariant.secondary,
                      icon: Icons.description_outlined,
                      height: 36,
                      onPressed: _privacyError != null
                          ? null
                          : () async {
                              final path = await ref
                                  .read(dotMatrixServiceProvider)
                                  .saveNotaTxt(
                                    model: widget.model,
                                    settings: settings,
                                  );
                              if (context.mounted && path != null) {
                                showAppSnackBar(
                                  context,
                                  'TXT tersimpan di: $path',
                                );
                              }
                            },
                    ),
                  if (PlatformInfo.isWindows)
                    GlassButton(
                      label: 'Print',
                      icon: Icons.print_rounded,
                      height: 36,
                      isLoading: _printing,
                      onPressed:
                          (_printing || _privacyError != null) ? null : _printNow,
                    ),
                ],
              ),
            ),

            if (_showSearch)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: GlassInput.search(
                  hintText: 'Cari teks pada pratinjau nota...',
                  onChanged: (v) => setState(() => _searchQuery = v.trim().toLowerCase()),
                ),
              ),

            if (allWarnings.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD97706).withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: allWarnings
                        .map(
                          (w) => Text(
                            '• $w',
                            style: glass.captionStyle(
                              color: glass.readableStatusTextColor(
                                const Color(0xFFB45309),
                              ),
                              weight: FontWeight.w600,
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
              ),

            // Area kertas continuous form (kuning krem ringan seperti preview referensi lama)
            Expanded(
              child: _privacyError != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          _privacyError!,
                          style: glass.subtitleStyle(color: glass.danger),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  : currentPage == null
                      ? const Center(child: CircularProgressIndicator())
                      : SingleChildScrollView(
                          padding: const EdgeInsets.all(20),
                          child: Center(
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: _PaperSheetPreview(
                                page: currentPage,
                                settings: settings,
                                logoPng: _logo?.previewPngBytes,
                                zoom: _zoom,
                                showRuler: _showRuler,
                                searchQuery: _searchQuery,
                              ),
                            ),
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PaperSheetPreview extends StatelessWidget {
  const _PaperSheetPreview({
    required this.page,
    required this.settings,
    required this.logoPng,
    required this.zoom,
    required this.showRuler,
    required this.searchQuery,
  });

  final NotaLayoutPage page;
  final DotMatrixSettings settings;
  final Uint8List? logoPng;
  final double zoom;
  final bool showRuler;
  final String searchQuery;

  @override
  Widget build(BuildContext context) {
    final fontSize = 12.2 * zoom;
    final logoAlign = switch (settings.logoAlign) {
      DotMatrixLogoAlign.left => Alignment.centerLeft,
      DotMatrixLogoAlign.center => Alignment.center,
      DotMatrixLogoAlign.right => Alignment.centerRight,
    };

    const paperBg = Color(0xFFFFFCEB);
    const inkColor = Color(0xFF1F242B);

    return Container(
      padding: EdgeInsets.all(22 * zoom),
      decoration: BoxDecoration(
        color: paperBg,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: const Color(0xFFD6CEAE)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x22000000),
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showRuler) ...[
            Text(
              '         1         2         3         4         5         6         7         8',
              style: TextStyle(
                fontFamily: 'Courier New',
                fontFamilyFallback: const ['Consolas', 'monospace'],
                fontSize: fontSize,
                height: 1.08,
                color: const Color(0xFF7B8594),
              ),
            ),
            Text(
              '12345678901234567890123456789012345678901234567890123456789012345678901234567890',
              style: TextStyle(
                fontFamily: 'Courier New',
                fontFamilyFallback: const ['Consolas', 'monospace'],
                fontSize: fontSize,
                height: 1.08,
                color: const Color(0xFF9AA3B0),
              ),
            ),
            const SizedBox(height: 6),
          ],

          if (page.showLogo && logoPng != null)
            SizedBox(
              width: 80 * fontSize * 0.605,
              child: Align(
                alignment: logoAlign,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Image.memory(
                    logoPng!,
                    width: settings.effectiveLogoWidthMm * 3.2 * zoom,
                    height: settings.effectiveLogoHeightMm * 3.2 * zoom,
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.none,
                  ),
                ),
              ),
            ),

          for (final line in page.lines)
            _buildMonoLine(line, fontSize, inkColor),

          SizedBox(height: 10 * zoom),
          // Garis perforasi putus-putus
          Text(
            '- - - - - - - - - - - - - - -  PERFORASI / TOF  - - - - - - - - - - - - - - - -',
            style: TextStyle(
              fontFamily: 'Courier New',
              fontFamilyFallback: const ['Consolas', 'monospace'],
              fontSize: fontSize * 0.85,
              color: const Color(0xFF94A3B8),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMonoLine(NotaLayoutLine line, double fontSize, Color inkColor) {
    final isBold = line.style == NotaLineStyle.bold ||
        line.style == NotaLineStyle.doubleWidthBold ||
        line.style == NotaLineStyle.nlqRomanBold;
    final matched = searchQuery.isNotEmpty &&
        line.text.toLowerCase().contains(searchQuery);

    return Container(
      color: matched ? const Color(0xFFFDE047) : Colors.transparent,
      child: Text(
        line.text.isEmpty ? ' ' : line.text,
        style: TextStyle(
          fontFamily: 'Courier New',
          fontFamilyFallback: const ['Consolas', 'monospace'],
          fontSize: line.style == NotaLineStyle.condensed
              ? fontSize * 0.82
              : fontSize,
          fontWeight: isBold ? FontWeight.w700 : FontWeight.w400,
          letterSpacing: line.style == NotaLineStyle.doubleWidthBold ? 1.6 : 0,
          height: 1.24,
          color: inkColor,
        ),
      ),
    );
  }
}
