import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/platform_info.dart';
import '../providers/reports_provider.dart';

/// Layanan ekspor & cetak laporan servis ke format PDF.
class PdfExportService {
  PdfExportService._();

  static Future<Uint8List> buildReportPdf(
    ServiceReportSummary summary, {
    required bool includeInternalCost,
  }) async {
    final doc = pw.Document();

    final headers = <String>[
      'Kode',
      'Masuk',
      'Customer',
      'Unit',
      'Status',
      'Biaya',
      if (includeInternalCost) 'Modal',
    ];

    final rows = summary.orders.map((o) {
      final status = ServiceStatus.fromCode(o.status);
      final cost = o.finalCost > 0 ? o.finalCost : o.estimatedCost;
      return <String>[
        AppFormatters.formatServiceCodeDisplay(o.serviceCode),
        AppFormatters.dateNumeric(o.receivedAt),
        o.customerName,
        '${o.deviceType} ${o.brandModel}',
        status == ServiceStatus.dibatalkan && o.cancelReason.isNotEmpty
            ? 'Cancel (${o.cancelReason})'
            : status.label,
        AppFormatters.rupiah(cost),
        if (includeInternalCost) AppFormatters.rupiah(o.internalCost),
      ];
    }).toList();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(24),
        build: (context) => [
          pw.Text(
            '${AppConstants.appName} — Laporan Proses Servis',
            style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            'Periode: ${AppFormatters.date(summary.range.start)} s/d ${AppFormatters.date(summary.range.end)}',
            style: const pw.TextStyle(fontSize: 11),
          ),
          pw.SizedBox(height: 12),
          pw.Wrap(
            spacing: 16,
            runSpacing: 6,
            children: [
              pw.Text('Total Servis: ${summary.totalCount}'),
              pw.Text('Aktif: ${summary.activeCount}'),
              pw.Text('Selesai: ${summary.completedCount}'),
              pw.Text('Sudah Diambil: ${summary.pickedUpCount}'),
              pw.Text('Cancel: ${summary.cancelledCount}'),
              pw.Text(
                'Pendapatan: ${AppFormatters.rupiah(summary.totalRevenue)}',
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
              ),
              if (includeInternalCost)
                pw.Text(
                  'Estimasi Laba: ${AppFormatters.rupiah(summary.estimatedProfit)}',
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                ),
            ],
          ),
          pw.SizedBox(height: 14),
          pw.TableHelper.fromTextArray(
            headers: headers,
            data: rows,
            headerStyle: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 9,
              color: PdfColors.white,
            ),
            headerDecoration: const pw.BoxDecoration(
              color: PdfColor.fromInt(0xFF0F4C81),
            ),
            cellStyle: const pw.TextStyle(fontSize: 8.5),
            cellPadding: const pw.EdgeInsets.all(5),
          ),
        ],
      ),
    );

    return doc.save();
  }

  static Future<String?> sharePdf(
    ServiceReportSummary summary, {
    required bool includeInternalCost,
  }) async {
    final bytes = await buildReportPdf(
      summary,
      includeInternalCost: includeInternalCost,
    );
    final fileName =
        'Laporan_Servis_ArthaTechno_${AppFormatters.fileStamp()}.pdf';
    if (PlatformInfo.isWindows) {
      final selectedPath = await FilePicker.platform.saveFile(
        dialogTitle: 'Simpan Laporan PDF',
        fileName: fileName,
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );
      if (selectedPath == null || selectedPath.isEmpty) return null;
      final targetPath = selectedPath.toLowerCase().endsWith('.pdf')
          ? selectedPath
          : '$selectedPath.pdf';
      await File(targetPath).writeAsBytes(bytes, flush: true);
      return targetPath;
    }
    await Printing.sharePdf(
      bytes: bytes,
      filename: fileName,
    );
    return null;
  }
}
