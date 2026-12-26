import 'receipt_data.dart';

/// Mode koneksi pengiriman cetak ke printer Kassen DT-369.
enum PrintMode {
  usbOnly('usb_only', 'USB Only'),
  bluetoothOnly('bluetooth_only', 'Bluetooth Only'),
  autoFallback('auto_fallback', 'Auto-Fallback (USB → Bluetooth)');

  const PrintMode(this.code, this.label);
  final String code;
  final String label;

  static PrintMode fromCode(String? code) {
    return PrintMode.values.firstWhere(
      (e) => e.code == code,
      orElse: () => PrintMode.autoFallback,
    );
  }
}

/// Jenis sensor media Kassen DT-369 (dual-media sensor).
enum MediaSensorMode {
  gapLabel('gap_label', 'Gap / Label Stiker', 2.0, 0.0),
  continuous('continuous', 'Continuous / Struk Roll', 0.0, 0.0);

  const MediaSensorMode(
    this.code,
    this.label,
    this.defaultGapMm,
    this.defaultOffsetMm,
  );

  final String code;
  final String label;
  final double defaultGapMm;
  final double defaultOffsetMm;

  String get tsplGapLabel =>
      'GAP ${defaultGapMm.toStringAsFixed(0)} mm, ${defaultOffsetMm.toStringAsFixed(0)} mm';

  static MediaSensorMode fromCode(String? code) {
    return MediaSensorMode.values.firstWhere(
      (e) => e.code == code,
      orElse: () => MediaSensorMode.continuous,
    );
  }
}

/// Informasi printer USB / Windows Print Spooler hasil `EnumPrintersW`.
class UsbPrinterInfo {
  const UsbPrinterInfo({
    required this.name,
    required this.portName,
    required this.driverName,
    required this.statusFlags,
    required this.attributes,
  });

  final String name;
  final String portName;
  final String driverName;
  final int statusFlags;
  final int attributes;

  // Win32 PRINTER_STATUS_* & PRINTER_ATTRIBUTE_* flags
  static const int _attrWorkOffline = 0x00000400;
  static const int _statusPaused = 0x00000001;
  static const int _statusError = 0x00000002;
  static const int _statusPaperJam = 0x00000008;
  static const int _statusPaperOut = 0x00000010;
  static const int _statusOffline = 0x00000080;
  static const int _statusDoorOpen = 0x00400000;

  bool get isUsbPort => portName.toUpperCase().contains('USB');

  bool get isLikelyKassen =>
      name.toLowerCase().contains('kassen') ||
      driverName.toLowerCase().contains('kassen') ||
      name.toLowerCase().contains('dt-369') ||
      driverName.toLowerCase().contains('dt-369');

  bool get isOffline =>
      (attributes & _attrWorkOffline) != 0 ||
      (statusFlags & _statusOffline) != 0;

  bool get hasHardwareError =>
      (statusFlags &
          (_statusError | _statusPaperJam | _statusPaperOut | _statusDoorOpen)) !=
      0;

  bool get isPaused => (statusFlags & _statusPaused) != 0;

  bool get isReady => !isOffline && !hasHardwareError && !isPaused;

  String get statusLabel {
    if (isOffline) return 'Offline';
    if ((statusFlags & _statusPaperOut) != 0) return 'Kertas Habis';
    if ((statusFlags & _statusDoorOpen) != 0) return 'Tutup Terbuka';
    if ((statusFlags & _statusPaperJam) != 0) return 'Kertas Macet';
    if ((statusFlags & _statusError) != 0) return 'Error';
    if (isPaused) return 'Paused';
    return 'Siap';
  }
}

/// Informasi port serial COM aktif di Windows (termasuk Outgoing Virtual COM Bluetooth).
class ComPortInfo {
  const ComPortInfo({
    required this.portName,
    this.friendlyName = '',
    this.devicePath = '',
    this.isLikelyBluetooth = false,
  });

  final String portName; // contoh: COM4
  final String friendlyName;
  final String devicePath;
  final bool isLikelyBluetooth;

  int get portNumber {
    final digits = portName.replaceAll(RegExp(r'[^0-9]'), '');
    return int.tryParse(digits) ?? 9999;
  }

  String get displayLabel {
    if (friendlyName.trim().isNotEmpty) {
      return '$portName — $friendlyName';
    }
    return isLikelyBluetooth ? '$portName (Bluetooth SPP)' : portName;
  }
}

/// Pengaturan printer Kassen DT-369 (persisten di `SharedPreferences`).
class PrinterSettings {
  const PrinterSettings({
    this.printMode = PrintMode.autoFallback,
    this.preferredUsbPrinter = 'Kassen DT-369',
    this.usbPrefixMatch = true,
    this.bluetoothComPort = '',
    this.bluetoothBaudRate = 9600,
    this.paperWidthMm = 78.0,
    this.paperHeightMm = 100.0,
    this.sensorMode = MediaSensorMode.continuous,
    this.gapMm = 2.0,
    this.gapOffsetMm = 0.0,
    this.direction = 1,
    this.storeName = 'CV ARTHA TECHNO',
    this.storeAddress = 'Jl. Toko Servis Komputer & Printer',
    this.storePhone = '',
    this.footerNote =
        'Terima kasih atas kunjungan Anda!\nBarang yang sudah dibeli tidak dapat ditukar/dikembalikan kecuali ada cacat.',
    this.autoCalibrateOnMediaChange = false,
  });

  /// Resolusi Kassen DT-369: 203 DPI = 8 dots/mm.
  static const int dotsPerMm = 8;
  static const double maxPrintableWidthMm = 78.0;
  static const double physicalRollWidthMm = 80.0;

  final PrintMode printMode;
  final String preferredUsbPrinter;
  final bool usbPrefixMatch;
  final String bluetoothComPort;
  final int bluetoothBaudRate;
  final double paperWidthMm; // maks. area cetak efektif 78 mm
  final double paperHeightMm; // tinggi label/halaman default (mm)
  final MediaSensorMode sensorMode;
  final double gapMm;
  final double gapOffsetMm;
  final int direction; // 0 atau 1
  final String storeName;
  final String storeAddress;
  final String storePhone;
  final String footerNote;
  final bool autoCalibrateOnMediaChange;

  double get effectiveWidthMm => paperWidthMm.clamp(20.0, maxPrintableWidthMm);
  int get widthDots => mmToDots(effectiveWidthMm);
  int get heightDots => mmToDots(paperHeightMm.clamp(15.0, 400.0));

  double get effectiveGapMm =>
      sensorMode == MediaSensorMode.gapLabel ? gapMm.clamp(0.5, 10.0) : 0.0;
  double get effectiveGapOffsetMm =>
      sensorMode == MediaSensorMode.gapLabel ? gapOffsetMm.clamp(0.0, 5.0) : 0.0;

  static int mmToDots(double mm) => (mm * dotsPerMm).round();

  PrinterSettings copyWith({
    PrintMode? printMode,
    String? preferredUsbPrinter,
    bool? usbPrefixMatch,
    String? bluetoothComPort,
    int? bluetoothBaudRate,
    double? paperWidthMm,
    double? paperHeightMm,
    MediaSensorMode? sensorMode,
    double? gapMm,
    double? gapOffsetMm,
    int? direction,
    String? storeName,
    String? storeAddress,
    String? storePhone,
    String? footerNote,
    bool? autoCalibrateOnMediaChange,
  }) {
    return PrinterSettings(
      printMode: printMode ?? this.printMode,
      preferredUsbPrinter: preferredUsbPrinter ?? this.preferredUsbPrinter,
      usbPrefixMatch: usbPrefixMatch ?? this.usbPrefixMatch,
      bluetoothComPort: bluetoothComPort ?? this.bluetoothComPort,
      bluetoothBaudRate: bluetoothBaudRate ?? this.bluetoothBaudRate,
      paperWidthMm: paperWidthMm ?? this.paperWidthMm,
      paperHeightMm: paperHeightMm ?? this.paperHeightMm,
      sensorMode: sensorMode ?? this.sensorMode,
      gapMm: gapMm ?? this.gapMm,
      gapOffsetMm: gapOffsetMm ?? this.gapOffsetMm,
      direction: direction ?? this.direction,
      storeName: storeName ?? this.storeName,
      storeAddress: storeAddress ?? this.storeAddress,
      storePhone: storePhone ?? this.storePhone,
      footerNote: footerNote ?? this.footerNote,
      autoCalibrateOnMediaChange:
          autoCalibrateOnMediaChange ?? this.autoCalibrateOnMediaChange,
    );
  }

  Map<String, dynamic> toJson() => {
        'printMode': printMode.code,
        'preferredUsbPrinter': preferredUsbPrinter,
        'usbPrefixMatch': usbPrefixMatch,
        'bluetoothComPort': bluetoothComPort,
        'bluetoothBaudRate': bluetoothBaudRate,
        'paperWidthMm': paperWidthMm,
        'paperHeightMm': paperHeightMm,
        'sensorMode': sensorMode.code,
        'gapMm': gapMm,
        'gapOffsetMm': gapOffsetMm,
        'direction': direction,
        'storeName': storeName,
        'storeAddress': storeAddress,
        'storePhone': storePhone,
        'footerNote': footerNote,
        'autoCalibrateOnMediaChange': autoCalibrateOnMediaChange,
      };

  factory PrinterSettings.fromJson(Map<String, dynamic> json) {
    return PrinterSettings(
      printMode: PrintMode.fromCode(json['printMode']?.toString()),
      preferredUsbPrinter:
          (json['preferredUsbPrinter'] ?? 'Kassen DT-369').toString(),
      usbPrefixMatch:
          json['usbPrefixMatch'] is bool ? json['usbPrefixMatch'] as bool : true,
      bluetoothComPort: (json['bluetoothComPort'] ?? '').toString(),
      bluetoothBaudRate: (json['bluetoothBaudRate'] as num?)?.toInt() ?? 9600,
      paperWidthMm: (json['paperWidthMm'] as num?)?.toDouble() ?? 78.0,
      paperHeightMm: (json['paperHeightMm'] as num?)?.toDouble() ?? 100.0,
      sensorMode: MediaSensorMode.fromCode(json['sensorMode']?.toString()),
      gapMm: (json['gapMm'] as num?)?.toDouble() ?? 2.0,
      gapOffsetMm: (json['gapOffsetMm'] as num?)?.toDouble() ?? 0.0,
      direction: (json['direction'] as num?)?.toInt() ?? 1,
      storeName: (json['storeName'] ?? 'CV ARTHA TECHNO').toString(),
      storeAddress: (json['storeAddress'] ??
              'Jl. Toko Servis Komputer & Printer')
          .toString(),
      storePhone: (json['storePhone'] ?? '').toString(),
      footerNote: (json['footerNote'] ??
              'Terima kasih atas kunjungan Anda!\nBarang yang sudah dibeli tidak dapat ditukar/dikembalikan kecuali ada cacat.')
          .toString(),
      autoCalibrateOnMediaChange: json['autoCalibrateOnMediaChange'] is bool
          ? json['autoCalibrateOnMediaChange'] as bool
          : false,
    );
  }
}

/// Hasil satu operasi cetak / kalibrasi.
class PrintResult {
  const PrintResult({
    required this.success,
    this.channelUsed = '',
    this.deviceName = '',
    this.usedFallback = false,
    this.durationMs = 0,
    this.message = '',
    this.failedRecordId,
  });

  final bool success;
  final String channelUsed; // 'USB' | 'Bluetooth'
  final String deviceName;
  final bool usedFallback;
  final int durationMs;
  final String message;
  final String? failedRecordId;
}

/// Entri Riwayat Gagal Cetak untuk fitur Cetak Ulang (Reprint).
class FailedPrintRecord {
  const FailedPrintRecord({
    required this.id,
    required this.receipt,
    required this.failedAt,
    required this.attemptedMode,
    required this.errorMessage,
    this.retryCount = 0,
  });

  final String id;
  final ReceiptData receipt;
  final DateTime failedAt;
  final PrintMode attemptedMode;
  final String errorMessage;
  final int retryCount;

  FailedPrintRecord copyWith({
    int? retryCount,
    DateTime? failedAt,
    String? errorMessage,
  }) {
    return FailedPrintRecord(
      id: id,
      receipt: receipt,
      failedAt: failedAt ?? this.failedAt,
      attemptedMode: attemptedMode,
      errorMessage: errorMessage ?? this.errorMessage,
      retryCount: retryCount ?? this.retryCount,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'receipt': receipt.toJson(),
        'failedAtMs': failedAt.millisecondsSinceEpoch,
        'attemptedMode': attemptedMode.code,
        'errorMessage': errorMessage,
        'retryCount': retryCount,
      };

  factory FailedPrintRecord.fromJson(Map<String, dynamic> json) {
    return FailedPrintRecord(
      id: (json['id'] ?? '').toString(),
      receipt: ReceiptData.fromJson(
        Map<String, dynamic>.from(json['receipt'] as Map),
      ),
      failedAt: DateTime.fromMillisecondsSinceEpoch(
        (json['failedAtMs'] as num?)?.toInt() ?? 0,
      ),
      attemptedMode: PrintMode.fromCode(json['attemptedMode']?.toString()),
      errorMessage: (json['errorMessage'] ?? 'Gagal mencetak').toString(),
      retryCount: (json['retryCount'] as num?)?.toInt() ?? 0,
    );
  }
}
