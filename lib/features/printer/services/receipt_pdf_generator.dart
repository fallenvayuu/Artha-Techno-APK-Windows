import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/receipt_data.dart';

/// Generator file PDF **Bukti Nota / Struk Kasir** ukuran roll thermal **80 mm**
/// sesuai template cetak Kassen DT-369 (termasuk barcode `CODE128`).
class ReceiptPdfGenerator {
  ReceiptPdfGenerator._();

  static Future<Uint8List> generate(ReceiptData data) async {
    final doc = pw.Document();
    final fmtMoney = NumberFormat('#,##0', 'id_ID');
    final dateStr = DateFormat('dd/MM/yyyy HH:mm').format(data.date);

    // Hitung tinggi roll dinamis agar tidak menyisakan ruang kosong berlebih.
    final baseHeightMm = 112.0;
    final itemsHeightMm = data.items.length * 14.0;
    final addressLines = (data.storeAddress.length / 32).ceil().clamp(1, 4);
    final footerLines = data.footerNote.split('\n').length.clamp(1, 5);
    final pageHeightMm =
        (baseHeightMm + itemsHeightMm + (addressLines * 4) + (footerLines * 4))
            .clamp(120.0, 420.0);

    final rollFormat = PdfPageFormat(
      80 * PdfPageFormat.mm,
      pageHeightMm * PdfPageFormat.mm,
      marginAll: 4.5 * PdfPageFormat.mm,
    );

    String rp(num v) => 'Rp ${fmtMoney.format(v)}';

    pw.Widget dashedDivider() {
      return pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 5),
        child: pw.LayoutBuilder(
          builder: (context, constraints) {
            final dashCount = (constraints!.maxWidth / 4.2).floor().clamp(12, 80);
            return pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: List.generate(
                dashCount,
                (_) => pw.Container(
                  width: 2.4,
                  height: 0.7,
                  color: PdfColors.grey700,
                ),
              ),
            );
          },
        ),
      );
    }

    pw.Widget metaRow(String label, String value) {
      return pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 1.5),
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.SizedBox(
              width: 56,
              child: pw.Text(label, style: const pw.TextStyle(fontSize: 8.2)),
            ),
            pw.Text(': ', style: const pw.TextStyle(fontSize: 8.2)),
            pw.Expanded(
              child: pw.Text(value, style: const pw.TextStyle(fontSize: 8.2)),
            ),
          ],
        ),
      );
    }

    pw.Widget summaryRow(
      String label,
      String value, {
      bool bold = false,
      double fontSize = 8.5,
    }) {
      final style = pw.TextStyle(
        fontSize: fontSize,
        fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
      );
      return pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 2),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(label, style: style),
            pw.Text(value, style: style),
          ],
        ),
      );
    }

    doc.addPage(
      pw.Page(
        pageFormat: rollFormat,
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              // Header toko
              pw.Text(
                data.storeName.toUpperCase(),
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(
                  fontSize: 12.5,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              if (data.storeAddress.trim().isNotEmpty) ...[
                pw.SizedBox(height: 2),
                pw.Text(
                  data.storeAddress.trim(),
                  textAlign: pw.TextAlign.center,
                  style: const pw.TextStyle(fontSize: 7.8),
                ),
              ],
              if (data.storePhone.trim().isNotEmpty) ...[
                pw.SizedBox(height: 1),
                pw.Text(
                  'Telp / WA: ${data.storePhone.trim()}',
                  textAlign: pw.TextAlign.center,
                  style: const pw.TextStyle(fontSize: 7.8),
                ),
              ],

              dashedDivider(),

              // Metadata nota
              metaRow('No. Nota', data.invoiceNumber),
              metaRow('Tanggal', dateStr),
              metaRow('Kasir', data.cashierName),
              metaRow('Pelanggan', data.customerName),

              dashedDivider(),

              // Header kolom item
              pw.Row(
                children: [
                  pw.Expanded(
                    child: pw.Text(
                      'Item',
                      style: pw.TextStyle(
                        fontSize: 8.2,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ),
                  pw.SizedBox(
                    width: 24,
                    child: pw.Text(
                      'Qty',
                      textAlign: pw.TextAlign.center,
                      style: pw.TextStyle(
                        fontSize: 8.2,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ),
                  pw.SizedBox(
                    width: 62,
                    child: pw.Text(
                      'Subtotal',
                      textAlign: pw.TextAlign.right,
                      style: pw.TextStyle(
                        fontSize: 8.2,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 2),
              pw.Container(height: 0.6, color: PdfColors.grey700),
              pw.SizedBox(height: 4),

              // Daftar item
              for (final item in data.items) ...[
                pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Expanded(
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            item.name,
                            style: const pw.TextStyle(fontSize: 8.2),
                          ),
                          pw.Text(
                            '@ ${rp(item.unitPrice)}',
                            style: const pw.TextStyle(
                              fontSize: 7.3,
                              color: PdfColors.grey700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    pw.SizedBox(
                      width: 24,
                      child: pw.Text(
                        '${item.qty}',
                        textAlign: pw.TextAlign.center,
                        style: const pw.TextStyle(fontSize: 8.2),
                      ),
                    ),
                    pw.SizedBox(
                      width: 62,
                      child: pw.Text(
                        rp(item.subtotal),
                        textAlign: pw.TextAlign.right,
                        style: const pw.TextStyle(fontSize: 8.2),
                      ),
                    ),
                  ],
                ),
                pw.SizedBox(height: 4),
              ],

              dashedDivider(),

              // Ringkasan biaya
              summaryRow('Subtotal', rp(data.subtotal)),
              summaryRow('Diskon', rp(data.discount)),
              pw.Padding(
                padding: const pw.EdgeInsets.symmetric(vertical: 3),
                child: pw.Container(height: 0.9, color: PdfColors.black),
              ),
              summaryRow('TOTAL', rp(data.total), bold: true, fontSize: 10),
              pw.Padding(
                padding: const pw.EdgeInsets.symmetric(vertical: 3),
                child: pw.Container(height: 0.6, color: PdfColors.grey700),
              ),
              summaryRow('Bayar (${data.paymentMethod})', rp(data.paidAmount)),
              summaryRow('Kembalian', rp(data.changeAmount)),

              pw.SizedBox(height: 10),

              // Barcode CODE128
              pw.Center(
                child: pw.BarcodeWidget(
                  barcode: pw.Barcode.code128(),
                  data: data.invoiceNumber.trim().isEmpty
                      ? 'INV-000000'
                      : data.invoiceNumber.trim(),
                  width: 56 * PdfPageFormat.mm,
                  height: 14 * PdfPageFormat.mm,
                  drawText: false,
                ),
              ),
              pw.SizedBox(height: 3),
              pw.Text(
                data.invoiceNumber,
                textAlign: pw.TextAlign.center,
                style: const pw.TextStyle(fontSize: 8),
              ),

              dashedDivider(),

              // Footer
              pw.Text(
                data.footerNote,
                textAlign: pw.TextAlign.center,
                style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey800),
              ),
            ],
          );
        },
      ),
    );

    return doc.save();
  }
}
