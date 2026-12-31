import 'nota_print_model.dart';

/// Mode koneksi printer dot matrix Epson LX-300+II.
enum DotMatrixConnectionMode {
  spoolerUsb('spooler_usb', 'Spooler Windows (USB)'),
  lptDirect('lpt_direct', 'Parallel (LPT1)'),
  serialCom('serial_com', 'Serial (COM)'),
  networkShareUnc('network_share', 'Printer Share (UNC)');

  const DotMatrixConnectionMode(this.code, this.label);
  final String code;
  final String label;

  static DotMatrixConnectionMode fromCode(String? code) =>
      DotMatrixConnectionMode.values.firstWhere(
        (e) => e.code == code,
        orElse: () => DotMatrixConnectionMode.spoolerUsb,
      );
}

/// Mode mesin cetak sesuai FR-03 PRD.
enum DotMatrixEngineMode {
  rawEscpHybrid('raw_escp', 'Mode A: RAW ESC/P Hybrid (Rekomendasi)'),
  gdiFallback('gdi', 'Mode B: Windows GDI (Bitmap 1-bit)'),
  textOnly('text_only', 'Mode C: Text Only (Darurat)');

  const DotMatrixEngineMode(this.code, this.label);
  final String code;
  final String label;

  static DotMatrixEngineMode fromCode(String? code) =>
      DotMatrixEngineMode.values.firstWhere(
        (e) => e.code == code,
        orElse: () => DotMatrixEngineMode.rawEscpHybrid,
      );
}

/// Profil kertas continuous form (FR-02.1).
enum DotMatrixPaperProfile {
  p1Full('p1_95x11', '9½" × 11" (66 baris)', 9.5, 11.0, 66),
  p2Half('p2_95x55', '9½" × 5½" (33 baris)', 9.5, 5.5, 33),
  p3Third('p3_95x35', '9½" × 3½" (21 baris)', 9.5, 3.5, 21),
  p4Custom('p4_custom', 'Custom', 9.5, 5.5, 33);

  const DotMatrixPaperProfile(
    this.code,
    this.label,
    this.widthInches,
    this.heightInches,
    this.defaultLines6Lpi,
  );

  final String code;
  final String label;
  final double widthInches;
  final double heightInches;
  final int defaultLines6Lpi;

  static DotMatrixPaperProfile fromCode(String? code) =>
      DotMatrixPaperProfile.values.firstWhere(
        (e) => e.code == code,
        orElse: () => DotMatrixPaperProfile.p2Half,
      );
}

/// Perilaku akhir kertas setelah cetak selesai (FR-02.5).
enum DotMatrixEndBehavior {
  formFeed('form_feed', 'Form Feed ke form berikutnya'),
  tearOff('tear_off', 'Posisi Tear-Off'),
  none('none', 'Tidak maju');

  const DotMatrixEndBehavior(this.code, this.label);
  final String code;
  final String label;

  static DotMatrixEndBehavior fromCode(String? code) =>
      DotMatrixEndBehavior.values.firstWhere(
        (e) => e.code == code,
        orElse: () => DotMatrixEndBehavior.formFeed,
      );
}

/// Kerapatan baris vertikal (FR-02.6).
enum DotMatrixLpi {
  lpi6('6', '6 LPI (Standar)', 6),
  lpi8('8', '8 LPI (Rapat)', 8);

  const DotMatrixLpi(this.code, this.label, this.value);
  final String code;
  final String label;
  final int value;

  static DotMatrixLpi fromCode(String? code) => DotMatrixLpi.values.firstWhere(
        (e) => e.code == code,
        orElse: () => DotMatrixLpi.lpi6,
      );
}

/// Algoritma dithering konversi logo ke 1-bit (FR-04.2).
enum DotMatrixDitherAlgo {
  threshold('threshold', 'Threshold'),
  floydSteinberg('floyd_steinberg', 'Floyd–Steinberg'),
  bayer4x4('bayer_4x4', 'Ordered Bayer 4×4 (Default)'),
  atkinson('atkinson', 'Atkinson');

  const DotMatrixDitherAlgo(this.code, this.label);
  final String code;
  final String label;

  static DotMatrixDitherAlgo fromCode(String? code) =>
      DotMatrixDitherAlgo.values.firstWhere(
        (e) => e.code == code,
        orElse: () => DotMatrixDitherAlgo.bayer4x4,
      );
}

/// Mode kualitas bit-image `ESC * m` (FR-04.5 & §9.4).
enum DotMatrixLogoQuality {
  fast60('fast_60', 'Cepat (60 dpi)', 0, 60, false, false),
  normal120('normal_120', 'Normal (120 dpi)', 1, 120, false, false),
  highSpeed120(
    'hs_120',
    'High-Speed (120 dpi, filter dot)',
    2,
    120,
    true,
    false,
  ),
  fine240('fine_240', 'Halus (240 dpi)', 3, 240, true, false),
  ribbonSaver('ribbon_saver', 'Hemat Pita (<=50% densitas)', 1, 120, false, true);

  const DotMatrixLogoQuality(
    this.code,
    this.label,
    this.escpMode,
    this.dpiHorizontal,
    this.filterAdjacentDots,
    this.isRibbonSaver,
  );

  final String code;
  final String label;
  final int escpMode;
  final int dpiHorizontal;
  final bool filterAdjacentDots;
  final bool isRibbonSaver;

  static DotMatrixLogoQuality fromCode(String? code) =>
      DotMatrixLogoQuality.values.firstWhere(
        (e) => e.code == code,
        orElse: () => DotMatrixLogoQuality.normal120,
      );
}

/// Posisi horizontal logo pada header nota.
enum DotMatrixLogoAlign {
  left('left', 'Kiri'),
  center('center', 'Tengah'),
  right('right', 'Kanan');

  const DotMatrixLogoAlign(this.code, this.label);
  final String code;
  final String label;

  static DotMatrixLogoAlign fromCode(String? code) =>
      DotMatrixLogoAlign.values.firstWhere(
        (e) => e.code == code,
        orElse: () => DotMatrixLogoAlign.left,
      );
}

/// Susunan header logo: L1 di atas header (MVP), L2 samping kiri + teks kanan (Fase 2).
enum DotMatrixLogoLayout {
  l1Top('l1_top', 'L1: Logo di atas header (Stabil)'),
  l2SideBySide('l2_side', 'L2: Logo kiri, teks kanan (Pass Scheduler)');

  const DotMatrixLogoLayout(this.code, this.label);
  final String code;
  final String label;

  static DotMatrixLogoLayout fromCode(String? code) =>
      DotMatrixLogoLayout.values.firstWhere(
        (e) => e.code == code,
        orElse: () => DotMatrixLogoLayout.l1Top,
      );
}

/// Status job antrean cetak persisten (FR-07 / FR-08).
enum DotMatrixJobStatus {
  queued('queued', 'Antre'),
  printing('printing', 'Mencetak'),
  sent('sent', 'Terkirim'),
  failed('failed', 'Gagal'),
  cancelled('cancelled', 'Dibatalkan'),
  unconfirmed('unconfirmed', 'Belum Dikonfirmasi');

  const DotMatrixJobStatus(this.code, this.label);
  final String code;
  final String label;

  static DotMatrixJobStatus fromCode(String? code) =>
      DotMatrixJobStatus.values.firstWhere(
        (e) => e.code == code,
        orElse: () => DotMatrixJobStatus.queued,
      );
}

/// Prioritas antrean: Nota > Cetak Ulang > Tes Cetak (FR-07).
enum DotMatrixJobPriority {
  nota(1),
  reprint(2),
  testPrint(3);

  const DotMatrixJobPriority(this.rank);
  final int rank;
}

/// Pengaturan printer dot matrix Epson LX-300+II per workstation.
class DotMatrixSettings {
  const DotMatrixSettings({
    this.connectionMode = DotMatrixConnectionMode.spoolerUsb,
    this.engineMode = DotMatrixEngineMode.rawEscpHybrid,
    this.preferredPrinterName = 'EPSON LX-300+II ESC/P',
    this.prefixMatch = true,
    this.lptPort = 'LPT1',
    this.serialPort = 'COM1',
    this.serialBaudRate = 9600,
    this.serialDataBits = 8,
    this.serialParity = 'none',
    this.serialStopBits = 1,
    this.serialFlowControl = 'xon_xoff',
    this.uncSharePath = '',
    this.backupPrinterName = '',
    this.autoFailover = false,
    this.paperProfile = DotMatrixPaperProfile.p2Half,
    this.customWidthInches = 9.5,
    this.customHeightInches = 5.5,
    this.lpi = DotMatrixLpi.lpi6,
    this.copies = 3,
    this.autoDoubleStrikeOnMultiCopy = true,
    this.marginTopMm = 0.0,
    this.marginLeftMm = 0.0,
    this.marginRightMm = 0.0,
    this.tofOffsetVerticalMm = 0.0,
    this.tofOffsetHorizontalMm = 0.0,
    this.skipPerforationLines = 0,
    this.endBehavior = DotMatrixEndBehavior.formFeed,
    this.enableLogo = true,
    this.logoPreprinted = false,
    this.customLogoPath = '',
    this.logoWidthMm = 40.0,
    this.logoHeightMm = 17.0,
    this.logoAlign = DotMatrixLogoAlign.left,
    this.logoLayout = DotMatrixLogoLayout.l1Top,
    this.logoQuality = DotMatrixLogoQuality.normal120,
    this.logoDither = DotMatrixDitherAlgo.bayer4x4,
    this.logoContrast = 10,
    this.logoBrightness = 0,
    this.invertLightLogo = true,
    this.printLogoAllPages = true,
    this.companyName = 'ARTHA TECHNO, CV',
    this.companyAddress = 'Jl. Dr. Wahidin Sudirohusodo No. 28',
    this.companyPhone = '',
    this.companyNpwp = '',
    this.branchLocation = 'UTAMA',
    this.showCodeColumn = true,
    this.showDiscountColumn = true,
    this.showUnitColumn = false,
    this.showPpn = false,
    this.ppnPercent = 11.0,
    this.footerNote =
        'Barang yang sudah dibeli tidak dapat ditukar / dikembalikan.',
    this.warrantyNote = 'Garansi servis 7 hari sejak tanggal nota.',
    this.showSignature = true,
    this.confirmAfterPrint = false,
    this.saveDebugPrnDump = false,
    this.historyRetentionDays = 90,
  });

  final DotMatrixConnectionMode connectionMode;
  final DotMatrixEngineMode engineMode;
  final String preferredPrinterName;
  final bool prefixMatch;
  final String lptPort;
  final String serialPort;
  final int serialBaudRate;
  final int serialDataBits;
  final String serialParity; // none | odd | even
  final int serialStopBits; // 1 | 2
  final String serialFlowControl; // none | xon_xoff | dtr
  final String uncSharePath;
  final String backupPrinterName;
  final bool autoFailover;

  final DotMatrixPaperProfile paperProfile;
  final double customWidthInches;
  final double customHeightInches;
  final DotMatrixLpi lpi;
  final int copies; // 1..4
  final bool autoDoubleStrikeOnMultiCopy;
  final double marginTopMm;
  final double marginLeftMm;
  final double marginRightMm;
  final double tofOffsetVerticalMm;
  final double tofOffsetHorizontalMm;
  final int skipPerforationLines;
  final DotMatrixEndBehavior endBehavior;

  final bool enableLogo;
  final bool logoPreprinted;
  final String customLogoPath;
  final double logoWidthMm; // default 40, maks 80
  final double logoHeightMm; // default 17, maks 34
  final DotMatrixLogoAlign logoAlign;
  final DotMatrixLogoLayout logoLayout;
  final DotMatrixLogoQuality logoQuality;
  final DotMatrixDitherAlgo logoDither;
  final int logoContrast; // -50..+50, default +10
  final int logoBrightness; // -50..+50
  final bool invertLightLogo;
  final bool printLogoAllPages;

  final String companyName;
  final String companyAddress;
  final String companyPhone;
  final String companyNpwp;
  final String branchLocation;
  final bool showCodeColumn;
  final bool showDiscountColumn;
  final bool showUnitColumn;
  final bool showPpn;
  final double ppnPercent;
  final String footerNote;
  final String warrantyNote;
  final bool showSignature;
  final bool confirmAfterPrint;
  final bool saveDebugPrnDump;
  final int historyRetentionDays;

  double get effectiveHeightInches => paperProfile == DotMatrixPaperProfile.p4Custom
      ? customHeightInches.clamp(2.0, 14.0)
      : paperProfile.heightInches;

  double get effectiveWidthInches => paperProfile == DotMatrixPaperProfile.p4Custom
      ? customWidthInches.clamp(4.0, 10.0)
      : paperProfile.widthInches;

  int get formLines => (effectiveHeightInches * lpi.value).round().clamp(12, 112);

  bool get shouldUseDoubleStrike => autoDoubleStrikeOnMultiCopy && copies >= 3;

  double get effectiveLogoWidthMm => logoWidthMm.clamp(10.0, 80.0);
  double get effectiveLogoHeightMm => logoHeightMm.clamp(8.0, 34.0);

  DotMatrixSettings copyWith({
    DotMatrixConnectionMode? connectionMode,
    DotMatrixEngineMode? engineMode,
    String? preferredPrinterName,
    bool? prefixMatch,
    String? lptPort,
    String? serialPort,
    int? serialBaudRate,
    int? serialDataBits,
    String? serialParity,
    int? serialStopBits,
    String? serialFlowControl,
    String? uncSharePath,
    String? backupPrinterName,
    bool? autoFailover,
    DotMatrixPaperProfile? paperProfile,
    double? customWidthInches,
    double? customHeightInches,
    DotMatrixLpi? lpi,
    int? copies,
    bool? autoDoubleStrikeOnMultiCopy,
    double? marginTopMm,
    double? marginLeftMm,
    double? marginRightMm,
    double? tofOffsetVerticalMm,
    double? tofOffsetHorizontalMm,
    int? skipPerforationLines,
    DotMatrixEndBehavior? endBehavior,
    bool? enableLogo,
    bool? logoPreprinted,
    String? customLogoPath,
    double? logoWidthMm,
    double? logoHeightMm,
    DotMatrixLogoAlign? logoAlign,
    DotMatrixLogoLayout? logoLayout,
    DotMatrixLogoQuality? logoQuality,
    DotMatrixDitherAlgo? logoDither,
    int? logoContrast,
    int? logoBrightness,
    bool? invertLightLogo,
    bool? printLogoAllPages,
    String? companyName,
    String? companyAddress,
    String? companyPhone,
    String? companyNpwp,
    String? branchLocation,
    bool? showCodeColumn,
    bool? showDiscountColumn,
    bool? showUnitColumn,
    bool? showPpn,
    double? ppnPercent,
    String? footerNote,
    String? warrantyNote,
    bool? showSignature,
    bool? confirmAfterPrint,
    bool? saveDebugPrnDump,
    int? historyRetentionDays,
  }) {
    return DotMatrixSettings(
      connectionMode: connectionMode ?? this.connectionMode,
      engineMode: engineMode ?? this.engineMode,
      preferredPrinterName: preferredPrinterName ?? this.preferredPrinterName,
      prefixMatch: prefixMatch ?? this.prefixMatch,
      lptPort: lptPort ?? this.lptPort,
      serialPort: serialPort ?? this.serialPort,
      serialBaudRate: serialBaudRate ?? this.serialBaudRate,
      serialDataBits: serialDataBits ?? this.serialDataBits,
      serialParity: serialParity ?? this.serialParity,
      serialStopBits: serialStopBits ?? this.serialStopBits,
      serialFlowControl: serialFlowControl ?? this.serialFlowControl,
      uncSharePath: uncSharePath ?? this.uncSharePath,
      backupPrinterName: backupPrinterName ?? this.backupPrinterName,
      autoFailover: autoFailover ?? this.autoFailover,
      paperProfile: paperProfile ?? this.paperProfile,
      customWidthInches: customWidthInches ?? this.customWidthInches,
      customHeightInches: customHeightInches ?? this.customHeightInches,
      lpi: lpi ?? this.lpi,
      copies: (copies ?? this.copies).clamp(1, 4),
      autoDoubleStrikeOnMultiCopy:
          autoDoubleStrikeOnMultiCopy ?? this.autoDoubleStrikeOnMultiCopy,
      marginTopMm: marginTopMm ?? this.marginTopMm,
      marginLeftMm: marginLeftMm ?? this.marginLeftMm,
      marginRightMm: marginRightMm ?? this.marginRightMm,
      tofOffsetVerticalMm: tofOffsetVerticalMm ?? this.tofOffsetVerticalMm,
      tofOffsetHorizontalMm:
          tofOffsetHorizontalMm ?? this.tofOffsetHorizontalMm,
      skipPerforationLines: skipPerforationLines ?? this.skipPerforationLines,
      endBehavior: endBehavior ?? this.endBehavior,
      enableLogo: enableLogo ?? this.enableLogo,
      logoPreprinted: logoPreprinted ?? this.logoPreprinted,
      customLogoPath: customLogoPath ?? this.customLogoPath,
      logoWidthMm: logoWidthMm ?? this.logoWidthMm,
      logoHeightMm: logoHeightMm ?? this.logoHeightMm,
      logoAlign: logoAlign ?? this.logoAlign,
      logoLayout: logoLayout ?? this.logoLayout,
      logoQuality: logoQuality ?? this.logoQuality,
      logoDither: logoDither ?? this.logoDither,
      logoContrast: (logoContrast ?? this.logoContrast).clamp(-50, 50),
      logoBrightness: (logoBrightness ?? this.logoBrightness).clamp(-50, 50),
      invertLightLogo: invertLightLogo ?? this.invertLightLogo,
      printLogoAllPages: printLogoAllPages ?? this.printLogoAllPages,
      companyName: companyName ?? this.companyName,
      companyAddress: companyAddress ?? this.companyAddress,
      companyPhone: companyPhone ?? this.companyPhone,
      companyNpwp: companyNpwp ?? this.companyNpwp,
      branchLocation: branchLocation ?? this.branchLocation,
      showCodeColumn: showCodeColumn ?? this.showCodeColumn,
      showDiscountColumn: showDiscountColumn ?? this.showDiscountColumn,
      showUnitColumn: showUnitColumn ?? this.showUnitColumn,
      showPpn: showPpn ?? this.showPpn,
      ppnPercent: ppnPercent ?? this.ppnPercent,
      footerNote: footerNote ?? this.footerNote,
      warrantyNote: warrantyNote ?? this.warrantyNote,
      showSignature: showSignature ?? this.showSignature,
      confirmAfterPrint: confirmAfterPrint ?? this.confirmAfterPrint,
      saveDebugPrnDump: saveDebugPrnDump ?? this.saveDebugPrnDump,
      historyRetentionDays: historyRetentionDays ?? this.historyRetentionDays,
    );
  }

  Map<String, dynamic> toJson() => {
        'connectionMode': connectionMode.code,
        'engineMode': engineMode.code,
        'preferredPrinterName': preferredPrinterName,
        'prefixMatch': prefixMatch,
        'lptPort': lptPort,
        'serialPort': serialPort,
        'serialBaudRate': serialBaudRate,
        'serialDataBits': serialDataBits,
        'serialParity': serialParity,
        'serialStopBits': serialStopBits,
        'serialFlowControl': serialFlowControl,
        'uncSharePath': uncSharePath,
        'backupPrinterName': backupPrinterName,
        'autoFailover': autoFailover,
        'paperProfile': paperProfile.code,
        'customWidthInches': customWidthInches,
        'customHeightInches': customHeightInches,
        'lpi': lpi.code,
        'copies': copies,
        'autoDoubleStrikeOnMultiCopy': autoDoubleStrikeOnMultiCopy,
        'marginTopMm': marginTopMm,
        'marginLeftMm': marginLeftMm,
        'marginRightMm': marginRightMm,
        'tofOffsetVerticalMm': tofOffsetVerticalMm,
        'tofOffsetHorizontalMm': tofOffsetHorizontalMm,
        'skipPerforationLines': skipPerforationLines,
        'endBehavior': endBehavior.code,
        'enableLogo': enableLogo,
        'logoPreprinted': logoPreprinted,
        'customLogoPath': customLogoPath,
        'logoWidthMm': logoWidthMm,
        'logoHeightMm': logoHeightMm,
        'logoAlign': logoAlign.code,
        'logoLayout': logoLayout.code,
        'logoQuality': logoQuality.code,
        'logoDither': logoDither.code,
        'logoContrast': logoContrast,
        'logoBrightness': logoBrightness,
        'invertLightLogo': invertLightLogo,
        'printLogoAllPages': printLogoAllPages,
        'companyName': companyName,
        'companyAddress': companyAddress,
        'companyPhone': companyPhone,
        'companyNpwp': companyNpwp,
        'branchLocation': branchLocation,
        'showCodeColumn': showCodeColumn,
        'showDiscountColumn': showDiscountColumn,
        'showUnitColumn': showUnitColumn,
        'showPpn': showPpn,
        'ppnPercent': ppnPercent,
        'footerNote': footerNote,
        'warrantyNote': warrantyNote,
        'showSignature': showSignature,
        'confirmAfterPrint': confirmAfterPrint,
        'saveDebugPrnDump': saveDebugPrnDump,
        'historyRetentionDays': historyRetentionDays,
      };

  factory DotMatrixSettings.fromJson(Map<String, dynamic> json) {
    bool b(String k, bool fallback) =>
        json[k] is bool ? json[k] as bool : fallback;
    double d(String k, double fallback) =>
        (json[k] as num?)?.toDouble() ?? fallback;
    int i(String k, int fallback) => (json[k] as num?)?.toInt() ?? fallback;
    String s(String k, String fallback) =>
        json[k] == null ? fallback : json[k].toString();

    return DotMatrixSettings(
      connectionMode:
          DotMatrixConnectionMode.fromCode(json['connectionMode']?.toString()),
      engineMode: DotMatrixEngineMode.fromCode(json['engineMode']?.toString()),
      preferredPrinterName:
          s('preferredPrinterName', 'EPSON LX-300+II ESC/P'),
      prefixMatch: b('prefixMatch', true),
      lptPort: s('lptPort', 'LPT1'),
      serialPort: s('serialPort', 'COM1'),
      serialBaudRate: i('serialBaudRate', 9600),
      serialDataBits: i('serialDataBits', 8),
      serialParity: s('serialParity', 'none'),
      serialStopBits: i('serialStopBits', 1),
      serialFlowControl: s('serialFlowControl', 'xon_xoff'),
      uncSharePath: s('uncSharePath', ''),
      backupPrinterName: s('backupPrinterName', ''),
      autoFailover: b('autoFailover', false),
      paperProfile:
          DotMatrixPaperProfile.fromCode(json['paperProfile']?.toString()),
      customWidthInches: d('customWidthInches', 9.5),
      customHeightInches: d('customHeightInches', 5.5),
      lpi: DotMatrixLpi.fromCode(json['lpi']?.toString()),
      copies: i('copies', 3).clamp(1, 4),
      autoDoubleStrikeOnMultiCopy: b('autoDoubleStrikeOnMultiCopy', true),
      marginTopMm: d('marginTopMm', 0.0),
      marginLeftMm: d('marginLeftMm', 0.0),
      marginRightMm: d('marginRightMm', 0.0),
      tofOffsetVerticalMm: d('tofOffsetVerticalMm', 0.0),
      tofOffsetHorizontalMm: d('tofOffsetHorizontalMm', 0.0),
      skipPerforationLines: i('skipPerforationLines', 0),
      endBehavior:
          DotMatrixEndBehavior.fromCode(json['endBehavior']?.toString()),
      enableLogo: b('enableLogo', true),
      logoPreprinted: b('logoPreprinted', false),
      customLogoPath: s('customLogoPath', ''),
      logoWidthMm: d('logoWidthMm', 40.0),
      logoHeightMm: d('logoHeightMm', 17.0),
      logoAlign: DotMatrixLogoAlign.fromCode(json['logoAlign']?.toString()),
      logoLayout: DotMatrixLogoLayout.fromCode(json['logoLayout']?.toString()),
      logoQuality:
          DotMatrixLogoQuality.fromCode(json['logoQuality']?.toString()),
      logoDither: DotMatrixDitherAlgo.fromCode(json['logoDither']?.toString()),
      logoContrast: i('logoContrast', 10),
      logoBrightness: i('logoBrightness', 0),
      invertLightLogo: b('invertLightLogo', true),
      printLogoAllPages: b('printLogoAllPages', true),
      companyName: s('companyName', 'ARTHA TECHNO, CV'),
      companyAddress:
          s('companyAddress', 'Jl. Dr. Wahidin Sudirohusodo No. 28'),
      companyPhone: s('companyPhone', ''),
      companyNpwp: s('companyNpwp', ''),
      branchLocation: s('branchLocation', 'UTAMA'),
      showCodeColumn: b('showCodeColumn', true),
      showDiscountColumn: b('showDiscountColumn', true),
      showUnitColumn: b('showUnitColumn', false),
      showPpn: b('showPpn', false),
      ppnPercent: d('ppnPercent', 11.0),
      footerNote: s(
        'footerNote',
        'Barang yang sudah dibeli tidak dapat ditukar / dikembalikan.',
      ),
      warrantyNote:
          s('warrantyNote', 'Garansi servis 7 hari sejak tanggal nota.'),
      showSignature: b('showSignature', true),
      confirmAfterPrint: b('confirmAfterPrint', false),
      saveDebugPrnDump: b('saveDebugPrnDump', false),
      historyRetentionDays: i('historyRetentionDays', 90),
    );
  }
}

/// Item antrean cetak persisten (SQLite/JSON lokal).
class DotMatrixPrintJob {
  const DotMatrixPrintJob({
    required this.id,
    required this.idempotencyKey,
    required this.docRef,
    required this.printCount,
    required this.priority,
    required this.createdAt,
    required this.status,
    required this.model,
    required this.createdBy,
    this.attempts = 0,
    this.lastError = '',
    this.printerName = '',
    this.isTestPrint = false,
  });

  final String id;
  final String idempotencyKey; // NoRef#CetakKe
  final String docRef;
  final int printCount;
  final DotMatrixJobPriority priority;
  final DateTime createdAt;
  final DotMatrixJobStatus status;
  final NotaPrintModel model;
  final String createdBy;
  final int attempts;
  final String lastError;
  final String printerName;
  final bool isTestPrint;

  DotMatrixPrintJob copyWith({
    DotMatrixJobStatus? status,
    int? attempts,
    String? lastError,
    String? printerName,
    int? printCount,
    String? idempotencyKey,
  }) {
    return DotMatrixPrintJob(
      id: id,
      idempotencyKey: idempotencyKey ?? this.idempotencyKey,
      docRef: docRef,
      printCount: printCount ?? this.printCount,
      priority: priority,
      createdAt: createdAt,
      status: status ?? this.status,
      model: model,
      createdBy: createdBy,
      attempts: attempts ?? this.attempts,
      lastError: lastError ?? this.lastError,
      printerName: printerName ?? this.printerName,
      isTestPrint: isTestPrint,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'idempotencyKey': idempotencyKey,
        'docRef': docRef,
        'printCount': printCount,
        'priority': priority.rank,
        'createdAtMs': createdAt.millisecondsSinceEpoch,
        'status': status.code,
        'model': model.toJson(),
        'createdBy': createdBy,
        'attempts': attempts,
        'lastError': lastError,
        'printerName': printerName,
        'isTestPrint': isTestPrint,
      };

  factory DotMatrixPrintJob.fromJson(Map<String, dynamic> json) {
    final rank = (json['priority'] as num?)?.toInt() ?? 1;
    final priority = DotMatrixJobPriority.values.firstWhere(
      (e) => e.rank == rank,
      orElse: () => DotMatrixJobPriority.nota,
    );
    return DotMatrixPrintJob(
      id: (json['id'] ?? '').toString(),
      idempotencyKey: (json['idempotencyKey'] ?? '').toString(),
      docRef: (json['docRef'] ?? '').toString(),
      printCount: (json['printCount'] as num?)?.toInt() ?? 1,
      priority: priority,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        (json['createdAtMs'] as num?)?.toInt() ?? 0,
      ),
      status: DotMatrixJobStatus.fromCode(json['status']?.toString()),
      model: NotaPrintModel.fromJson(
        Map<String, dynamic>.from(json['model'] as Map),
      ),
      createdBy: (json['createdBy'] ?? 'Kasir').toString(),
      attempts: (json['attempts'] as num?)?.toInt() ?? 0,
      lastError: (json['lastError'] ?? '').toString(),
      printerName: (json['printerName'] ?? '').toString(),
      isTestPrint: json['isTestPrint'] == true,
    );
  }
}

/// Catatan riwayat cetak (retensi 90 hari, FR-08).
class DotMatrixHistoryEntry {
  const DotMatrixHistoryEntry({
    required this.id,
    required this.timestamp,
    required this.docRef,
    required this.printerName,
    required this.status,
    required this.printCount,
    required this.userName,
    this.errorMessage = '',
    this.bytesSent = 0,
    this.durationMs = 0,
    this.model,
  });

  final String id;
  final DateTime timestamp;
  final String docRef;
  final String printerName;
  final DotMatrixJobStatus status;
  final int printCount;
  final String userName;
  final String errorMessage;
  final int bytesSent;
  final int durationMs;
  final NotaPrintModel? model;

  Map<String, dynamic> toJson() => {
        'id': id,
        'timestampMs': timestamp.millisecondsSinceEpoch,
        'docRef': docRef,
        'printerName': printerName,
        'status': status.code,
        'printCount': printCount,
        'userName': userName,
        'errorMessage': errorMessage,
        'bytesSent': bytesSent,
        'durationMs': durationMs,
        if (model != null) 'model': model!.toJson(),
      };

  factory DotMatrixHistoryEntry.fromJson(Map<String, dynamic> json) {
    return DotMatrixHistoryEntry(
      id: (json['id'] ?? '').toString(),
      timestamp: DateTime.fromMillisecondsSinceEpoch(
        (json['timestampMs'] as num?)?.toInt() ?? 0,
      ),
      docRef: (json['docRef'] ?? '').toString(),
      printerName: (json['printerName'] ?? '').toString(),
      status: DotMatrixJobStatus.fromCode(json['status']?.toString()),
      printCount: (json['printCount'] as num?)?.toInt() ?? 1,
      userName: (json['userName'] ?? 'Kasir').toString(),
      errorMessage: (json['errorMessage'] ?? '').toString(),
      bytesSent: (json['bytesSent'] as num?)?.toInt() ?? 0,
      durationMs: (json['durationMs'] as num?)?.toInt() ?? 0,
      model: json['model'] is Map
          ? NotaPrintModel.fromJson(
              Map<String, dynamic>.from(json['model'] as Map),
            )
          : null,
    );
  }
}

/// Catatan audit perubahan template/logo/kertas, cetak ulang, & blokir privasi.
class DotMatrixAuditEntry {
  const DotMatrixAuditEntry({
    required this.timestamp,
    required this.action,
    required this.actor,
    required this.detail,
  });

  final DateTime timestamp;
  final String action;
  final String actor;
  final String detail;

  Map<String, dynamic> toJson() => {
        'timestampMs': timestamp.millisecondsSinceEpoch,
        'action': action,
        'actor': actor,
        'detail': detail,
      };

  factory DotMatrixAuditEntry.fromJson(Map<String, dynamic> json) {
    return DotMatrixAuditEntry(
      timestamp: DateTime.fromMillisecondsSinceEpoch(
        (json['timestampMs'] as num?)?.toInt() ?? 0,
      ),
      action: (json['action'] ?? '').toString(),
      actor: (json['actor'] ?? 'Sistem').toString(),
      detail: (json['detail'] ?? '').toString(),
    );
  }
}

/// Hasil satu eksekusi cetak Epson LX-300+II.
class DotMatrixPrintResult {
  const DotMatrixPrintResult({
    required this.success,
    required this.status,
    this.jobId,
    this.printerUsed = '',
    this.usedBackup = false,
    this.bytesSent = 0,
    this.durationMs = 0,
    this.message = '',
    this.warnings = const [],
  });

  final bool success;
  final DotMatrixJobStatus status;
  final String? jobId;
  final String printerUsed;
  final bool usedBackup;
  final int bytesSent;
  final int durationMs;
  final String message;
  final List<String> warnings;
}
