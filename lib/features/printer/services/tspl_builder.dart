import 'dart:convert';
import 'dart:typed_data';

import 'package:intl/intl.dart';

import '../models/printer_models.dart';
import '../models/receipt_data.dart';

/// Builder perintah RAW **TSPL** untuk printer thermal **Kassen DT-369** (203 DPI / 8 dots/mm).
///
/// Mendukung perintah standar: `SIZE`, `GAP`, `DIRECTION`, `CLS`, `TEXT`,
/// `BARCODE` (CODE128), `GAPDETECT` / `AUTODETECT`, dan `PRINT 1,1`.
class TsplBuilder {
  TsplBuilder({this.lineEnding = '\r\n'});

  final String lineEnding;
  final StringBuffer _buffer = StringBuffer();

  /// Menambahkan satu baris perintah mentah TSPL.
  TsplBuilder raw(String command) {
    _buffer
      ..write(command)
      ..write(lineEnding);
    return this;
  }

  /// `SIZE w mm, h mm` (pada Kassen DT-369: maks. area cetak efektif 78 mm).
  TsplBuilder sizeMm(double widthMm, double heightMm) {
    final w = _fmtMm(widthMm.clamp(20.0, PrinterSettings.maxPrintableWidthMm));
    final h = _fmtMm(heightMm.clamp(15.0, 500.0));
    return raw('SIZE $w mm, $h mm');
  }

  /// `GAP gapMm mm, offsetMm mm` (`2, 0` untuk stiker label; `0, 0` untuk struk continuous).
  TsplBuilder gapMm(double gapMm, [double offsetMm = 0]) {
    return raw('GAP ${_fmtMm(gapMm)} mm, ${_fmtMm(offsetMm)} mm');
  }

  /// `DIRECTION 0|1`.
  TsplBuilder direction(int dir) => raw('DIRECTION ${dir == 0 ? 0 : 1}');

  /// `CLS` — bersihkan image buffer sebelum menggambar elemen.
  TsplBuilder cls() => raw('CLS');

  /// `TEXT x,y,"font",rotation,x-mul,y-mul,"content"`.
  TsplBuilder text({
    required int x,
    required int y,
    String font = '2',
    int rotation = 0,
    int xMul = 1,
    int yMul = 1,
    required String content,
  }) {
    final safe = _escape(content);
    return raw('TEXT $x,$y,"$font",$rotation,$xMul,$yMul,"$safe"');
  }

  /// `BARCODE x,y,"128",height,humanReadable,rotation,narrow,wide,"data"`.
  TsplBuilder barcodeCode128({
    required int x,
    required int y,
    required String data,
    int heightDots = 64,
    int humanReadable = 1,
    int rotation = 0,
    int narrow = 2,
    int wide = 2,
  }) {
    final safe = _escape(data);
    return raw(
      'BARCODE $x,$y,"128",$heightDots,$humanReadable,$rotation,$narrow,$wide,"$safe"',
    );
  }

  /// `PRINT sets,copies`.
  TsplBuilder printLabel({int sets = 1, int copies = 1}) =>
      raw('PRINT $sets,$copies');

  /// Perintah kalibrasi sensor gap/media (`GAPDETECT` atau `AUTODETECT`).
  TsplBuilder calibrate({bool useAutoDetect = false}) =>
      raw(useAutoDetect ? 'AUTODETECT' : 'GAPDETECT');

  String buildString() => _buffer.toString();

  Uint8List buildBytes() => Uint8List.fromList(ascii.encode(buildString()));

  /// Menyusun payload TSPL lengkap untuk kalibrasi kertas/label.
  static Uint8List buildCalibration({
    required PrinterSettings settings,
    bool useAutoDetect = false,
  }) {
    final b = TsplBuilder()
      ..sizeMm(settings.effectiveWidthMm, settings.paperHeightMm)
      ..gapMm(settings.effectiveGapMm, settings.effectiveGapOffsetMm)
      ..calibrate(useAutoDetect: useAutoDetect);
    return b.buildBytes();
  }

  /// Menyusun payload TSPL struk uji coba (Test Print).
  static Uint8List buildTestPrint({
    required PrinterSettings settings,
    required String connectionInfo,
  }) {
    final now = DateTime.now();
    final dateStr = DateFormat('dd/MM/yyyy HH:mm').format(now);
    final widthDots = settings.widthDots;
    final cols = _colsForWidthDots(widthDots);
    final dash = '-' * cols;
    const leftX = 16;

    final b = TsplBuilder()
      ..sizeMm(
        settings.effectiveWidthMm,
        settings.sensorMode == MediaSensorMode.gapLabel
            ? settings.paperHeightMm
            : 66,
      )
      ..gapMm(settings.effectiveGapMm, settings.effectiveGapOffsetMm)
      ..direction(settings.direction)
      ..cls();

    var y = 20;
    b.text(x: leftX, y: y, font: '3', content: _center(settings.storeName, cols ~/ 1.3));
    y += 38;
    b.text(x: leftX, y: y, font: '2', content: _center('TES CETAK KASSEN DT-369', cols));
    y += 28;
    b.text(x: leftX, y: y, font: '2', content: dash);
    y += 26;
    b.text(x: leftX, y: y, font: '2', content: 'Tanggal : $dateStr');
    y += 26;
    b.text(x: leftX, y: y, font: '2', content: 'Koneksi : $connectionInfo');
    y += 26;
    b.text(
      x: leftX,
      y: y,
      font: '2',
      content: 'Lebar   : ${_fmtMm(settings.effectiveWidthMm)} mm ($widthDots dots)',
    );
    y += 26;
    b.text(
      x: leftX,
      y: y,
      font: '2',
      content: 'Sensor  : ${settings.sensorMode.label}',
    );
    y += 26;
    b.text(x: leftX, y: y, font: '2', content: dash);
    y += 30;
    b.barcodeCode128(x: 64, y: y, data: 'DT369TEST01', heightDots: 60);
    y += 96;
    b.text(x: leftX, y: y, font: '2', content: _center('STATUS PRINTER: OK', cols));
    b.printLabel(sets: 1, copies: 1);
    return b.buildBytes();
  }

  /// Menyusun payload RAW TSPL Bukti Nota / Struk Kasir 80 mm (area cetak 76–78 mm).
  static Uint8List buildReceipt(
    ReceiptData data, {
    required PrinterSettings settings,
  }) {
    final widthDots = settings.widthDots;
    final cols = _colsForWidthDots(widthDots);
    final dash = '-' * cols;
    final fmtMoney = NumberFormat('#,##0', 'id_ID');
    final dateStr = DateFormat('dd/MM/yyyy HH:mm').format(data.date);
    const leftX = 16;

    // Kumpulkan baris teks agar tinggi kertas continuous presisi (tidak terpotong/boros).
    final lines = <_TsplLine>[];
    lines.add(
      _TsplLine(
        text: _truncate(data.storeName.toUpperCase(), (cols * 0.78).round()),
        font: '3',
        heightDots: 36,
        centered: true,
      ),
    );
    if (data.storeAddress.trim().isNotEmpty) {
      for (final chunk in _wrapText(data.storeAddress.trim(), cols)) {
        lines.add(_TsplLine(text: chunk, centered: true));
      }
    }
    if (data.storePhone.trim().isNotEmpty) {
      lines.add(
        _TsplLine(text: 'Telp / WA: ${data.storePhone.trim()}', centered: true),
      );
    }
    lines.add(_TsplLine(text: dash, heightDots: 24));
    lines.add(_TsplLine(text: _truncate('No. Nota  : ${data.invoiceNumber}', cols)));
    lines.add(_TsplLine(text: _truncate('Tanggal   : $dateStr', cols)));
    lines.add(_TsplLine(text: _truncate('Kasir     : ${data.cashierName}', cols)));
    lines.add(_TsplLine(text: _truncate('Pelanggan : ${data.customerName}', cols)));
    lines.add(_TsplLine(text: dash, heightDots: 24));

    // Header tabel Item | Qty | Subtotal
    lines.add(_TsplLine(text: _tableHeader(cols), font: '2'));
    lines.add(_TsplLine(text: dash, heightDots: 22));

    for (final item in data.items) {
      for (final nameLine in _wrapText(item.name, cols)) {
        lines.add(_TsplLine(text: nameLine));
      }
      final leftPart = '@ Rp ${fmtMoney.format(item.unitPrice)}';
      final qtyPart = '${item.qty}';
      final subPart = 'Rp ${fmtMoney.format(item.subtotal)}';
      lines.add(
        _TsplLine(text: _threeColRow(leftPart, qtyPart, subPart, cols)),
      );
    }

    lines.add(_TsplLine(text: dash, heightDots: 24));
    lines.add(
      _TsplLine(text: _twoColRow('Subtotal', 'Rp ${fmtMoney.format(data.subtotal)}', cols)),
    );
    lines.add(
      _TsplLine(text: _twoColRow('Diskon', 'Rp ${fmtMoney.format(data.discount)}', cols)),
    );
    lines.add(_TsplLine(text: dash, heightDots: 22));
    lines.add(
      _TsplLine(
        text: _twoColRow('TOTAL', 'Rp ${fmtMoney.format(data.total)}', cols),
        font: '2',
        heightDots: 28,
      ),
    );
    lines.add(_TsplLine(text: dash, heightDots: 22));
    lines.add(
      _TsplLine(
        text: _twoColRow(
          'Bayar (${data.paymentMethod})',
          'Rp ${fmtMoney.format(data.paidAmount)}',
          cols,
        ),
      ),
    );
    lines.add(
      _TsplLine(
        text: _twoColRow('Kembalian', 'Rp ${fmtMoney.format(data.changeAmount)}', cols),
      ),
    );

    final footerLines = <String>[];
    for (final rawLine in data.footerNote.split('\n')) {
      final trimmed = rawLine.trim();
      if (trimmed.isEmpty) continue;
      footerLines.addAll(_wrapText(trimmed, cols));
    }

    final textDotsHeight = lines.fold<int>(0, (sum, l) => sum + l.heightDots);
    final barcodeBlockDots = 112; // barcode 64 + human readable + margin
    final footerDots = footerLines.length * 24 + 40;
    final totalHeightDots = 24 + textDotsHeight + barcodeBlockDots + footerDots;
    final computedHeightMm = (totalHeightDots / PrinterSettings.dotsPerMm).ceilToDouble();

    final heightMm = settings.sensorMode == MediaSensorMode.gapLabel
        ? settings.paperHeightMm
        : computedHeightMm.clamp(45.0, 400.0);

    final b = TsplBuilder()
      ..sizeMm(settings.effectiveWidthMm, heightMm)
      ..gapMm(settings.effectiveGapMm, settings.effectiveGapOffsetMm)
      ..direction(settings.direction)
      ..cls();

    var y = 18;
    for (final line in lines) {
      final value = line.centered ? _center(line.text, cols) : line.text;
      b.text(x: leftX, y: y, font: line.font, content: value);
      y += line.heightDots;
    }

    y += 10;
    final barcodeX = ((widthDots - 280) / 2).round().clamp(16, 120);
    b.barcodeCode128(
      x: barcodeX,
      y: y,
      data: data.invoiceNumber,
      heightDots: 64,
      humanReadable: 1,
      narrow: 2,
      wide: 2,
    );
    y += 98;

    b.text(x: leftX, y: y, font: '2', content: dash);
    y += 24;
    for (final f in footerLines) {
      b.text(x: leftX, y: y, font: '2', content: _center(f, cols));
      y += 24;
    }

    b.printLabel(sets: 1, copies: 1);
    return b.buildBytes();
  }

  static int _colsForWidthDots(int widthDots) {
    // Font "2" TSPL selebar ~12 dots per karakter + margin kiri/kanan.
    final usable = widthDots - 32;
    return (usable / 12).floor().clamp(24, 48);
  }

  static String _fmtMm(double value) {
    if (value == value.roundToDouble()) return value.toInt().toString();
    return value.toStringAsFixed(1);
  }

  /// Sanitasi karakter agar aman untuk string TSPL ASCII (`"` -> `'`, hapus newline/non-ASCII).
  static String _escape(String raw) {
    return raw
        .replaceAll('"', "'")
        .replaceAll('\r', ' ')
        .replaceAll('\n', ' ')
        .replaceAll('•', '-')
        .replaceAll('—', '-')
        .replaceAll('–', '-')
        .replaceAll(RegExp(r'[^\x20-\x7E]'), '');
  }

  static String _truncate(String value, int maxLen) {
    final clean = _escape(value);
    if (clean.length <= maxLen) return clean;
    return clean.substring(0, maxLen);
  }

  static String _center(String text, int cols) {
    final clean = _escape(text);
    if (clean.length >= cols) return clean.substring(0, cols);
    final pad = ((cols - clean.length) / 2).floor();
    return '${' ' * pad}$clean';
  }

  static String _twoColRow(String left, String right, int cols) {
    final l = _escape(left);
    final r = _escape(right);
    final space = cols - l.length - r.length;
    if (space >= 1) return '$l${' ' * space}$r';
    final maxL = (cols - r.length - 1).clamp(4, cols);
    return '${l.substring(0, maxL)} $r';
  }

  static String _threeColRow(
    String left,
    String qty,
    String right,
    int cols,
  ) {
    final r = _escape(right).padLeft(13);
    final q = _escape(qty).padLeft(4);
    final availL = (cols - r.length - q.length - 2).clamp(6, cols);
    final l = _escape(left);
    final lPadded =
        l.length > availL ? l.substring(0, availL) : l.padRight(availL);
    return '$lPadded $q $r';
  }

  static String _tableHeader(int cols) {
    const right = 'Subtotal';
    const qty = 'Qty';
    final rCol = right.padLeft(13);
    final qCol = qty.padLeft(4);
    final availL = (cols - rCol.length - qCol.length - 2).clamp(4, cols);
    return '${'Item'.padRight(availL)} $qCol $rCol';
  }

  static List<String> _wrapText(String input, int cols) {
    final words = _escape(input).split(RegExp(r'\s+'));
    final lines = <String>[];
    var current = '';
    for (final w in words) {
      if (w.isEmpty) continue;
      if (current.isEmpty) {
        current = w.length <= cols ? w : w.substring(0, cols);
      } else if (current.length + 1 + w.length <= cols) {
        current = '$current $w';
      } else {
        lines.add(current);
        current = w.length <= cols ? w : w.substring(0, cols);
      }
    }
    if (current.isNotEmpty) lines.add(current);
    return lines.isEmpty ? [''] : lines;
  }
}

class _TsplLine {
  const _TsplLine({
    required this.text,
    this.font = '2',
    this.heightDots = 24,
    this.centered = false,
  });

  final String text;
  final String font;
  final int heightDots;
  final bool centered;
}
