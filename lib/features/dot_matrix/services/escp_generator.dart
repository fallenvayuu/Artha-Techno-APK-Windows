import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/dot_matrix_models.dart';
import 'escp_logo_encoder.dart';
import 'nota_layout_engine.dart';
import 'nota_privacy_guard.dart';

/// Generator stream byte **ESC/P** (Mode A Hybrid & Mode C Text-Only fallback)
/// serta generator PDF monospace untuk fitur Simpan PDF di Print Preview.
class EscpGenerator {
  EscpGenerator._();

  static const int maxChunkBytes = 4096; // §3 Buffer 64 KB -> kirim <= 4 KB

  /// Membangun stream byte ESC/P siap kirim ke Epson LX-300+II.
  static Uint8List buildBytes({
    required NotaLayoutDocument document,
    required DotMatrixSettings settings,
    EncodedEscpLogo? logo,
  }) {
    if (settings.engineMode == DotMatrixEngineMode.textOnly) {
      return _buildTextOnlyBytes(document, settings);
    }

    final bb = BytesBuilder(copy: false);

    // Inisialisasi job (FR-03.1 & §10)
    bb.add(const [0x1B, 0x40]); // ESC @ reset
    bb.add(const [0x1B, 0x74, 0x01]); // ESC t 1 (PC437)
    bb.add(const [0x1B, 0x52, 0x00]); // ESC R 0 (USA)

    // Panjang form (ESC C n baris)
    bb.add([0x1B, 0x43, document.formLines.clamp(1, 127)]);

    // LPI (ESC 2 = 1/6", ESC 0 = 1/8")
    bb.add(settings.lpi == DotMatrixLpi.lpi8
        ? const [0x1B, 0x30]
        : const [0x1B, 0x32]);

    // Skip perforasi bawah (ESC N n)
    if (settings.skipPerforationLines > 0) {
      bb.add([0x1B, 0x4E, settings.skipPerforationLines.clamp(1, 20)]);
    }

    // Margin kiri & kanan (kolom @10 cpi, 1 kolom = 2.54 mm)
    final leftCols =
        ((settings.marginLeftMm + settings.tofOffsetHorizontalMm) / 2.54)
            .round()
            .clamp(0, 12);
    final rightCols = (80 - (settings.marginRightMm / 2.54).round())
        .clamp(40, 80);
    bb.add([0x1B, 0x6C, leftCols]); // ESC l n
    bb.add([0x1B, 0x51, rightCols]); // ESC Q n

    // Double-strike otomatis bila rangkap >= 3 (FR-02.7)
    if (settings.shouldUseDoubleStrike) {
      bb.add(const [0x1B, 0x47]); // ESC G
    }

    // Hitung posisi horizontal logo dalam satuan 1/60" (area cetak 8" = 480 unit)
    final logoUnits60 =
        logo == null ? 0 : (logo.widthDots * 60 / logo.dpiHorizontal).round();
    final alignUnits60 = switch (settings.logoAlign) {
      DotMatrixLogoAlign.left => 0,
      DotMatrixLogoAlign.center => math.max(0, (480 - logoUnits60) ~/ 2),
      DotMatrixLogoAlign.right => math.max(0, 480 - logoUnits60),
    };

    for (var pIdx = 0; pIdx < document.pages.length; pIdx++) {
      final page = document.pages[pIdx];

      // Logo (Layout L1 atau L2 Pass Scheduler)
      if (page.showLogo && logo != null) {
        if (settings.logoLayout == DotMatrixLogoLayout.l2SideBySide &&
            page.l2HeaderTextLines.isNotEmpty) {
          _writeL2SideBySideHeader(
            bb: bb,
            logo: logo,
            headerLines: page.l2HeaderTextLines,
            lpi: settings.lpi,
          );
          // Sisanya (garis === ke bawah)
          final bodyStart = math.min(
            page.lines.length,
            page.lines.indexWhere((l) => l.text.startsWith('====')),
          );
          final startIdx = bodyStart < 0 ? 0 : bodyStart;
          for (var i = startIdx; i < page.lines.length; i++) {
            _writeStyledLine(bb, page.lines[i]);
          }
        } else {
          // Layout L1: logo di atas header (stabil)
          bb.add(logo.buildL1Bytes(horizontalOffsetUnits60: alignUnits60));
          for (final line in page.lines) {
            _writeStyledLine(bb, line);
          }
        }
      } else {
        for (final line in page.lines) {
          _writeStyledLine(bb, line);
        }
      }

      // Ganti halaman / akhir form
      final isLastPage = pIdx == document.pages.length - 1;
      if (!isLastPage || settings.endBehavior == DotMatrixEndBehavior.formFeed) {
        bb.addByte(0x0C); // FF
      }
    }

    if (settings.shouldUseDoubleStrike) {
      bb.add(const [0x1B, 0x48]); // ESC H off
    }
    return bb.toBytes();
  }

  /// Pass Scheduler **Layout L2** (§9.5): menggabungkan strip logo (8/72") dan
  /// baris teks (12/72" @6lpi atau 9/72" @8lpi) di posisi vertikal `y` (1/72").
  static void _writeL2SideBySideHeader({
    required BytesBuilder bb,
    required EncodedEscpLogo logo,
    required List<NotaLayoutLine> headerLines,
    required DotMatrixLpi lpi,
  }) {
    final textStepY = lpi == DotMatrixLpi.lpi6 ? 12 : 9; // satuan 1/72"
    final logoUnits60 = (logo.widthDots * 60 / logo.dpiHorizontal).round();
    final textXUnits60 = (logoUnits60 + 18).clamp(120, 300); // spasi 0.3"
    final textXL = textXUnits60 & 0xFF;
    final textXH = (textXUnits60 >> 8) & 0xFF;
    final maxRightChars = ((480 - textXUnits60) / 6).floor().clamp(30, 58);

    final yEvents = <int, _L2PassEvent>{};
    for (var s = 0; s < logo.stripCount; s++) {
      final y = s * 8;
      yEvents.putIfAbsent(y, _L2PassEvent.new).stripIndex = s;
    }
    for (var t = 0; t < headerLines.length; t++) {
      final y = t * textStepY;
      yEvents.putIfAbsent(y, _L2PassEvent.new).textLine = headerLines[t];
    }

    final sortedY = yEvents.keys.toList()..sort();
    bb.add(const [0x1B, 0x55, 0x01]); // unidirectional selama pass header

    var curY = 0;
    for (final y in sortedY) {
      final deltaY = y - curY;
      if (deltaY > 0) {
        var remaining = deltaY * 3; // 1/72" = 3 unit 1/216"
        while (remaining > 0) {
          final step = math.min(255, remaining);
          bb.add([0x1B, 0x4A, step]); // ESC J n
          remaining -= step;
        }
        curY = y;
      }

      final ev = yEvents[y]!;
      if (ev.stripIndex != null) {
        bb.add(const [0x0D]); // CR ke X = 0
        bb.add(logo.stripCommand(ev.stripIndex!));
      }
      if (ev.textLine != null) {
        bb.add(const [0x0D]); // CR ke X = 0 lalu lompat ke kolom kanan logo
        bb.add([0x1B, 0x24, textXL, textXH]);
        final trimmed = ev.textLine!.text.length > maxRightChars
            ? ev.textLine!.text.substring(0, maxRightChars)
            : ev.textLine!.text;
        _writeRawStyledSegment(
          bb,
          NotaLayoutLine(trimmed, style: ev.textLine!.style),
        );
      }
    }

    // Lanjut ke grid 1/6" berikutnya
    final bandBottom = math.max(
      logo.stripCount * 8,
      headerLines.length * textStepY,
    );
    final remY = bandBottom - curY;
    if (remY > 0) {
      var remaining = remY * 3;
      while (remaining > 0) {
        final step = math.min(255, remaining);
        bb.add([0x1B, 0x4A, step]);
        remaining -= step;
      }
    }
    bb.add(const [0x0D, 0x0A]);
    bb.add(const [0x1B, 0x55, 0x00]); // kembali bidirectional
    bb.add(const [0x1B, 0x32]); // kembali 1/6"
  }

  static void _writeStyledLine(BytesBuilder bb, NotaLayoutLine line) {
    _writeRawStyledSegment(bb, line);
    bb.add(const [0x0D, 0x0A]); // CR LF
  }

  static void _writeRawStyledSegment(BytesBuilder bb, NotaLayoutLine line) {
    final safe = NotaPrivacyGuard.sanitizeToAscii(line.text);
    final encoded = latin1.encode(safe);

    switch (line.style) {
      case NotaLineStyle.normal:
        bb.add(encoded);
      case NotaLineStyle.bold:
        bb.add(const [0x1B, 0x45]); // ESC E
        bb.add(encoded);
        bb.add(const [0x1B, 0x46]); // ESC F
      case NotaLineStyle.doubleWidthBold:
        bb.add(const [0x1B, 0x45, 0x0E]); // ESC E + SO
        bb.add(encoded);
        bb.add(const [0x14, 0x1B, 0x46]); // DC4 + ESC F
      case NotaLineStyle.nlqRomanBold:
        bb.add(const [0x1B, 0x78, 0x01, 0x1B, 0x6B, 0x00, 0x1B, 0x45]);
        bb.add(encoded);
        bb.add(const [0x1B, 0x46, 0x1B, 0x78, 0x00, 0x1B, 0x50]);
      case NotaLineStyle.condensed:
        bb.addByte(0x0F); // SI
        bb.add(encoded);
        bb.addByte(0x12); // DC2
      case NotaLineStyle.underline:
        bb.add(const [0x1B, 0x2D, 0x01]);
        bb.add(encoded);
        bb.add(const [0x1B, 0x2D, 0x00]);
    }
  }

  /// Mode C: Text Only ASCII polos tanpa ESC/P (darurat / driver Generic Text Only).
  static Uint8List _buildTextOnlyBytes(
    NotaLayoutDocument document,
    DotMatrixSettings settings,
  ) {
    final sb = StringBuffer();
    for (var pIdx = 0; pIdx < document.pages.length; pIdx++) {
      final page = document.pages[pIdx];
      for (final line in page.lines) {
        sb.write(NotaPrivacyGuard.sanitizeToAscii(line.text));
        sb.write('\r\n');
      }
      if (pIdx < document.pages.length - 1 ||
          settings.endBehavior == DotMatrixEndBehavior.formFeed) {
        sb.write('\x0C');
      }
    }
    return Uint8List.fromList(latin1.encode(sb.toString()));
  }

  /// Memecah stream ESC/P menjadi chunk <= 4 KB (FR-03.3).
  static List<Uint8List> splitChunks(
    Uint8List bytes, {
    int maxChunkSize = maxChunkBytes,
  }) {
    if (bytes.length <= maxChunkSize) return [bytes];
    final out = <Uint8List>[];
    for (var i = 0; i < bytes.length; i += maxChunkSize) {
      final end = math.min(i + maxChunkSize, bytes.length);
      out.add(Uint8List.sublistView(bytes, i, end));
    }
    return out;
  }

  /// Menghasilkan PDF monospace bergaya dot matrix (beserta logo 1-bit) untuk
  /// tombol **Simpan PDF** pada Print Preview maupun Mode B GDI fallback.
  static Future<Uint8List> generatePreviewPdf({
    required NotaLayoutDocument document,
    required DotMatrixSettings settings,
    EncodedEscpLogo? logo,
  }) async {
    final pdf = pw.Document();
    final pageW = settings.effectiveWidthInches * PdfPageFormat.inch;
    final pageH = settings.effectiveHeightInches * PdfPageFormat.inch;
    final format = PdfPageFormat(pageW, pageH, marginAll: 18);
    final logoImage =
        logo != null ? pw.MemoryImage(logo.previewPngBytes) : null;

    for (final page in document.pages) {
      pdf.addPage(
        pw.Page(
          pageFormat: format,
          build: (_) {
            final align = switch (settings.logoAlign) {
              DotMatrixLogoAlign.left => pw.CrossAxisAlignment.start,
              DotMatrixLogoAlign.center => pw.CrossAxisAlignment.center,
              DotMatrixLogoAlign.right => pw.CrossAxisAlignment.end,
            };
            return pw.Column(
              crossAxisAlignment: align,
              children: [
                if (page.showLogo && logoImage != null) ...[
                  pw.Image(
                    logoImage,
                    width: settings.effectiveLogoWidthMm * PdfPageFormat.mm,
                    height: settings.effectiveLogoHeightMm * PdfPageFormat.mm,
                    fit: pw.BoxFit.contain,
                  ),
                  pw.SizedBox(height: 6),
                ],
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                  children: page.lines.map((line) {
                    final isBold = line.style == NotaLineStyle.bold ||
                        line.style == NotaLineStyle.doubleWidthBold ||
                        line.style == NotaLineStyle.nlqRomanBold;
                    final fontSize =
                        line.style == NotaLineStyle.condensed ? 7.2 : 9.0;
                    return pw.Text(
                      line.text.isEmpty ? ' ' : line.text,
                      style: pw.TextStyle(
                        font: isBold
                            ? pw.Font.courierBold()
                            : pw.Font.courier(),
                        fontSize: fontSize,
                        lineSpacing: 1.0,
                      ),
                    );
                  }).toList(),
                ),
              ],
            );
          },
        ),
      );
    }

    return pdf.save();
  }
}

class _L2PassEvent {
  int? stripIndex;
  NotaLayoutLine? textLine;
}
