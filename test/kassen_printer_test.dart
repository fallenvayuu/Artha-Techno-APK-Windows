import 'dart:convert';

import 'package:cv_artha_techno_stok/features/printer/models/printer_models.dart';
import 'package:cv_artha_techno_stok/features/printer/models/receipt_data.dart';
import 'package:cv_artha_techno_stok/features/printer/services/kassen_printer_service.dart';
import 'package:cv_artha_techno_stok/features/printer/services/tspl_builder.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PrinterSettings & ReceiptData', () {
    test('konversi ukuran mm ke dots pada 203 DPI (1 mm = 8 dots)', () {
      expect(PrinterSettings.mmToDots(78), 624);
      expect(PrinterSettings.mmToDots(50), 400);
      expect(PrinterSettings.mmToDots(30), 240);

      const s = PrinterSettings(paperWidthMm: 80);
      expect(s.effectiveWidthMm, 78.0); // dibatasi area cetak efektif 78 mm
      expect(s.widthDots, 624);
    });

    test('perhitungan subtotal, diskon, total, dan kembalian + round-trip JSON',
        () {
      final receipt = ReceiptData(
        storeName: 'CV ARTHA TECHNO',
        storeAddress: 'Jl. Merdeka No. 1',
        storePhone: '08123456789',
        invoiceNumber: 'INV-2026122601',
        date: DateTime(2026, 12, 26, 19, 30),
        cashierName: 'Admin Toko',
        customerName: 'Budi',
        items: const [
          ReceiptItem(name: 'Kopi Susu', qty: 2, unitPrice: 18000),
          ReceiptItem(name: 'Roti Bakar', qty: 1, unitPrice: 14000),
        ],
        discount: 5000,
        paidAmount: 50000,
        paymentMethod: 'QRIS',
      );

      expect(receipt.subtotal, 50000);
      expect(receipt.total, 45000);
      expect(receipt.changeAmount, 5000);

      final roundTrip = ReceiptData.fromJson(receipt.toJson());
      expect(roundTrip.invoiceNumber, receipt.invoiceNumber);
      expect(roundTrip.items.length, 2);
      expect(roundTrip.total, 45000);
      expect(roundTrip.paymentMethod, 'QRIS');
    });
  });

  group('TsplBuilder', () {
    test('menyusun perintah TSPL struk lengkap termasuk BARCODE 128', () {
      const settings = PrinterSettings(
        paperWidthMm: 78,
        paperHeightMm: 100,
        sensorMode: MediaSensorMode.gapLabel,
        gapMm: 2,
        gapOffsetMm: 0,
      );
      final receipt = ReceiptData.sample(settings: settings);
      final raw = ascii.decode(
        TsplBuilder.buildReceipt(receipt, settings: settings),
      );

      expect(raw, contains('SIZE 78 mm, 100 mm\r\n'));
      expect(raw, contains('GAP 2 mm, 0 mm\r\n'));
      expect(raw, contains('DIRECTION 1\r\n'));
      expect(raw, contains('CLS\r\n'));
      expect(raw, contains('TEXT '));
      expect(raw, contains('BARCODE '));
      expect(raw, contains('"128"'));
      expect(raw, contains(receipt.invoiceNumber));
      expect(raw, contains('PRINT 1,1\r\n'));
    });

    test('mode Continuous memakai GAP 0 mm, 0 mm', () {
      const settings = PrinterSettings(
        paperWidthMm: 78,
        sensorMode: MediaSensorMode.continuous,
      );
      final receipt = ReceiptData.sample(settings: settings);
      final raw = ascii.decode(
        TsplBuilder.buildReceipt(receipt, settings: settings),
      );
      expect(raw, contains('GAP 0 mm, 0 mm\r\n'));
    });

    test('kalibrasi mengirim GAPDETECT atau AUTODETECT', () {
      const settings = PrinterSettings(sensorMode: MediaSensorMode.gapLabel);
      final gapCmd = ascii.decode(
        TsplBuilder.buildCalibration(settings: settings, useAutoDetect: false),
      );
      final autoCmd = ascii.decode(
        TsplBuilder.buildCalibration(settings: settings, useAutoDetect: true),
      );

      expect(gapCmd, contains('GAPDETECT\r\n'));
      expect(autoCmd, contains('AUTODETECT\r\n'));
    });
  });

  group('KassenPrinterService', () {
    test('prefix matching menemukan Kassen DT-369 (Copy 1)', () {
      const printers = [
        UsbPrinterInfo(
          name: 'Microsoft Print to PDF',
          portName: 'PORTPROMPT:',
          driverName: 'Microsoft Print To PDF',
          statusFlags: 0,
          attributes: 0,
        ),
        UsbPrinterInfo(
          name: 'Kassen DT-369 (Copy 1)',
          portName: 'USB002',
          driverName: 'Kassen DT-369',
          statusFlags: 0,
          attributes: 0,
        ),
      ];

      final matched = KassenPrinterService.resolveUsbPrinter(
        'Kassen DT-369',
        printers,
        prefixMatch: true,
      );
      expect(matched, isNotNull);
      expect(matched!.name, 'Kassen DT-369 (Copy 1)');
      expect(matched.isUsbPort, isTrue);
      expect(matched.isReady, isTrue);
    });

    test('generateReceiptPdf menghasilkan PDF valid ukuran roll 80 mm', () async {
      final service = KassenPrinterService();
      addTearDown(service.dispose);
      final pdfBytes = await service.generateReceiptPdf(
        ReceiptData.sample(settings: const PrinterSettings()),
      );

      expect(pdfBytes.length, greaterThan(1000));
      final header = ascii.decode(pdfBytes.sublist(0, 5));
      expect(header, '%PDF-');
    });
  });
}
