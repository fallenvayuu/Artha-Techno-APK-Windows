import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data' show BytesBuilder, Uint8List;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:flutter/services.dart' show rootBundle;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:printing/printing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../../../core/utils/platform_info.dart';
import '../../printer/models/printer_models.dart';
import '../../printer/services/win32_raw_transport.dart';
import '../models/dot_matrix_models.dart';
import '../models/nota_print_model.dart';
import 'escp_generator.dart';
import 'escp_logo_encoder.dart';
import 'nota_layout_engine.dart';
import 'nota_privacy_guard.dart';

/// Layanan printer dot matrix **Epson LX-300+II** untuk aplikasi Windows (.exe):
/// - **Silent printing** (RAW ESC/P via `winspool.drv`, LPT1, Serial COM, UNC Share)
/// - **Chunked 4 KB writes** untuk buffer 64 KB printer
/// - **Auto-match** awalan `EPSON LX-300*` & **printer cadangan (failover)**
/// - **Antrean FIFO persisten** (file lokal `dot_matrix_queue.json`, tahan crash)
/// - **Privacy Guard** wajib sebelum enqueue (blokir + catat audit bila ada HPP/Laba)
/// - **Fallback logo** ke banner teks (BR-04) agar kasir tidak pernah terblokir
/// - **Riwayat 90 hari**, **log harian** (`printlog_yyyymmdd.txt`), **audit**, & `.prn` dump
class DotMatrixPrinterService {
  DotMatrixPrinterService({Win32RawTransport? transport})
      : _transport = transport ?? Win32RawTransport.instance;

  static const String _prefSettings = 'epson_lx300_settings_v1';
  static const String _defaultLogoAsset = 'assets/images/logo_artha_techno.png';
  static const int _maxAuditEntries = 300;
  static const _uuid = Uuid();

  final Win32RawTransport _transport;

  final ValueNotifier<int> pendingJobsCount = ValueNotifier<int>(0);
  final ValueNotifier<String> statusMessage = ValueNotifier<String>('Siap');
  bool _processing = false;
  bool _disposed = false;

  Future<Directory> _getStorageDir() async {
    final base = await getApplicationSupportDirectory();
    final dir = Directory(p.join(base.path, 'dot_matrix'));
    if (!dir.existsSync()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<File> _queueFile() async =>
      File(p.join((await _getStorageDir()).path, 'dot_matrix_queue.json'));

  Future<File> _historyFile() async =>
      File(p.join((await _getStorageDir()).path, 'dot_matrix_history.json'));

  Future<File> _auditFile() async =>
      File(p.join((await _getStorageDir()).path, 'dot_matrix_audit.json'));

  // ======================== Pengaturan (per workstation) ========================

  Future<DotMatrixSettings> loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefSettings);
      if (raw == null || raw.isEmpty) return const DotMatrixSettings();
      final map = jsonDecode(raw);
      if (map is! Map) return const DotMatrixSettings();
      return DotMatrixSettings.fromJson(Map<String, dynamic>.from(map));
    } catch (_) {
      return const DotMatrixSettings();
    }
  }

  /// Menyimpan pengaturan setelah memvalidasi field template lewat Privacy Guard (FR-09.2).
  Future<void> saveSettings(
    DotMatrixSettings settings, {
    String actor = 'Admin',
  }) async {
    NotaPrivacyGuard.assertTemplateSafe(
      settings.companyName,
      fieldName: 'Nama Perusahaan',
    );
    NotaPrivacyGuard.assertTemplateSafe(
      settings.companyAddress,
      fieldName: 'Alamat Perusahaan',
    );
    NotaPrivacyGuard.assertTemplateSafe(
      settings.footerNote,
      fieldName: 'Catatan Footer',
    );
    NotaPrivacyGuard.assertTemplateSafe(
      settings.warrantyNote,
      fieldName: 'Catatan Garansi',
    );

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefSettings, jsonEncode(settings.toJson()));
    await appendAudit(
      action: 'UPDATE_SETTINGS',
      actor: actor,
      detail:
          'Printer=${settings.preferredPrinterName}, Kertas=${settings.paperProfile.label}, Logo=${settings.enableLogo ? '${settings.logoWidthMm}x${settings.logoHeightMm}mm' : 'OFF'}',
    );
  }

  String exportSettingsJson(DotMatrixSettings settings) =>
      const JsonEncoder.withIndent('  ').convert(settings.toJson());

  DotMatrixSettings importSettingsJson(String raw) {
    final map = jsonDecode(raw);
    if (map is! Map) throw const FormatException('File JSON tidak valid.');
    final parsed = DotMatrixSettings.fromJson(Map<String, dynamic>.from(map));
    NotaPrivacyGuard.assertTemplateSafe(parsed.companyName);
    NotaPrivacyGuard.assertTemplateSafe(parsed.footerNote);
    NotaPrivacyGuard.assertTemplateSafe(parsed.warrantyNote);
    return parsed;
  }

  // ======================== Deteksi Printer ========================

  Future<List<UsbPrinterInfo>> listPrinters({bool onlyEpson = false}) async {
    if (!PlatformInfo.isWindowsRuntime) return const [];
    final all = _transport.enumPrinters();
    final filtered = onlyEpson
        ? all
            .where(
              (p) =>
                  p.name.toLowerCase().contains('epson') ||
                  p.name.toLowerCase().contains('lx-300') ||
                  p.driverName.toLowerCase().contains('epson') ||
                  p.driverName.toLowerCase().contains('lx-300'),
            )
            .toList()
        : List<UsbPrinterInfo>.from(all);

    filtered.sort((a, b) {
      final aEpson = a.name.toLowerCase().contains('lx-300') ||
          a.name.toLowerCase().contains('epson');
      final bEpson = b.name.toLowerCase().contains('lx-300') ||
          b.name.toLowerCase().contains('epson');
      if (aEpson != bEpson) return aEpson ? -1 : 1;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return filtered;
  }

  Future<List<ComPortInfo>> listComPorts() async {
    if (!PlatformInfo.isWindowsRuntime) return const [];
    return _transport.listActiveComPorts();
  }

  /// Auto-match printer Epson (mis. `EPSON LX-300+II ESC/P (Copy 1)` -> `EPSON LX-300*`).
  static UsbPrinterInfo? resolveEpsonPrinter(
    String preferredName,
    List<UsbPrinterInfo> printers, {
    bool prefixMatch = true,
  }) {
    final target = preferredName.trim().toLowerCase();
    if (printers.isEmpty) return null;
    if (target.isNotEmpty) {
      for (final p in printers) {
        if (p.name.trim().toLowerCase() == target) return p;
      }
      if (prefixMatch) {
        final base = target
            .replaceAll(
              RegExp(r'\s*\(copy\s*\d+\)\s*$', caseSensitive: false),
              '',
            )
            .trim();
        for (final p in printers) {
          final lower = p.name.trim().toLowerCase();
          if (lower.startsWith(target) || lower.startsWith(base)) {
            return p;
          }
        }
        // Fallback awalan standar LX-300*
        for (final p in printers) {
          if (p.name.toLowerCase().contains('epson lx-300')) return p;
        }
      }
    }
    return null;
  }

  // ======================== Logo Loader (BR-04 Fallback) ========================

  Future<EncodedEscpLogo?> loadEncodedLogo(
    DotMatrixSettings settings, {
    List<String>? warningsOut,
  }) async {
    if (!settings.enableLogo || settings.logoPreprinted) return null;
    try {
      Uint8List bytes;
      if (settings.customLogoPath.trim().isNotEmpty) {
        final f = File(settings.customLogoPath.trim());
        if (!f.existsSync()) {
          warningsOut?.add(
            'Berkas logo kustom tidak ditemukan; beralih ke banner teks.',
          );
          return null;
        }
        bytes = await f.readAsBytes();
      } else {
        final data = await rootBundle.load(_defaultLogoAsset);
        bytes = data.buffer.asUint8List();
      }
      final encoded = EscpLogoEncoder.encode(bytes, settings);
      if (encoded.isTooDense) {
        warningsOut?.add(
          'Logo terlalu padat (${encoded.blackDensityPercent.toStringAsFixed(0)}% hitam). Pertimbangkan mode Hemat Pita.',
        );
      }
      if (encoded.hasSolidBlockWarning) {
        warningsOut?.add(
          'Logo memiliki blok hitam solid > 8×8 mm (dapat memanaskan head & boros pita).',
        );
      }
      return encoded;
    } catch (e) {
      warningsOut?.add('Logo gagal diproses ($e); nota dicetak dengan teks.');
      return null;
    }
  }

  // ======================== Cetak Nota, Tes, & Logo ========================

  Future<DotMatrixPrintResult> enqueueNota(
    NotaPrintModel model, {
    required String actor,
    DotMatrixSettings? settingsOverride,
    bool isReprint = false,
  }) async {
    final settings = settingsOverride ?? await loadSettings();

    // Privacy Guard dijalankan SEBELUM masuk antrean (FR-09.3)
    try {
      NotaLayoutEngine.buildNota(
        model,
        settings: settings,
        runPrivacyGuard: true,
      );
    } on NotaPrivacyViolationException catch (e) {
      await appendAudit(
        action: 'PRIVACY_GUARD_BLOCK',
        actor: actor,
        detail: '${model.noRef}: ${e.matchedTokens.join(", ")}',
      );
      await _writeDailyLog(
        'BLOCKED PRIVACY ref=${model.noRef} actor=$actor tokens=${e.matchedTokens.join(",")}',
      );
      return DotMatrixPrintResult(
        success: false,
        status: DotMatrixJobStatus.failed,
        message: e.message,
      );
    }

    final key = '${model.noRef}#${model.printCount}';
    final queue = await loadQueue();

    // Idempotency key mencegah cetak ganda akibat double-click (FR-12)
    final duplicate = queue.any(
      (j) =>
          j.idempotencyKey == key &&
          (j.status == DotMatrixJobStatus.queued ||
              j.status == DotMatrixJobStatus.printing),
    );
    if (duplicate) {
      return DotMatrixPrintResult(
        success: true,
        status: DotMatrixJobStatus.queued,
        message: 'Nota ${model.noRef} (ke-${model.printCount}) sudah ada di antrean.',
      );
    }

    final job = DotMatrixPrintJob(
      id: _uuid.v4(),
      idempotencyKey: key,
      docRef: model.noRef,
      printCount: model.printCount,
      priority: isReprint
          ? DotMatrixJobPriority.reprint
          : DotMatrixJobPriority.nota,
      createdAt: DateTime.now(),
      status: DotMatrixJobStatus.queued,
      model: model,
      createdBy: actor,
    );

    queue.add(job);
    await _saveQueue(queue);
    _updatePendingCount(queue);
    if (isReprint) {
      await appendAudit(
        action: 'REPRINT',
        actor: actor,
        detail: '${model.noRef} (SALINAN ke-${model.printCount})',
      );
    }

    return _processJobNow(job.id, settingsOverride: settings);
  }

  Future<DotMatrixPrintResult> printTestPage({
    required String actor,
    DotMatrixSettings? settingsOverride,
  }) async {
    final settings = settingsOverride ?? await loadSettings();
    final warnings = <String>[];
    final logo = await loadEncodedLogo(settings, warningsOut: warnings);
    final doc = NotaLayoutEngine.buildTestPrint(
      settings: settings,
      printerName: _effectiveTargetLabel(settings),
      portName: _effectivePortLabel(settings),
    );
    final bytes = EscpGenerator.buildBytes(
      document: doc,
      settings: settings,
      logo: logo,
    );
    return _dispatchRawBytes(
      bytes: bytes,
      settings: settings,
      docName: 'Tes Cetak Epson LX-300+II',
      docRef: 'TES-CETAK',
      printCount: 1,
      actor: actor,
      warnings: warnings,
      layoutDocForGdi: doc,
      logoForGdi: logo,
    );
  }

  /// Tes Cetak Logo saja + penggaris mm (FR-04.7).
  Future<DotMatrixPrintResult> printLogoTest({
    required String actor,
    DotMatrixSettings? settingsOverride,
  }) async {
    final settings = settingsOverride ?? await loadSettings();
    final warnings = <String>[];
    final logo = await loadEncodedLogo(settings, warningsOut: warnings);
    if (logo == null) {
      return DotMatrixPrintResult(
        success: false,
        status: DotMatrixJobStatus.failed,
        message: 'Logo nonaktif, preprint, atau gagal diproses.',
        warnings: warnings,
      );
    }

    final bb = BytesBuilder(copy: false);
    bb.add(const [0x1B, 0x40, 0x1B, 0x32]);
    bb.add(
      latin1.encode(
        '*** TES CETAK LOGO ${settings.effectiveLogoWidthMm.round()}x${settings.effectiveLogoHeightMm.round()} mm (${logo.dpiHorizontal} dpi, ${logo.blackDensityPercent.toStringAsFixed(0)}% hitam) ***\r\n',
      ),
    );
    bb.add(logo.buildL1Bytes(horizontalOffsetUnits60: 0));
    bb.add(
      latin1.encode(
        '0         10        20        30        40        50        60        70        80 mm\r\n'
        '|----+----|----+----|----+----|----+----|----+----|----+----|----+----|----+----|\r\n',
      ),
    );
    if (settings.endBehavior == DotMatrixEndBehavior.formFeed) {
      bb.addByte(0x0C);
    }

    return _dispatchRawBytes(
      bytes: bb.toBytes(),
      settings: settings,
      docName: 'Tes Cetak Logo LX-300+II',
      docRef: 'TES-LOGO',
      printCount: 1,
      actor: actor,
      warnings: warnings,
    );
  }

  Future<DotMatrixPrintResult> _processJobNow(
    String targetJobId, {
    DotMatrixSettings? settingsOverride,
  }) async {
    if (_processing) {
      // Tetap antre & akan diproses oleh loop aktif.
      return DotMatrixPrintResult(
        success: true,
        status: DotMatrixJobStatus.queued,
        jobId: targetJobId,
        message: 'Job ditambahkan ke antrean cetak FIFO.',
      );
    }
    _processing = true;
    DotMatrixPrintResult? targetResult;

    try {
      while (true) {
        final queue = await loadQueue();
        final pending = queue
            .where((j) => j.status == DotMatrixJobStatus.queued)
            .toList()
          ..sort((a, b) {
            final pCmp = a.priority.rank.compareTo(b.priority.rank);
            if (pCmp != 0) return pCmp;
            return a.createdAt.compareTo(b.createdAt);
          });

        if (pending.isEmpty) break;
        final job = pending.first;
        final settings = settingsOverride ?? await loadSettings();
        _updateStatus('Mencetak ${job.docRef}...');

        final warnings = <String>[];
        final logo = await loadEncodedLogo(settings, warningsOut: warnings);
        NotaLayoutDocument doc;
        try {
          doc = NotaLayoutEngine.buildNota(
            job.model,
            settings: settings,
            runPrivacyGuard: true,
          );
          warnings.addAll(doc.warnings);
        } on NotaPrivacyViolationException catch (e) {
          await _markJobFinished(
            job,
            DotMatrixJobStatus.failed,
            error: e.message,
          );
          final res = DotMatrixPrintResult(
            success: false,
            status: DotMatrixJobStatus.failed,
            jobId: job.id,
            message: e.message,
          );
          if (job.id == targetJobId) targetResult = res;
          continue;
        }

        final bytes = EscpGenerator.buildBytes(
          document: doc,
          settings: settings,
          logo: logo,
        );

        // Retry maksimal 2x dengan jeda 2 detik (FR-07)
        DotMatrixPrintResult res = const DotMatrixPrintResult(
          success: false,
          status: DotMatrixJobStatus.failed,
          message: 'Belum dijalankan',
        );
        for (var attempt = 1; attempt <= 2; attempt++) {
          res = await _dispatchRawBytes(
            bytes: bytes,
            settings: settings,
            docName: 'Nota ${job.docRef}',
            docRef: job.docRef,
            printCount: job.printCount,
            actor: job.createdBy,
            warnings: warnings,
            jobId: job.id,
            modelForHistory: job.model,
            layoutDocForGdi: doc,
            logoForGdi: logo,
            recordHistory: false,
          );
          if (res.success || !PlatformInfo.isWindowsRuntime) break;
          if (attempt == 1) {
            await Future<void>.delayed(const Duration(seconds: 2));
          }
        }

        final finalStatus = res.success
            ? (settings.confirmAfterPrint
                ? DotMatrixJobStatus.unconfirmed
                : DotMatrixJobStatus.sent)
            : DotMatrixJobStatus.failed;

        await _markJobFinished(
          job.copyWith(attempts: job.attempts + 1),
          finalStatus,
          error: res.success ? '' : res.message,
          printerName: res.printerUsed,
          bytesSent: res.bytesSent,
          durationMs: res.durationMs,
        );

        _updateStatus(res.success ? 'Selesai (${job.docRef})' : 'Gagal (${job.docRef})');
        if (job.id == targetJobId) {
          targetResult = DotMatrixPrintResult(
            success: res.success,
            status: finalStatus,
            jobId: job.id,
            printerUsed: res.printerUsed,
            usedBackup: res.usedBackup,
            bytesSent: res.bytesSent,
            durationMs: res.durationMs,
            message: res.message,
            warnings: warnings,
          );
        }
      }
    } finally {
      _processing = false;
      final q = await loadQueue();
      _updatePendingCount(q);
    }

    return targetResult ??
        const DotMatrixPrintResult(
          success: true,
          status: DotMatrixJobStatus.sent,
          message: 'Antrean cetak selesai.',
        );
  }

  Future<DotMatrixPrintResult> _dispatchRawBytes({
    required Uint8List bytes,
    required DotMatrixSettings settings,
    required String docName,
    required String docRef,
    required int printCount,
    required String actor,
    List<String> warnings = const [],
    String? jobId,
    NotaPrintModel? modelForHistory,
    NotaLayoutDocument? layoutDocForGdi,
    EncodedEscpLogo? logoForGdi,
    bool recordHistory = true,
  }) async {
    final sw = Stopwatch()..start();

    if (settings.saveDebugPrnDump) {
      await _saveDebugPrn(docRef, bytes);
    }

    if (!PlatformInfo.isWindowsRuntime) {
      return const DotMatrixPrintResult(
        success: false,
        status: DotMatrixJobStatus.failed,
        message:
            'Cetak langsung Epson LX-300+II hanya tersedia di Windows (.exe). Gunakan tombol Pratinjau / Simpan PDF.',
      );
    }

    // Mode B: Windows GDI Fallback (bitmap PDF silent)
    if (settings.engineMode == DotMatrixEngineMode.gdiFallback &&
        layoutDocForGdi != null) {
      try {
        final pdfBytes = await EscpGenerator.generatePreviewPdf(
          document: layoutDocForGdi,
          settings: settings,
          logo: logoForGdi,
        );
        final printers = await Printing.listPrinters();
        Printer? target;
        for (final pr in printers) {
          if (pr.name.toLowerCase().contains(
                settings.preferredPrinterName.toLowerCase(),
              )) {
            target = pr;
            break;
          }
        }
        if (target == null) {
          throw Exception(
            'Printer GDI "${settings.preferredPrinterName}" tidak ditemukan.',
          );
        }
        final ok = await Printing.directPrintPdf(
          printer: target,
          onLayout: (_) async => pdfBytes,
          name: docName,
        );
        final res = DotMatrixPrintResult(
          success: ok,
          status: ok ? DotMatrixJobStatus.sent : DotMatrixJobStatus.failed,
          jobId: jobId,
          printerUsed: target.name,
          bytesSent: pdfBytes.length,
          durationMs: sw.elapsedMilliseconds,
          message: ok
              ? 'Berhasil dicetak via Windows GDI (${target.name}).'
              : 'Windows GDI gagal mengirim ke ${target.name}.',
          warnings: warnings,
        );
        if (recordHistory) {
          await _appendHistory(
            DotMatrixHistoryEntry(
              id: _uuid.v4(),
              timestamp: DateTime.now(),
              docRef: docRef,
              printerName: res.printerUsed,
              status: res.status,
              printCount: printCount,
              userName: actor,
              errorMessage: res.success ? '' : res.message,
              bytesSent: res.bytesSent,
              durationMs: res.durationMs,
              model: modelForHistory,
            ),
          );
        }
        return res;
      } catch (e) {
        return DotMatrixPrintResult(
          success: false,
          status: DotMatrixJobStatus.failed,
          jobId: jobId,
          durationMs: sw.elapsedMilliseconds,
          message: 'Mode B (GDI) gagal: $e',
          warnings: warnings,
        );
      }
    }

    String? primaryError;
    try {
      final used = _sendSingleTarget(
        settings: settings,
        bytes: bytes,
        docName: docName,
      );
      await _writeDailyLog(
        'OK ref=$docRef printer="$used" bytes=${bytes.length} ms=${sw.elapsedMilliseconds}',
      );
      final res = DotMatrixPrintResult(
        success: true,
        status: DotMatrixJobStatus.sent,
        jobId: jobId,
        printerUsed: used,
        bytesSent: bytes.length,
        durationMs: sw.elapsedMilliseconds,
        message: 'Nota terkirim ke $used (${bytes.length} byte).',
        warnings: warnings,
      );
      if (recordHistory) {
        await _appendHistory(
          DotMatrixHistoryEntry(
            id: _uuid.v4(),
            timestamp: DateTime.now(),
            docRef: docRef,
            printerName: used,
            status: DotMatrixJobStatus.sent,
            printCount: printCount,
            userName: actor,
            bytesSent: bytes.length,
            durationMs: sw.elapsedMilliseconds,
            model: modelForHistory,
          ),
        );
      }
      return res;
    } catch (e) {
      primaryError = e.toString();
    }

    // Failover printer cadangan (FR-01.4)
    if (settings.autoFailover && settings.backupPrinterName.trim().isNotEmpty) {
      try {
        _transport.sendRawToUsbPrinter(
          printerName: settings.backupPrinterName.trim(),
          bytes: bytes,
          documentName: docName,
          chunkSize: EscpGenerator.maxChunkBytes,
        );
        final used = settings.backupPrinterName.trim();
        await _writeDailyLog(
          'FAILOVER OK ref=$docRef backup="$used" primaryErr="$primaryError"',
        );
        return DotMatrixPrintResult(
          success: true,
          status: DotMatrixJobStatus.sent,
          jobId: jobId,
          printerUsed: used,
          usedBackup: true,
          bytesSent: bytes.length,
          durationMs: sw.elapsedMilliseconds,
          message: 'Printer utama gagal ($primaryError) — dicetak via cadangan $used.',
          warnings: warnings,
        );
      } catch (backupErr) {
        primaryError = '$primaryError | Cadangan gagal: $backupErr';
      }
    }

    await _writeDailyLog(
      'FAILED ref=$docRef err="$primaryError" ms=${sw.elapsedMilliseconds}',
    );
    if (recordHistory) {
      await _appendHistory(
        DotMatrixHistoryEntry(
          id: _uuid.v4(),
          timestamp: DateTime.now(),
          docRef: docRef,
          printerName: _effectiveTargetLabel(settings),
          status: DotMatrixJobStatus.failed,
          printCount: printCount,
          userName: actor,
          errorMessage: primaryError,
          durationMs: sw.elapsedMilliseconds,
          model: modelForHistory,
        ),
      );
    }

    return DotMatrixPrintResult(
      success: false,
      status: DotMatrixJobStatus.failed,
      jobId: jobId,
      printerUsed: _effectiveTargetLabel(settings),
      durationMs: sw.elapsedMilliseconds,
      message: primaryError,
      warnings: warnings,
    );
  }

  String _sendSingleTarget({
    required DotMatrixSettings settings,
    required Uint8List bytes,
    required String docName,
  }) {
    switch (settings.connectionMode) {
      case DotMatrixConnectionMode.spoolerUsb:
        final printers = _transport.enumPrinters();
        final matched = resolveEpsonPrinter(
          settings.preferredPrinterName,
          printers,
          prefixMatch: settings.prefixMatch,
        );
        if (matched == null) {
          throw PrinterTransportException(
            'Printer "${settings.preferredPrinterName}" tidak ditemukan di Windows.',
          );
        }
        if (!matched.isReady) {
          throw PrinterTransportException(
            'Printer "${matched.name}" sedang ${matched.statusLabel}.',
          );
        }
        _transport.sendRawToUsbPrinter(
          printerName: matched.name,
          bytes: bytes,
          documentName: docName,
          chunkSize: EscpGenerator.maxChunkBytes,
        );
        return '${matched.name} (${matched.portName})';

      case DotMatrixConnectionMode.networkShareUnc:
        final share = settings.uncSharePath.trim();
        if (share.isEmpty) {
          throw const PrinterTransportException(
            'Alamat Printer Share UNC belum diisi (contoh: \\\\NAMAPC\\LX300).',
          );
        }
        _transport.sendRawToUsbPrinter(
          printerName: share,
          bytes: bytes,
          documentName: docName,
          chunkSize: EscpGenerator.maxChunkBytes,
        );
        return share;

      case DotMatrixConnectionMode.lptDirect:
        _transport.sendRawToParallelPort(
          portName: settings.lptPort,
          bytes: bytes,
          chunkSize: EscpGenerator.maxChunkBytes,
        );
        return settings.lptPort;

      case DotMatrixConnectionMode.serialCom:
        final parityCode = switch (settings.serialParity) {
          'odd' => 1,
          'even' => 2,
          _ => 0,
        };
        final stopBitsCode = settings.serialStopBits == 2 ? 2 : 0;
        _transport.sendRawToComPort(
          portName: settings.serialPort,
          bytes: bytes,
          baudRate: settings.serialBaudRate,
          dataBits: settings.serialDataBits,
          parity: parityCode,
          stopBits: stopBitsCode,
          flowControl: settings.serialFlowControl,
          chunkSize: EscpGenerator.maxChunkBytes,
          timeoutMs: 3000,
        );
        return settings.serialPort;
    }
  }

  String _effectiveTargetLabel(DotMatrixSettings s) => switch (s.connectionMode) {
        DotMatrixConnectionMode.spoolerUsb => s.preferredPrinterName,
        DotMatrixConnectionMode.lptDirect => s.lptPort,
        DotMatrixConnectionMode.serialCom => s.serialPort,
        DotMatrixConnectionMode.networkShareUnc => s.uncSharePath,
      };

  String _effectivePortLabel(DotMatrixSettings s) => switch (s.connectionMode) {
        DotMatrixConnectionMode.spoolerUsb => 'USB/Spooler',
        DotMatrixConnectionMode.lptDirect => s.lptPort,
        DotMatrixConnectionMode.serialCom => s.serialPort,
        DotMatrixConnectionMode.networkShareUnc => 'UNC Share',
      };

  // ======================== Simpan PDF / TXT Preview ========================

  Future<String?> saveOrShareNotaPdf({
    required NotaPrintModel model,
    required DotMatrixSettings settings,
  }) async {
    final doc = NotaLayoutEngine.buildNota(model, settings: settings);
    final logo = await loadEncodedLogo(settings);
    final pdfBytes = await EscpGenerator.generatePreviewPdf(
      document: doc,
      settings: settings,
      logo: logo,
    );
    final safeRef = model.noRef.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final fileName = 'Nota_${safeRef}_LX300.pdf';

    if (PlatformInfo.isWindows) {
      final path = await FilePicker.platform.saveFile(
        dialogTitle: 'Simpan Nota PDF (Epson LX-300+II)',
        fileName: fileName,
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );
      if (path == null || path.isEmpty) return null;
      final outPath = path.toLowerCase().endsWith('.pdf') ? path : '$path.pdf';
      await File(outPath).writeAsBytes(pdfBytes, flush: true);
      return outPath;
    }

    await Printing.sharePdf(bytes: pdfBytes, filename: fileName);
    return null;
  }

  Future<String?> saveNotaTxt({
    required NotaPrintModel model,
    required DotMatrixSettings settings,
  }) async {
    final doc = NotaLayoutEngine.buildNota(model, settings: settings);
    final text = doc.toPlainText();
    final safeRef = model.noRef.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final fileName = 'Nota_${safeRef}_LX300.txt';

    if (PlatformInfo.isWindows) {
      final path = await FilePicker.platform.saveFile(
        dialogTitle: 'Simpan Nota TXT (80 kolom)',
        fileName: fileName,
        type: FileType.custom,
        allowedExtensions: ['txt'],
      );
      if (path == null || path.isEmpty) return null;
      final outPath = path.toLowerCase().endsWith('.txt') ? path : '$path.txt';
      await File(outPath).writeAsString(text, flush: true);
      return outPath;
    }
    return null;
  }

  // ======================== Antrean Persisten & Riwayat ========================

  Future<List<DotMatrixPrintJob>> loadQueue() async {
    try {
      final f = await _queueFile();
      if (!f.existsSync()) return [];
      final raw = await f.readAsString();
      final list = jsonDecode(raw);
      if (list is! List) return [];
      return list
          .whereType<Map>()
          .map(
            (e) => DotMatrixPrintJob.fromJson(Map<String, dynamic>.from(e)),
          )
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _saveQueue(List<DotMatrixPrintJob> list) async {
    final f = await _queueFile();
    await f.writeAsString(
      jsonEncode(list.map((e) => e.toJson()).toList()),
      flush: true,
    );
  }

  Future<void> cancelQueuedJob(String jobId) async {
    final q = await loadQueue();
    for (var i = 0; i < q.length; i++) {
      if (q[i].id == jobId && q[i].status == DotMatrixJobStatus.queued) {
        q[i] = q[i].copyWith(status: DotMatrixJobStatus.cancelled);
      }
    }
    await _saveQueue(q);
    _updatePendingCount(q);
  }

  Future<void> _markJobFinished(
    DotMatrixPrintJob job,
    DotMatrixJobStatus status, {
    String error = '',
    String printerName = '',
    int bytesSent = 0,
    int durationMs = 0,
  }) async {
    final q = await loadQueue();
    q.removeWhere((e) => e.id == job.id);
    await _saveQueue(q);
    _updatePendingCount(q);

    await _appendHistory(
      DotMatrixHistoryEntry(
        id: _uuid.v4(),
        timestamp: DateTime.now(),
        docRef: job.docRef,
        printerName: printerName,
        status: status,
        printCount: job.printCount,
        userName: job.createdBy,
        errorMessage: error,
        bytesSent: bytesSent,
        durationMs: durationMs,
        model: job.model,
      ),
    );
  }

  Future<List<DotMatrixHistoryEntry>> loadHistory() async {
    try {
      final f = await _historyFile();
      if (!f.existsSync()) return [];
      final raw = await f.readAsString();
      final list = jsonDecode(raw);
      if (list is! List) return [];
      return list
          .whereType<Map>()
          .map(
            (e) =>
                DotMatrixHistoryEntry.fromJson(Map<String, dynamic>.from(e)),
          )
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _appendHistory(DotMatrixHistoryEntry entry) async {
    final settings = await loadSettings();
    final cutoff = DateTime.now().subtract(
      Duration(days: settings.historyRetentionDays.clamp(7, 365)),
    );
    final list = await loadHistory();
    list.insert(0, entry);
    list.removeWhere((e) => e.timestamp.isBefore(cutoff));
    final trimmed = list.take(500).toList();
    final f = await _historyFile();
    await f.writeAsString(
      jsonEncode(trimmed.map((e) => e.toJson()).toList()),
      flush: true,
    );
  }

  Future<void> confirmHistoryEntry(String historyId) async {
    final list = await loadHistory();
    final updated = list
        .map(
          (e) => e.id == historyId &&
                  e.status == DotMatrixJobStatus.unconfirmed
              ? DotMatrixHistoryEntry(
                  id: e.id,
                  timestamp: e.timestamp,
                  docRef: e.docRef,
                  printerName: e.printerName,
                  status: DotMatrixJobStatus.sent,
                  printCount: e.printCount,
                  userName: e.userName,
                  errorMessage: e.errorMessage,
                  bytesSent: e.bytesSent,
                  durationMs: e.durationMs,
                  model: e.model,
                )
              : e,
        )
        .toList();
    final f = await _historyFile();
    await f.writeAsString(
      jsonEncode(updated.map((e) => e.toJson()).toList()),
      flush: true,
    );
  }

  Future<int> nextPrintCountFor(String docRef) async {
    final history = await loadHistory();
    var maxCount = 0;
    for (final h in history) {
      if (h.docRef == docRef && h.printCount > maxCount) {
        maxCount = h.printCount;
      }
    }
    return maxCount + 1;
  }

  Future<DotMatrixPrintResult> reprintFromHistory(
    DotMatrixHistoryEntry entry, {
    required String actor,
  }) async {
    if (entry.model == null) {
      return const DotMatrixPrintResult(
        success: false,
        status: DotMatrixJobStatus.failed,
        message: 'Data transaksi tidak tersimpan untuk cetak ulang.',
      );
    }
    final nextCount = await nextPrintCountFor(entry.docRef);
    return enqueueNota(
      entry.model!.copyWithReprint(nextCount),
      actor: actor,
      isReprint: true,
    );
  }

  // ======================== Audit & Log Harian ========================

  Future<List<DotMatrixAuditEntry>> loadAudit() async {
    try {
      final f = await _auditFile();
      if (!f.existsSync()) return [];
      final raw = await f.readAsString();
      final list = jsonDecode(raw);
      if (list is! List) return [];
      return list
          .whereType<Map>()
          .map(
            (e) => DotMatrixAuditEntry.fromJson(Map<String, dynamic>.from(e)),
          )
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> appendAudit({
    required String action,
    required String actor,
    required String detail,
  }) async {
    try {
      final list = await loadAudit();
      list.insert(
        0,
        DotMatrixAuditEntry(
          timestamp: DateTime.now(),
          action: action,
          actor: actor,
          detail: detail,
        ),
      );
      final trimmed = list.take(_maxAuditEntries).toList();
      final f = await _auditFile();
      await f.writeAsString(
        jsonEncode(trimmed.map((e) => e.toJson()).toList()),
        flush: true,
      );
    } catch (_) {}
  }

  Future<void> _writeDailyLog(String line) async {
    try {
      final dir = await _getStorageDir();
      final now = DateTime.now();
      final stamp =
          '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
      final f = File(p.join(dir.path, 'printlog_$stamp.txt'));
      final ts = now.toIso8601String();
      await f.writeAsString('[$ts] $line\r\n', mode: FileMode.append);
    } catch (_) {}
  }

  Future<void> _saveDebugPrn(String docRef, Uint8List bytes) async {
    try {
      final dir = await _getStorageDir();
      final safe = docRef.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
      final ts = DateTime.now().millisecondsSinceEpoch;
      final f = File(p.join(dir.path, 'dump_${safe}_$ts.prn'));
      await f.writeAsBytes(bytes, flush: true);
    } catch (_) {}
  }

  void _updatePendingCount(List<DotMatrixPrintJob> queue) {
    final c = queue
        .where(
          (j) =>
              j.status == DotMatrixJobStatus.queued ||
              j.status == DotMatrixJobStatus.printing,
        )
        .length;
    if (!_disposed) pendingJobsCount.value = c;
  }

  void _updateStatus(String msg) {
    if (!_disposed) statusMessage.value = msg;
  }

  void dispose() {
    _disposed = true;
    pendingJobsCount.dispose();
    statusMessage.dispose();
  }
}
