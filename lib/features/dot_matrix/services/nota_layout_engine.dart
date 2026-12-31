import 'dart:math' as math;

import '../models/dot_matrix_models.dart';
import '../models/nota_print_model.dart';
import 'nota_privacy_guard.dart';

/// Gaya cetak per baris pada grid 80 kolom (single source of truth Preview + ESC/P).
enum NotaLineStyle {
  normal,
  bold,
  doubleWidthBold,
  nlqRomanBold,
  condensed,
  underline,
}

/// Satu baris terformat dalam satu halaman nota (maks. 80 karakter @10 cpi).
class NotaLayoutLine {
  const NotaLayoutLine(
    this.text, {
    this.style = NotaLineStyle.normal,
    this.isFreeTextNote = false,
  });

  final String text;
  final NotaLineStyle style;
  final bool isFreeTextNote; // Dikecualikan dari scan Privacy Guard (FR-09.4)
}

/// Satu halaman nota yang siap dirender di Print Preview maupun ESC/P Generator.
class NotaLayoutPage {
  const NotaLayoutPage({
    required this.pageNumber,
    required this.totalPages,
    required this.lines,
    required this.showLogo,
    required this.logoLinesReserved,
    required this.l2HeaderTextLines,
  });

  final int pageNumber;
  final int totalPages;
  final List<NotaLayoutLine> lines;
  final bool showLogo;
  final int logoLinesReserved;
  final List<NotaLayoutLine> l2HeaderTextLines;
}

/// Hasil Layout Engine (Single Source of Truth — FR-03.6).
class NotaLayoutDocument {
  const NotaLayoutDocument({
    required this.docRef,
    required this.pages,
    required this.formLines,
    required this.warnings,
    required this.columnWidth,
  });

  final String docRef;
  final List<NotaLayoutPage> pages;
  final int formLines;
  final List<String> warnings;
  final int columnWidth;

  /// Seluruh baris teks polos (untuk export TXT, pencarian preview, & pengujian).
  List<String> get allTextLines => [
        for (final p in pages)
          for (final l in p.lines) l.text,
      ];

  String toPlainText() {
    final sb = StringBuffer();
    for (var i = 0; i < pages.length; i++) {
      if (i > 0) sb.writeln('\n${'=' * columnWidth} (Ganti Halaman / FF)\n');
      for (final line in pages[i].lines) {
        sb.writeln(line.text);
      }
    }
    return sb.toString();
  }
}

/// Engine layout grid **80 kolom tetap** untuk printer dot matrix Epson LX-300+II (§8).
class NotaLayoutEngine {
  NotaLayoutEngine._();

  static const int columns = 80;

  /// Format angka Rupiah dengan pemisah ribuan titik tanpa simbol (BR-05).
  static String formatAmount(int value) {
    final neg = value < 0;
    final digits = value.abs().toString();
    final sb = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) {
        sb.write('.');
      }
      sb.write(digits[i]);
    }
    return neg ? '-$sb' : sb.toString();
  }

  static String formatQty(double qty) {
    if (qty == qty.roundToDouble()) return qty.round().toString();
    return qty.toStringAsFixed(2).replaceAll('.', ',');
  }

  static String formatDate(DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final y = dt.year.toString().padLeft(4, '0');
    return '$d/$m/$y';
  }

  static String formatTime(DateTime dt) {
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  /// Menyusun dokumen nota lengkap (paging otomatis, wrap, header berulang, Privacy Guard).
  static NotaLayoutDocument buildNota(
    NotaPrintModel model, {
    required DotMatrixSettings settings,
    bool runPrivacyGuard = true,
  }) {
    final warnings = <String>[];
    final formLines = settings.formLines;
    final logoLines = (settings.enableLogo && !settings.logoPreprinted)
        ? ((settings.effectiveLogoHeightMm / 25.4 * 72.0) /
                (72.0 / settings.lpi.value))
            .ceil()
            .clamp(2, 10)
        : (settings.logoPreprinted
            ? ((settings.effectiveLogoHeightMm / 25.4 * 72.0) /
                    (72.0 / settings.lpi.value))
                .ceil()
                .clamp(2, 10)
            : 0);

    // Hitung lebar kolom dinamis (SELALU tepat 80 karakter sesuai §8.2)
    const noW = 3;
    final codeW = settings.showCodeColumn ? 10 : 0;
    const qtyW = 5;
    const priceW = 11;
    final discW = settings.showDiscountColumn ? 9 : 0;
    const totalW = 12;

    var used = noW + 1 + qtyW + 1 + priceW + 1 + totalW + 1;
    if (settings.showCodeColumn) used += codeW + 1;
    if (settings.showDiscountColumn) used += discW + 1;
    final nameW = (columns - used).clamp(16, 48);

    // Header baris teks (kompatibel L1 & L2)
    final topOffsetLines = (settings.marginTopMm + settings.tofOffsetVerticalMm)
        .round()
        .clamp(0, 4);
    final headerTextLines = _buildCompanyAndDocHeader(
      model: model,
      settings: settings,
      pageNumber: 1,
      totalPages: 1,
      warnings: warnings,
    );

    final tableHeader = _buildTableHeader(
      noW: noW,
      codeW: codeW,
      nameW: nameW,
      qtyW: qtyW,
      priceW: priceW,
      discW: discW,
      totalW: totalW,
      settings: settings,
    );

    // Rakit seluruh baris item (termasuk wrap nama barang panjang)
    final itemLineGroups = <List<NotaLayoutLine>>[];
    for (final item in model.items) {
      final rawName = NotaPrivacyGuard.sanitizeToAscii(item.name);
      final nameWithUnit = settings.showUnitColumn && item.unit.isNotEmpty
          ? '$rawName (${NotaPrivacyGuard.sanitizeToAscii(item.unit)})'
          : rawName;
      final wrappedNames = _wrapWords(nameWithUnit, nameW);
      final group = <NotaLayoutLine>[];
      for (var wIdx = 0; wIdx < wrappedNames.length; wIdx++) {
        if (wIdx == 0) {
          group.add(
            NotaLayoutLine(
              _formatItemRow(
                no: item.no.toString(),
                code: NotaPrivacyGuard.sanitizeToAscii(item.code),
                name: wrappedNames[wIdx],
                qty: formatQty(item.qty),
                price: formatAmount(item.unitPrice),
                disc: formatAmount(item.discount),
                total: formatAmount(item.lineTotal),
                noW: noW,
                codeW: codeW,
                nameW: nameW,
                qtyW: qtyW,
                priceW: priceW,
                discW: discW,
                totalW: totalW,
                settings: settings,
              ),
            ),
          );
        } else {
          group.add(
            NotaLayoutLine(
              _formatItemRow(
                no: '',
                code: '',
                name: wrappedNames[wIdx],
                qty: '',
                price: '',
                disc: '',
                total: '',
                noW: noW,
                codeW: codeW,
                nameW: nameW,
                qtyW: qtyW,
                priceW: priceW,
                discW: discW,
                totalW: totalW,
                settings: settings,
              ),
            ),
          );
        }
      }
      itemLineGroups.add(group);
    }

    // Footer akhir (ringkasan, terbilang, bayar, catatan, garansi, TTD)
    final footerLines = _buildFooterLines(model: model, settings: settings);

    // Kapasitas baris item per halaman
    final headerFixedCost = topOffsetLines +
        (settings.logoLayout == DotMatrixLogoLayout.l1Top ? logoLines : 0) +
        headerTextLines.length +
        3; // garis ===, header kolom, garis ---
    final footerCost = footerLines.length;
    final availableForItemsLast =
        math.max(4, formLines - headerFixedCost - footerCost - settings.skipPerforationLines);
    final availableForItemsMiddle =
        math.max(6, formLines - headerFixedCost - 3 - settings.skipPerforationLines);

    // Bagi item ke halaman (single-pass atau multi-page bersambung)
    final pageItemBuckets = <List<NotaLayoutLine>>[];
    final flatAll = <NotaLayoutLine>[
      for (final g in itemLineGroups) ...g,
    ];

    if (flatAll.length <= availableForItemsLast) {
      pageItemBuckets.add(flatAll);
    } else {
      var cursor = 0;
      while (cursor < itemLineGroups.length) {
        final bucket = <NotaLayoutLine>[];
        final isPotentialLast =
            _countRemainingLines(itemLineGroups, cursor) <= availableForItemsLast;
        final cap = isPotentialLast ? availableForItemsLast : availableForItemsMiddle;

        while (cursor < itemLineGroups.length) {
          final group = itemLineGroups[cursor];
          if (bucket.isNotEmpty && bucket.length + group.length > cap) break;
          bucket.addAll(group);
          cursor++;
        }
        pageItemBuckets.add(bucket);
      }
      // Jika halaman terakhir ternyata masih melebihi ruang footer, tambah halaman penutup.
      if (pageItemBuckets.isNotEmpty &&
          pageItemBuckets.last.length > availableForItemsLast) {
        final last = pageItemBuckets.removeLast();
        pageItemBuckets.add(last.sublist(0, math.min(availableForItemsMiddle, last.length)));
        final overflow = last.sublist(math.min(availableForItemsMiddle, last.length));
        pageItemBuckets.add(overflow);
      }
    }

    if (pageItemBuckets.isEmpty) {
      pageItemBuckets.add(const [NotaLayoutLine('(Tidak ada item)')]);
    }

    final totalPages = pageItemBuckets.length;
    if (totalPages > 1) {
      warnings.add(
        'Nota bersambung menjadi $totalPages halaman karena jumlah item melebihi kapasitas $formLines baris.',
      );
    }

    final pages = <NotaLayoutPage>[];
    for (var pIdx = 0; pIdx < totalPages; pIdx++) {
      final pageNum = pIdx + 1;
      final isLastPage = pageNum == totalPages;
      final showLogoOnPage =
          (settings.enableLogo || settings.logoPreprinted) &&
              (pageNum == 1 || settings.printLogoAllPages);

      final pageHeader = _buildCompanyAndDocHeader(
        model: model,
        settings: settings,
        pageNumber: pageNum,
        totalPages: totalPages,
        warnings: pIdx == 0 ? warnings : <String>[],
      );

      final lines = <NotaLayoutLine>[];
      for (var t = 0; t < topOffsetLines; t++) {
        lines.add(const NotaLayoutLine(''));
      }

      if (settings.logoLayout == DotMatrixLogoLayout.l1Top &&
          showLogoOnPage &&
          settings.logoPreprinted) {
        for (var r = 0; r < logoLines; r++) {
          lines.add(const NotaLayoutLine(''));
        }
      }

      if (settings.logoLayout != DotMatrixLogoLayout.l2SideBySide ||
          !showLogoOnPage) {
        lines.addAll(pageHeader);
      } else {
        // Pada L2 di plain preview, header teks digeser rata kanan setelah area logo.
        // Di ESC/P generator, L2 Pass Scheduler menata posisi 1/72" persis.
        lines.addAll(pageHeader.skip(math.min(logoLines, pageHeader.length)));
      }

      lines.add(NotaLayoutLine('=' * columns));
      lines.add(NotaLayoutLine(tableHeader, style: NotaLineStyle.bold));
      lines.add(NotaLayoutLine('-' * columns));
      lines.addAll(pageItemBuckets[pIdx]);

      if (isLastPage) {
        lines.addAll(footerLines);
      } else {
        lines.add(NotaLayoutLine('-' * columns));
        final contText =
            '-- bersambung ke halaman ${pageNum + 1}/$totalPages --';
        lines.add(
          NotaLayoutLine(
            _center(contText, columns),
            style: NotaLineStyle.bold,
          ),
        );
      }

      pages.add(
        NotaLayoutPage(
          pageNumber: pageNum,
          totalPages: totalPages,
          lines: lines,
          showLogo: showLogoOnPage && settings.enableLogo && !settings.logoPreprinted,
          logoLinesReserved: showLogoOnPage ? logoLines : 0,
          l2HeaderTextLines: pageHeader,
        ),
      );
    }

    final doc = NotaLayoutDocument(
      docRef: model.noRef,
      pages: pages,
      formLines: formLines,
      warnings: warnings,
      columnWidth: columns,
    );

    // Privacy Guard runtime wajib dijalankan sebelum masuk antrean cetak (FR-09.3)
    if (runPrivacyGuard) {
      final flatLines = <String>[];
      final excluded = <int>{};
      for (final p in pages) {
        for (final l in p.lines) {
          if (l.isFreeTextNote) excluded.add(flatLines.length);
          flatLines.add(l.text);
        }
      }
      NotaPrivacyGuard.assertRenderedLinesSafe(
        flatLines,
        excludedLineIndices: excluded,
      );
    }

    return doc;
  }

  /// Halaman diagnostik **Tes Cetak** sesuai §13 PRD.
  static NotaLayoutDocument buildTestPrint({
    required DotMatrixSettings settings,
    required String printerName,
    required String portName,
    String appVersion = '1.5.0',
  }) {
    final now = DateTime.now();
    final lines = <NotaLayoutLine>[
      NotaLayoutLine(
        _center('*** TES CETAK NOTA - EPSON LX-300+II ***', columns),
        style: NotaLineStyle.bold,
      ),
      NotaLayoutLine(
        _pairLine(
          'Printer : ${NotaPrivacyGuard.sanitizeToAscii(printerName)}',
          'Port : ${NotaPrivacyGuard.sanitizeToAscii(portName)}',
        ),
      ),
      NotaLayoutLine(
        _pairLine(
          'Kertas  : ${settings.effectiveWidthInches}" x ${settings.effectiveHeightInches}" (${settings.formLines} baris)',
          'Rangkap : ${settings.copies}',
        ),
      ),
      NotaLayoutLine(
        _pairLine(
          'Tanggal : ${formatDate(now)} ${formatTime(now)}',
          'Aplikasi v$appVersion',
        ),
      ),
      const NotaLayoutLine(
        '         1         2         3         4         5         6         7         8',
      ),
      const NotaLayoutLine(
        '12345678901234567890123456789012345678901234567890123456789012345678901234567890',
      ),
      NotaLayoutLine('=' * columns),
      const NotaLayoutLine(
        'Draft : ABCDEFGHIJKLMNOPQRSTUVWXYZ abcdefghijklmnopqrstuvwxyz 0123456789',
        style: NotaLineStyle.normal,
      ),
      const NotaLayoutLine(
        'NLQ   : ABCDEFGHIJKLMNOPQRSTUVWXYZ abcdefghijklmnopqrstuvwxyz 0123456789',
        style: NotaLineStyle.nlqRomanBold,
      ),
      const NotaLayoutLine(
        'Rp 1.234.567,89   Bold Text Check',
        style: NotaLineStyle.bold,
      ),
      const NotaLayoutLine(
        'DOUBLE WIDTH TITLE',
        style: NotaLineStyle.doubleWidthBold,
      ),
      const NotaLayoutLine(
        'Condensed: Alamat panjang contoh Jl. Dr. Wahidin Sudirohusodo No. 28 Kota Pasuruan',
        style: NotaLineStyle.condensed,
      ),
      NotaLayoutLine('-' * columns),
      const NotaLayoutLine(
        '|<-- Garis TOF -->                                 Batas kanan kolom 80 -->|',
      ),
      const NotaLayoutLine(
        'Diagnostik: Jika kode aneh tercetak literal, ubah emulasi printer ke ESC/P.',
      ),
    ];

    return NotaLayoutDocument(
      docRef: 'TES-CETAK',
      pages: [
        NotaLayoutPage(
          pageNumber: 1,
          totalPages: 1,
          lines: lines,
          showLogo: settings.enableLogo && !settings.logoPreprinted,
          logoLinesReserved: 4,
          l2HeaderTextLines: const [],
        ),
      ],
      formLines: settings.formLines,
      warnings: const [],
      columnWidth: columns,
    );
  }

  static int _countRemainingLines(
    List<List<NotaLayoutLine>> groups,
    int startIndex,
  ) {
    var total = 0;
    for (var i = startIndex; i < groups.length; i++) {
      total += groups[i].length;
    }
    return total;
  }

  static List<NotaLayoutLine> _buildCompanyAndDocHeader({
    required NotaPrintModel model,
    required DotMatrixSettings settings,
    required int pageNumber,
    required int totalPages,
    required List<String> warnings,
  }) {
    final out = <NotaLayoutLine>[];

    if (model.isReprint) {
      out.add(
        NotaLayoutLine(
          _center(
            '*** SALINAN / CETAK ULANG (Ke-${model.printCount}) ***',
            columns,
          ),
          style: NotaLineStyle.bold,
        ),
      );
    }

    final company = NotaPrivacyGuard.sanitizeToAscii(model.header.companyName);
    final docTitle = totalPages > 1
        ? '${model.docType.title} ($pageNumber/$totalPages)'
        : model.docType.title;
    final addr = NotaPrivacyGuard.sanitizeToAscii(model.header.address);
    final phone = NotaPrivacyGuard.sanitizeToAscii(model.header.phone);
    final npwp = NotaPrivacyGuard.sanitizeToAscii(model.header.npwp);

    // Baris 1: Nama perusahaan (NLQ Roman bold) + judul nota rata kanan
    out.add(
      NotaLayoutLine(
        _pairLine(company, docTitle),
        style: NotaLineStyle.nlqRomanBold,
      ),
    );

    // Baris 2: Alamat (condensed bila > 36 karakter sesuai §8.4) + No. Ref
    final refRight = 'No   : ${NotaPrivacyGuard.sanitizeToAscii(model.noRef)}';
    out.add(
      NotaLayoutLine(
        _pairLine(addr, refRight),
        style: addr.length > 36 ? NotaLineStyle.condensed : NotaLineStyle.normal,
      ),
    );

    // Baris 3: Telp/WA + Tanggal/Jam
    final phoneLeft = phone.isNotEmpty ? 'Telp/WA : $phone' : '';
    final dateRight =
        'Tgl  : ${formatDate(model.dateTime)} ${formatTime(model.dateTime)}';
    out.add(NotaLayoutLine(_pairLine(phoneLeft, dateRight)));

    // Baris 4: NPWP opsional + Kasir
    final npwpLeft = npwp.isNotEmpty ? 'NPWP    : $npwp' : '';
    final kasirRight =
        'Kasir: ${NotaPrivacyGuard.sanitizeToAscii(model.cashier)}';
    out.add(NotaLayoutLine(_pairLine(npwpLeft, kasirRight)));

    // Pelanggan
    final custName = NotaPrivacyGuard.sanitizeToAscii(model.customer.name);
    final custCode = NotaPrivacyGuard.sanitizeToAscii(model.customer.code);
    final custLine = custCode.isNotEmpty
        ? 'Pelanggan : $custName ($custCode)'
        : 'Pelanggan : $custName';
    if (custLine.length > columns) {
      warnings.add('Nama pelanggan terpotong agar tidak melewati kolom 80.');
    }
    out.add(NotaLayoutLine(_fitLeft(custLine, columns)));

    // Info unit / keluhan untuk Nota Servis (tanpa biaya internal)
    if (model.serviceInfo != null) {
      final svc = model.serviceInfo!;
      final details = [
        if (svc.unitLabel.isNotEmpty)
          'Unit: ${NotaPrivacyGuard.sanitizeToAscii(svc.unitLabel)}',
        if (svc.complaint.isNotEmpty)
          'Keluhan: ${NotaPrivacyGuard.sanitizeToAscii(svc.complaint)}',
      ].join(' | ');
      if (details.isNotEmpty) {
        out.add(NotaLayoutLine(_fitLeft(details, columns)));
      }
    }

    return out;
  }

  static String _buildTableHeader({
    required int noW,
    required int codeW,
    required int nameW,
    required int qtyW,
    required int priceW,
    required int discW,
    required int totalW,
    required DotMatrixSettings settings,
  }) {
    final parts = <String>[
      _padLeft('NO', noW),
      if (settings.showCodeColumn) _padRight('KODE', codeW),
      _padRight('NAMA BARANG / JASA', nameW),
      _padLeft('QTY', qtyW),
      _padLeft('HARGA', priceW),
      if (settings.showDiscountColumn) _padLeft('DISKON', discW),
      _padLeft('JUMLAH', totalW),
    ];
    return parts.join(' ');
  }

  static String _formatItemRow({
    required String no,
    required String code,
    required String name,
    required String qty,
    required String price,
    required String disc,
    required String total,
    required int noW,
    required int codeW,
    required int nameW,
    required int qtyW,
    required int priceW,
    required int discW,
    required int totalW,
    required DotMatrixSettings settings,
  }) {
    final parts = <String>[
      _padLeft(no, noW),
      if (settings.showCodeColumn) _padRight(_fitLeft(code, codeW), codeW),
      _padRight(_fitLeft(name, nameW), nameW),
      _padLeft(_fitLeft(qty, qtyW), qtyW),
      _padLeft(_fitLeft(price, priceW), priceW),
      if (settings.showDiscountColumn) _padLeft(_fitLeft(disc, discW), discW),
      _padLeft(_fitLeft(total, totalW), totalW),
    ];
    return parts.join(' ');
  }

  static List<NotaLayoutLine> _buildFooterLines({
    required NotaPrintModel model,
    required DotMatrixSettings settings,
  }) {
    final out = <NotaLayoutLine>[
      NotaLayoutLine('-' * columns),
      NotaLayoutLine(_summaryLine('Subtotal', formatAmount(model.subtotal))),
      NotaLayoutLine(_summaryLine('Diskon', formatAmount(model.discountTotal))),
    ];
    if (model.ppnPercent > 0) {
      out.add(
        NotaLayoutLine(
          _summaryLine(
            'PPN (${model.ppnPercent.toStringAsFixed(0)}%)',
            formatAmount(model.ppnAmount),
          ),
        ),
      );
    }
    if (model.shippingCost > 0) {
      out.add(
        NotaLayoutLine(
          _summaryLine('Biaya Kirim', formatAmount(model.shippingCost)),
        ),
      );
    }
    out.add(
      NotaLayoutLine(
        _summaryLine('TOTAL (Rp)', formatAmount(model.total)),
        style: NotaLineStyle.bold,
      ),
    );

    final terbilangLines = _wrapWords(
      'Terbilang : ${NotaPrivacyGuard.sanitizeToAscii(model.terbilang)}',
      columns,
    );
    for (final l in terbilangLines) {
      out.add(NotaLayoutLine(l));
    }

    final payLine = _pairLine(
      'Bayar     : ${NotaPrivacyGuard.sanitizeToAscii(model.payment.method)} ${formatAmount(model.payment.paidAmount)}',
      model.payment.remainingDue > 0
          ? 'Sisa : ${formatAmount(model.payment.remainingDue)}'
          : 'Kembali : ${formatAmount(model.payment.changeAmount)}',
    );
    out.add(NotaLayoutLine(payLine));
    out.add(NotaLayoutLine('-' * columns));

    if (model.notes.trim().isNotEmpty) {
      for (final raw in model.notes.split('\n')) {
        final safe = NotaPrivacyGuard.sanitizeToAscii(raw.trim());
        if (safe.isEmpty) continue;
        final wrapped = _wrapWords('Catatan : $safe', columns);
        for (final l in wrapped) {
          out.add(NotaLayoutLine(l, isFreeTextNote: true));
        }
      }
    }
    if (model.warranty.trim().isNotEmpty) {
      final safe = NotaPrivacyGuard.sanitizeToAscii(model.warranty.trim());
      out.add(
        NotaLayoutLine(
          _fitLeft('          $safe', columns),
          isFreeTextNote: true,
        ),
      );
    }

    if (settings.showSignature) {
      out.add(const NotaLayoutLine(''));
      out.add(
        NotaLayoutLine(
          '   Penerima,${' ' * 39}Hormat Kami,',
        ),
      );
      out.add(const NotaLayoutLine(''));
      out.add(const NotaLayoutLine(''));
      out.add(
        NotaLayoutLine(
          ' (...............)${' ' * 30}(...............)',
        ),
      );
    }

    return out;
  }

  static String _summaryLine(String label, String amount) {
    const startCol = 44;
    final leftPad = ' ' * startCol;
    final avail = columns - startCol;
    final right = amount;
    final gap = math.max(1, avail - label.length - right.length);
    return '$leftPad$label${' ' * gap}$right';
  }

  static String _pairLine(String left, String right) {
    final safeLeft = left.trimRight();
    final safeRight = right.trimLeft();
    if (safeLeft.length + 1 + safeRight.length <= columns) {
      final gap = columns - safeLeft.length - safeRight.length;
      return '$safeLeft${' ' * gap}$safeRight';
    }
    final maxLeft = math.max(8, columns - safeRight.length - 1);
    return '${_fitLeft(safeLeft, maxLeft)} $safeRight';
  }

  static String _center(String text, int width) {
    if (text.length >= width) return _fitLeft(text, width);
    final padLeft = (width - text.length) ~/ 2;
    return '${' ' * padLeft}$text';
  }

  static String _padLeft(String s, int width) =>
      s.length >= width ? s : s.padLeft(width);

  static String _padRight(String s, int width) =>
      s.length >= width ? s : s.padRight(width);

  static String _fitLeft(String s, int width) {
    if (s.length <= width) return s;
    if (width <= 2) return s.substring(0, width);
    return '${s.substring(0, width - 2)}..';
  }

  static List<String> _wrapWords(String text, int maxWidth) {
    final clean = text.trim();
    if (clean.isEmpty) return const [''];
    if (clean.length <= maxWidth) return [clean];

    final words = clean.split(RegExp(r'\s+'));
    final lines = <String>[];
    final current = StringBuffer();

    for (final w in words) {
      if (w.length > maxWidth) {
        if (current.isNotEmpty) {
          lines.add(current.toString());
          current.clear();
        }
        var pos = 0;
        while (pos < w.length) {
          final end = math.min(pos + maxWidth, w.length);
          lines.add(w.substring(pos, end));
          pos = end;
        }
        continue;
      }

      if (current.isEmpty) {
        current.write(w);
      } else if (current.length + 1 + w.length <= maxWidth) {
        current.write(' $w');
      } else {
        lines.add(current.toString());
        current.clear();
        current.write(w);
      }
    }
    if (current.isNotEmpty) lines.add(current.toString());
    return lines;
  }
}
