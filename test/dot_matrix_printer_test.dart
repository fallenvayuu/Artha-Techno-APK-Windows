import 'dart:io';
import 'dart:typed_data';

import 'package:cv_artha_techno_stok/core/database/app_database.dart';
import 'package:cv_artha_techno_stok/features/dot_matrix/models/dot_matrix_models.dart';
import 'package:cv_artha_techno_stok/features/dot_matrix/models/nota_print_model.dart';
import 'package:cv_artha_techno_stok/features/dot_matrix/services/dot_matrix_printer_service.dart';
import 'package:cv_artha_techno_stok/features/dot_matrix/services/escp_generator.dart';
import 'package:cv_artha_techno_stok/features/dot_matrix/services/escp_logo_encoder.dart';
import 'package:cv_artha_techno_stok/features/dot_matrix/services/nota_layout_engine.dart';
import 'package:cv_artha_techno_stok/features/dot_matrix/services/nota_privacy_guard.dart';
import 'package:cv_artha_techno_stok/features/dot_matrix/services/terbilang_id.dart';
import 'package:cv_artha_techno_stok/features/printer/models/printer_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

void main() {
  group('TerbilangId', () {
    test('converts common Rupiah amounts accurately', () {
      expect(TerbilangId.rupiah(0), 'Nol rupiah');
      expect(
        TerbilangId.rupiah(445000),
        'Empat ratus empat puluh lima ribu rupiah',
      );
      expect(
        TerbilangId.rupiah(645000),
        'Enam ratus empat puluh lima ribu rupiah',
      );
      expect(
        TerbilangId.rupiah(1234567),
        'Satu juta dua ratus tiga puluh empat ribu lima ratus enam puluh tujuh rupiah',
      );
    });
  });

  group('NotaPrintModel & Layout Engine (80 kolom)', () {
    test('matches PRD reference total 250.000 + 225.000 + 170.000 = 645.000', () {
      const settings = DotMatrixSettings(
        companyPhone: '0812-3456-7890',
        enableLogo: false,
      );
      final model = NotaPrintModel.sampleReference(settings: settings);
      expect(model.subtotal, 645000);
      expect(model.total, 645000);

      final doc = NotaLayoutEngine.buildNota(model, settings: settings);
      expect(doc.pages.length, 1);
      final text = doc.toPlainText();
      expect(text, contains('645.000'));
      expect(text, contains('Enam ratus empat puluh lima ribu rupiah'));
      expect(text, contains('PJT-241226001'));

      for (final line in doc.allTextLines) {
        expect(
          line.length,
          lessThanOrEqualTo(80),
          reason: 'Baris melewati kolom 80: "$line" (${line.length})',
        );
      }
    });

    test('multi-page continuation splits 20 items cleanly with TOTAL only on last page', () {
      const settings = DotMatrixSettings(
        paperProfile: DotMatrixPaperProfile.p2Half, // 33 lines
        enableLogo: false,
      );
      final items = List.generate(
        20,
        (i) => NotaItem(
          no: i + 1,
          code: 'BRG-${(i + 1).toString().padLeft(4, '0')}',
          name: 'Sparepart Komputer Item Panjang Ke-${i + 1}',
          qty: 1,
          unitPrice: 10000,
        ),
      );
      final model = NotaPrintModel(
        header: const NotaHeader(
          companyName: 'ARTHA TECHNO, CV',
          address: 'Jl. Dr. Wahidin Sudirohusodo No. 28',
        ),
        docType: NotaDocType.penjualan,
        noRef: 'PJT-010127001',
        dateTime: DateTime(2027, 1, 1, 9, 0),
        cashier: 'DEWI',
        printCount: 1,
        customer: const NotaCustomer(name: 'TOKO MAJU'),
        items: items,
        payment: const NotaPayment(
          method: 'TUNAI',
          paidAmount: 200000,
          changeAmount: 0,
        ),
      );

      final doc = NotaLayoutEngine.buildNota(model, settings: settings);
      expect(doc.pages.length, greaterThanOrEqualTo(2));
      expect(doc.pages.first.lines.any((l) => l.text.contains('bersambung ke halaman 2/')), isTrue);
      expect(doc.pages.first.lines.any((l) => l.text.contains('TOTAL (Rp)')), isFalse);
      expect(doc.pages.last.lines.any((l) => l.text.contains('TOTAL (Rp)')), isTrue);
      expect(doc.pages.last.lines.any((l) => l.text.contains('200.000')), isTrue);

      final bytes = EscpGenerator.buildBytes(document: doc, settings: settings);
      // Should contain FF (0x0C) separating pages
      expect(bytes.where((b) => b == 0x0C).length, greaterThanOrEqualTo(doc.pages.length));
    });

    test('reprint marks SALINAN / CETAK ULANG (BR-03)', () {
      const settings = DotMatrixSettings(enableLogo: false);
      final model = NotaPrintModel.sampleReference(
        settings: settings,
        printCount: 3,
      );
      final doc = NotaLayoutEngine.buildNota(model, settings: settings);
      expect(doc.toPlainText(), contains('SALINAN / CETAK ULANG (Ke-3)'));
    });

    test('column toggles always preserve 80-column header width', () {
      const settings = DotMatrixSettings(
        showCodeColumn: false,
        showDiscountColumn: false,
        enableLogo: false,
      );
      final doc = NotaLayoutEngine.buildNota(
        NotaPrintModel.sampleReference(settings: settings),
        settings: settings,
      );
      final headerRow = doc.allTextLines.firstWhere((l) => l.contains('NAMA BARANG / JASA'));
      expect(headerRow.length, 80);
    });
  });

  group('Privacy Guard (BR-01, BR-02, FR-09)', () {
    test('rejects forbidden template variables and words', () {
      expect(NotaPrivacyGuard.findViolationsInTemplate('Total {HPP}'), isNotEmpty);
      expect(NotaPrivacyGuard.findViolationsInTemplate('Nilai {LABA}'), isNotEmpty);
      expect(NotaPrivacyGuard.findViolationsInTemplate('Margin 20%'), isNotEmpty);
      expect(NotaPrivacyGuard.findViolationsInTemplate('Harga Beli: 100'), isNotEmpty);
      expect(NotaPrivacyGuard.findViolationsInTemplate('Modal: 50000'), isNotEmpty);
      expect(NotaPrivacyGuard.findViolationsInTemplate('Terima kasih {PELANGGAN}'), isEmpty);
    });

    test('blocks runtime nota containing forbidden word', () {
      expect(
        () => NotaPrivacyGuard.assertRenderedLinesSafe(
          const ['NO NAMA BARANG', '1 HPP Jual 50.000'],
        ),
        throwsA(isA<NotaPrivacyViolationException>()),
      );
    });

    test('sentinel HPP 7.777.777 NEVER leaks from ServiceOrder or ArchiveService', () {
      final now = DateTime(2027, 1, 1, 10, 0);
      final order = ServiceOrder(
        id: 1,
        syncUuid: 'u1',
        serviceCode: 'LPTP-001',
        customerName: 'Bapak Andi',
        customerPhone: '08123456789',
        deviceType: 'Laptop',
        brandModel: 'Acer Aspire',
        serialNumber: 'SN123',
        accessories: 'Charger',
        physicalCondition: 'Baik',
        complaint: 'Ganti SSD',
        diagnosis: 'SSD lemah',
        repairAction: 'Pasang SSD 512GB',
        estimatedCost: 650000,
        finalCost: 650000,
        internalCost: 7777777, // SENTINEL HPP
        status: 'selesai',
        cancelReason: '',
        cancelNote: '',
        receivedAt: now,
        createdAt: now,
        updatedAt: now,
        technicianName: 'Teknisi',
        receivedByName: 'Admin',
        pickedUpBy: '',
        paymentMethod: 'Tunai',
        notes: 'Modal supplier 7.777.777',
      );
      const settings = DotMatrixSettings(enableLogo: false);
      final model = NotaPrintModel.fromServiceOrder(
        order,
        settings: settings,
        cashier: 'DEWI',
      );
      final doc = NotaLayoutEngine.buildNota(model, settings: settings);
      final rawText = doc.toPlainText();
      expect(rawText, isNot(contains('7.777.777')));
      expect(rawText, isNot(contains('7777777')));
      expect(rawText, isNot(contains('HPP')));
      expect(rawText, isNot(contains('Modal')));
      expect(rawText, isNot(contains('Laba')));

      // ArchiveService sentinel test
      final arch = ArchiveService(
        id: 1,
        serviceCode: 'SRV-241226001',
        serviceDate: now,
        returnDate: now,
        customerCode: 'PL-01',
        customerName: 'Ibu Siti',
        customerPhone: '08123',
        customerAddress: 'Pasuruan',
        brand: 'ASUS',
        modelType: 'A416',
        serialOrImei: '',
        accessories: '',
        complaints: 'Mati total',
        rawStatus: 'SELESAI DI SERVIS',
        statusCode: 'selesai',
        operatorName: 'DEWI',
        technicianName: 'BUDI',
        paymentMethod: 'TUNAI',
        serviceFee: 200000,
        sparePartFee: 100000,
        discount: 0,
        totalAmount: 300000,
        totalHpp: 7777777, // SENTINEL HPP
        totalProfit: 5555555, // SENTINEL LABA
        importedAt: now,
      );
      final archItems = [
        ArchiveServiceItem(
          id: 1,
          serviceCode: 'SRV-241226001',
          itemCode: 'BRG-01',
          itemName: 'IC Power',
          kind: 'BARANG',
          location: 'TOKO',
          qty: 1,
          unitPrice: 100000,
          amount: 100000,
          hpp: 7777777,
          profit: 5555555,
          importedAt: now,
        ),
      ];
      final archModel = NotaPrintModel.fromArchiveService(
        arch,
        archItems,
        settings: settings,
        cashier: 'DEWI',
      );
      final archText =
          NotaLayoutEngine.buildNota(archModel, settings: settings).toPlainText();
      expect(archText, isNot(contains('7.777.777')));
      expect(archText, isNot(contains('5.555.555')));
    });
  });

  group('ESC/P Logo Encoder & Generator', () {
    Uint8List makeSamplePng({int width = 200, int height = 100}) {
      final image = img.Image(width: width, height: height);
      img.fill(image, color: img.ColorRgb8(255, 255, 255));
      img.fillRect(
        image,
        x1: 20,
        y1: 20,
        x2: 180,
        y2: 80,
        color: img.ColorRgb8(0, 0, 0),
      );
      return Uint8List.fromList(img.encodePng(image));
    }

    test('default 40x17mm m=1 encodes to 189x48 dots (6 strips, 1134 bytes)', () {
      EscpLogoEncoder.clearCache();
      final png = makeSamplePng();
      const settings = DotMatrixSettings(
        logoWidthMm: 40,
        logoHeightMm: 17,
        logoQuality: DotMatrixLogoQuality.normal120,
      );
      final encoded = EscpLogoEncoder.encode(png, settings);
      expect(encoded.widthDots, 189);
      expect(encoded.heightDots, 48);
      expect(encoded.stripCount, 6);
      expect(encoded.totalRawBytes, 1134);
      expect(encoded.previewPngBytes, isNotEmpty);

      // First strip command header: ESC * 1 0xBD 0x00
      final cmd0 = encoded.stripCommand(0);
      expect(cmd0.sublist(0, 5), [0x1B, 0x2A, 0x01, 0xBD, 0x00]);
    });

    test('m=2 and m=3 enforce adjacent-dot filter (no consecutive horizontal dots)', () {
      EscpLogoEncoder.clearCache();
      final png = makeSamplePng();
      for (final q in [
        DotMatrixLogoQuality.highSpeed120,
        DotMatrixLogoQuality.fine240,
      ]) {
        final encoded = EscpLogoEncoder.encode(
          png,
          DotMatrixSettings(logoQuality: q),
        );
        for (final strip in encoded.strips) {
          for (var x = 1; x < strip.length; x++) {
            expect(
              strip[x] & strip[x - 1],
              0,
              reason: 'Found adjacent horizontal dots in mode ${q.escpMode} at x=$x',
            );
          }
        }
      }
    });

    test('auto-inverts real CV Artha Techno white transparent logo for paper', () {
      final file = File(r'D:\Artha Techno APK\assets\images\logo_artha_techno.png');
      if (!file.existsSync()) return;
      EscpLogoEncoder.clearCache();
      final bytes = file.readAsBytesSync();
      const settings = DotMatrixSettings(invertLightLogo: true);
      final encoded = EscpLogoEncoder.encode(bytes, settings);
      expect(encoded.autoInverted, isTrue);
      expect(encoded.blackDensityPercent, greaterThan(5.0));
      expect(encoded.blackDensityPercent, lessThan(60.0));
    });

    test('ribbon saver caps density <= 50% and ESC/P stream uses chunking + double-strike', () {
      EscpLogoEncoder.clearCache();
      final png = makeSamplePng();
      const settings = DotMatrixSettings(
        logoQuality: DotMatrixLogoQuality.ribbonSaver,
        copies: 3,
      );
      final encoded = EscpLogoEncoder.encode(png, settings);
      expect(encoded.blackDensityPercent, lessThanOrEqualTo(50.0));

      final doc = NotaLayoutEngine.buildNota(
        NotaPrintModel.sampleReference(settings: settings),
        settings: settings,
      );
      final stream = EscpGenerator.buildBytes(
        document: doc,
        settings: settings,
        logo: encoded,
      );
      // Starts with ESC @
      expect(stream.sublist(0, 2), [0x1B, 0x40]);
      // Contains ESC U 1, ESC 3 24, ESC *, ESC G (double-strike for 3 copies), FF
      final textHex = stream.toList();
      bool hasSeq(List<int> seq) {
        for (var i = 0; i <= textHex.length - seq.length; i++) {
          var match = true;
          for (var j = 0; j < seq.length; j++) {
            if (textHex[i + j] != seq[j]) {
              match = false;
              break;
            }
          }
          if (match) return true;
        }
        return false;
      }

      expect(hasSeq([0x1B, 0x55, 0x01]), isTrue);
      expect(hasSeq([0x1B, 0x33, 24]), isTrue);
      expect(hasSeq([0x1B, 0x2A, 0x01]), isTrue);
      expect(hasSeq([0x1B, 0x47]), isTrue);
      expect(textHex.contains(0x0C), isTrue);

      final chunks = EscpGenerator.splitChunks(stream, maxChunkSize: 4096);
      for (final c in chunks) {
        expect(c.length, lessThanOrEqualTo(4096));
      }

      // Mode C Text-Only contains zero ESC bytes
      const textOnlySettings = DotMatrixSettings(
        engineMode: DotMatrixEngineMode.textOnly,
        enableLogo: false,
      );
      final textBytes = EscpGenerator.buildBytes(
        document: NotaLayoutEngine.buildNota(
          NotaPrintModel.sampleReference(settings: textOnlySettings),
          settings: textOnlySettings,
        ),
        settings: textOnlySettings,
      );
      expect(textBytes.contains(0x1B), isFalse);
    });

    test('Epson prefix auto-match resolves (Copy 1)', () {
      const printers = [
        UsbPrinterInfo(
          name: 'EPSON LX-300+II ESC/P (Copy 1)',
          portName: 'USB002',
          driverName: 'EPSON LX-300+II ESC/P',
          statusFlags: 0,
          attributes: 0,
        ),
      ];
      final matched = DotMatrixPrinterService.resolveEpsonPrinter(
        'EPSON LX-300+II ESC/P',
        printers,
      );
      expect(matched, isNotNull);
      expect(matched!.name, 'EPSON LX-300+II ESC/P (Copy 1)');
    });
  });
}
