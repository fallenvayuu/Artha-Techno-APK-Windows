import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:printing/printing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../../../core/utils/platform_info.dart';
import '../models/printer_models.dart';
import '../models/receipt_data.dart';
import 'receipt_pdf_generator.dart';
import 'tspl_builder.dart';
import 'win32_raw_transport.dart';

/// Layanan cetak thermal **Kassen DT-369** (USB Spooler & Bluetooth Virtual COM)
/// untuk aplikasi Windows (`.exe`) dengan dukungan:
/// - **Silent Printing** (tanpa dialog print Windows & tanpa jendela CMD)
/// - **Antrean Asinkron (FIFO Queue)** agar UI kasir tidak macet saat handshake Bluetooth
/// - **Prefix matching** nama printer USB (`Kassen DT-369 (Copy 1)` tetap cocok)
/// - **Auto-Fallback** (coba USB dulu; jika gagal/offline otomatis pindah Bluetooth `< 3 detik`)
/// - **Retry 1×** + `try-finally` & `dispose()` untuk `Access Denied` / timeout COM Port
/// - **Riwayat Gagal Cetak** persisten untuk fitur **Cetak Ulang (Reprint)**
/// - **Generator PDF 80 mm** (`generateReceiptPdf`) untuk arsip/berbagi digital
class KassenPrinterService {
  KassenPrinterService({Win32RawTransport? transport})
      : _transport = transport ?? Win32RawTransport.instance;

  static const String _prefSettings = 'kassen_printer_settings_v1';
  static const String _prefFailedHistory = 'kassen_failed_print_history_v1';
  static const int _maxFailedRecords = 100;
  static const _uuid = Uuid();

  final Win32RawTransport _transport;

  Future<void> _queueTail = Future<void>.value();
  int _pendingJobs = 0;
  final ValueNotifier<int> pendingJobsCount = ValueNotifier<int>(0);
  bool _disposed = false;

  int get pendingJobs => _pendingJobs;

  /// Muat pengaturan printer dari `SharedPreferences`.
  Future<PrinterSettings> loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefSettings);
      if (raw == null || raw.isEmpty) return const PrinterSettings();
      final map = jsonDecode(raw);
      if (map is! Map) return const PrinterSettings();
      return PrinterSettings.fromJson(Map<String, dynamic>.from(map));
    } catch (_) {
      return const PrinterSettings();
    }
  }

  /// Simpan pengaturan printer ke `SharedPreferences`.
  Future<void> saveSettings(PrinterSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefSettings, jsonEncode(settings.toJson()));
  }

  /// Daftar printer Windows via Win32 `EnumPrintersW` (memprioritaskan USB/Kassen).
  Future<List<UsbPrinterInfo>> listUsbPrinters() async {
    if (!PlatformInfo.isWindowsRuntime) return const [];
    return _transport.enumPrinters();
  }

  /// Daftar Outgoing Virtual COM Port aktif di Windows (memprioritaskan Bluetooth SPP).
  Future<List<ComPortInfo>> listBluetoothComPorts() async {
    if (!PlatformInfo.isWindowsRuntime) return const [];
    return _transport.listActiveComPorts();
  }

  /// Mencocokkan nama printer USB secara eksak dulu, lalu prefix matching
  /// (mis. `Kassen DT-369` cocok dengan `Kassen DT-369 (Copy 1)`).
  static UsbPrinterInfo? resolveUsbPrinter(
    String preferredName,
    List<UsbPrinterInfo> printers, {
    bool prefixMatch = true,
  }) {
    final target = preferredName.trim().toLowerCase();
    if (printers.isEmpty) return null;

    if (target.isNotEmpty) {
      // 1. Cocok persis (case-insensitive)
      for (final p in printers) {
        if (p.name.trim().toLowerCase() == target) return p;
      }
      // 2. Prefix matching (mis. pindah colokan USB -> "Kassen DT-369 (Copy 1)")
      if (prefixMatch) {
        final basePrefix = _stripCopySuffix(target);
        for (final p in printers) {
          final lower = p.name.trim().toLowerCase();
          if (lower.startsWith(target) || lower.startsWith(basePrefix)) {
            return p;
          }
        }
      }
    }

    // 3. Fallback: Kassen USB printer pertama bila ada
    for (final p in printers) {
      if (p.isLikelyKassen && p.isUsbPort) return p;
    }
    return null;
  }

  static String _stripCopySuffix(String name) {
    return name
        .replaceAll(RegExp(r'\s*\(copy\s*\d+\)\s*$', caseSensitive: false), '')
        .trim();
  }

  /// Memasukkan job ke antrean FIFO asinkron agar UI tidak macet.
  Future<T> _enqueue<T>(Future<T> Function() task) {
    final completer = Completer<T>();
    _pendingJobs++;
    if (!_disposed) pendingJobsCount.value = _pendingJobs;

    _queueTail = _queueTail.then((_) async {
      try {
        final result = await task();
        completer.complete(result);
      } catch (e, st) {
        completer.completeError(e, st);
      } finally {
        _pendingJobs = (_pendingJobs - 1).clamp(0, 10000);
        if (!_disposed) pendingJobsCount.value = _pendingJobs;
      }
    });

    return completer.future;
  }

  /// Mencetak bukti nota/struk transaksi dengan antrean, retry 1×, & failover < 3 detik.
  Future<PrintResult> printReceipt(
    ReceiptData data, {
    PrintMode? mode,
    PrinterSettings? settingsOverride,
    bool recordOnFailure = true,
  }) {
    return _enqueue(() async {
      final sw = Stopwatch()..start();
      final settings = settingsOverride ?? await loadSettings();
      final effectiveMode = mode ?? settings.printMode;
      final payload = TsplBuilder.buildReceipt(data, settings: settings);

      final result = await _sendWithStrategy(
        payload: payload,
        mode: effectiveMode,
        settings: settings,
        docName: 'Nota ${data.invoiceNumber}',
        stopwatch: sw,
      );

      if (!result.success && recordOnFailure) {
        final record = FailedPrintRecord(
          id: _uuid.v4(),
          receipt: data,
          failedAt: DateTime.now(),
          attemptedMode: effectiveMode,
          errorMessage: result.message,
        );
        await _saveFailedRecord(record);
        return PrintResult(
          success: false,
          channelUsed: result.channelUsed,
          deviceName: result.deviceName,
          usedFallback: result.usedFallback,
          durationMs: result.durationMs,
          message: result.message,
          failedRecordId: record.id,
        );
      }

      return result;
    });
  }

  /// Tes cetak untuk memverifikasi koneksi, lebar cetak, & sensor aktif.
  Future<PrintResult> printTestPage({
    PrintMode? mode,
    PrinterSettings? settingsOverride,
  }) {
    return _enqueue(() async {
      final sw = Stopwatch()..start();
      final settings = settingsOverride ?? await loadSettings();
      final effectiveMode = mode ?? settings.printMode;

      return _sendWithStrategy(
        payloadBuilder: (connInfo) => TsplBuilder.buildTestPrint(
          settings: settings,
          connectionInfo: connInfo,
        ),
        mode: effectiveMode,
        settings: settings,
        docName: 'Tes Cetak Kassen DT-369',
        stopwatch: sw,
      );
    });
  }

  /// Mengirim perintah kalibrasi sensor gap/media (`GAPDETECT` / `AUTODETECT`).
  Future<PrintResult> calibratePaper({
    PrintMode? mode,
    bool useAutoDetect = false,
    PrinterSettings? settingsOverride,
  }) {
    return _enqueue(() async {
      final sw = Stopwatch()..start();
      final settings = settingsOverride ?? await loadSettings();
      final effectiveMode = mode ?? settings.printMode;
      final payload = TsplBuilder.buildCalibration(
        settings: settings,
        useAutoDetect: useAutoDetect,
      );

      return _sendWithStrategy(
        payload: payload,
        mode: effectiveMode,
        settings: settings,
        docName: useAutoDetect ? 'Kalibrasi AUTODETECT' : 'Kalibrasi GAPDETECT',
        stopwatch: sw,
      );
    });
  }

  Future<PrintResult> _sendWithStrategy({
    Uint8List? payload,
    Uint8List Function(String connectionInfo)? payloadBuilder,
    required PrintMode mode,
    required PrinterSettings settings,
    required String docName,
    required Stopwatch stopwatch,
  }) async {
    if (!PlatformInfo.isWindowsRuntime) {
      return const PrintResult(
        success: false,
        message:
            'Cetak langsung Kassen DT-369 (USB/Bluetooth COM) hanya berjalan di Windows (.exe). Gunakan fitur Simpan/Bagikan PDF 80 mm di perangkat ini.',
      );
    }

    Uint8List resolveBytes(String info) =>
        payload ?? payloadBuilder!(info);

    String? usbError;
    String? btError;

    // 1. Jalur USB (USB Only atau percobaan pertama pada Auto-Fallback)
    if (mode == PrintMode.usbOnly || mode == PrintMode.autoFallback) {
      try {
        final printers = _transport.enumPrinters();
        final matched = resolveUsbPrinter(
          settings.preferredUsbPrinter,
          printers,
          prefixMatch: settings.usbPrefixMatch,
        );
        if (matched == null) {
          throw PrinterTransportException(
            'Printer USB "${settings.preferredUsbPrinter}" tidak ditemukan.',
          );
        }
        if (!matched.isReady) {
          throw PrinterTransportException(
            'Printer USB "${matched.name}" sedang ${matched.statusLabel}.',
          );
        }
        final bytes = resolveBytes('USB (${matched.portName})');
        _transport.sendRawToUsbPrinter(
          printerName: matched.name,
          bytes: bytes,
          documentName: docName,
        );
        return PrintResult(
          success: true,
          channelUsed: 'USB',
          deviceName: '${matched.name} (${matched.portName})',
          durationMs: stopwatch.elapsedMilliseconds,
          message: 'Berhasil dikirim ke ${matched.name} (${matched.portName}).',
        );
      } catch (e) {
        usbError = e.toString();
        if (mode == PrintMode.usbOnly) {
          return PrintResult(
            success: false,
            channelUsed: 'USB',
            durationMs: stopwatch.elapsedMilliseconds,
            message: usbError,
          );
        }
      }
    }

    // 2. Jalur Bluetooth COM Port (Bluetooth Only atau Auto-Fallback dari USB < 3 detik)
    final portName = settings.bluetoothComPort.trim().toUpperCase();
    if (portName.isEmpty) {
      final combined = usbError != null
          ? '$usbError Fallback Bluetooth gagal: Port COM belum dipilih.'
          : 'Port COM Bluetooth belum dipilih di Pengaturan Printer.';
      return PrintResult(
        success: false,
        channelUsed: usbError != null ? 'USB → Bluetooth' : 'Bluetooth',
        usedFallback: usbError != null,
        durationMs: stopwatch.elapsedMilliseconds,
        message: combined,
      );
    }

    // Budget timeout ketat agar failover USB -> Bluetooth selesai < 3 detik total.
    final remainingMs = (mode == PrintMode.autoFallback)
        ? (2800 - stopwatch.elapsedMilliseconds).clamp(800, 2200)
        : 3000;

    final maxAttempts = mode == PrintMode.bluetoothOnly ? 2 : 1;
    for (var attempt = 1; attempt <= maxAttempts; attempt++) {
      try {
        final attemptTimeout =
            attempt == 1 ? remainingMs : 1500;
        final bytes = resolveBytes('Bluetooth ($portName)');
        _transport.sendRawToComPort(
          portName: portName,
          bytes: bytes,
          baudRate: settings.bluetoothBaudRate,
          timeoutMs: attemptTimeout,
        );
        return PrintResult(
          success: true,
          channelUsed: 'Bluetooth',
          deviceName: portName,
          usedFallback: mode == PrintMode.autoFallback && usbError != null,
          durationMs: stopwatch.elapsedMilliseconds,
          message: mode == PrintMode.autoFallback && usbError != null
              ? 'USB gagal ($usbError) — otomatis tercetak via Bluetooth $portName.'
              : 'Berhasil dikirim via Bluetooth $portName.',
        );
      } catch (e) {
        btError = e.toString();
        if (attempt < maxAttempts) {
          await Future<void>.delayed(const Duration(milliseconds: 250));
        }
      }
    }

    return PrintResult(
      success: false,
      channelUsed: usbError != null ? 'USB → Bluetooth' : 'Bluetooth',
      deviceName: portName,
      usedFallback: usbError != null,
      durationMs: stopwatch.elapsedMilliseconds,
      message: usbError != null
          ? 'USB gagal ($usbError) & Bluetooth $portName gagal ($btError).'
          : btError ?? 'Gagal mencetak via Bluetooth $portName.',
    );
  }

  /// Menghasilkan file PDF **Bukti Nota / Struk** lebar roll 80 mm (`Uint8List`).
  Future<Uint8List> generateReceiptPdf(ReceiptData data) {
    return ReceiptPdfGenerator.generate(data);
  }

  /// Menyimpan (Windows Save As) atau membagikan (Android share) PDF nota 80 mm.
  Future<String?> saveOrShareReceiptPdf(ReceiptData data) async {
    final bytes = await generateReceiptPdf(data);
    final safeCode =
        data.invoiceNumber.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final fileName = 'Nota_${safeCode}_80mm.pdf';

    if (PlatformInfo.isWindows) {
      final path = await FilePicker.platform.saveFile(
        dialogTitle: 'Simpan Bukti Nota PDF (80 mm)',
        fileName: fileName,
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );
      if (path == null || path.isEmpty) return null;
      final outPath = path.toLowerCase().endsWith('.pdf') ? path : '$path.pdf';
      await File(outPath).writeAsBytes(bytes, flush: true);
      return outPath;
    }

    await Printing.sharePdf(bytes: bytes, filename: fileName);
    return null;
  }

  // ==================== Riwayat Gagal Cetak (Reprint) ====================

  Future<List<FailedPrintRecord>> loadFailedRecords() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefFailedHistory);
      if (raw == null || raw.isEmpty) return const [];
      final list = jsonDecode(raw);
      if (list is! List) return const [];
      return list
          .whereType<Map>()
          .map(
            (e) => FailedPrintRecord.fromJson(Map<String, dynamic>.from(e)),
          )
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> _saveFailedRecord(FailedPrintRecord record) async {
    final existing = await loadFailedRecords();
    final updated = [record, ...existing].take(_maxFailedRecords).toList();
    await _persistFailedRecords(updated);
  }

  Future<void> _persistFailedRecords(List<FailedPrintRecord> list) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _prefFailedHistory,
      jsonEncode(list.map((e) => e.toJson()).toList()),
    );
  }

  /// Mencetak ulang entri dari daftar **Riwayat Gagal Cetak**.
  /// Jika berhasil, entri otomatis dihapus dari daftar gagal.
  Future<PrintResult> reprintFailed(
    String recordId, {
    PrintMode? mode,
  }) async {
    final list = await loadFailedRecords();
    final idx = list.indexWhere((e) => e.id == recordId);
    if (idx < 0) {
      return const PrintResult(
        success: false,
        message: 'Data riwayat gagal cetak tidak ditemukan.',
      );
    }

    final target = list[idx];
    final res = await printReceipt(
      target.receipt,
      mode: mode,
      recordOnFailure: false,
    );

    if (res.success) {
      list.removeAt(idx);
      await _persistFailedRecords(list);
    } else {
      list[idx] = target.copyWith(
        retryCount: target.retryCount + 1,
        failedAt: DateTime.now(),
        errorMessage: res.message,
      );
      await _persistFailedRecords(list);
    }
    return res;
  }

  Future<void> deleteFailedRecord(String id) async {
    final list = await loadFailedRecords();
    list.removeWhere((e) => e.id == id);
    await _persistFailedRecords(list);
  }

  Future<void> clearFailedRecords() async {
    await _persistFailedRecords(const []);
  }

  /// Menutup handle serial aktif & membersihkan notifier.
  void dispose() {
    _disposed = true;
    _transport.dispose();
    pendingJobsCount.dispose();
  }
}
