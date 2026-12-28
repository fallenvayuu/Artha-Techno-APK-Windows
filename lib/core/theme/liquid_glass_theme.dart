import 'dart:ui' show FontFeature, lerpDouble;

import 'package:flutter/material.dart';

/// Tingkat ketebalan lapisan kaca sesuai PRD Liquid Glass Biru Laut.
/// - [thin]: Navigasi (55% — bar bawah HP memakai blur sigma 20; sidebar tanpa blur).
/// - [medium]: Kartu ringkasan, keypad PIN (70% — tanpa blur).
/// - [dense]: Tabel, form, baris daftar, input (90% — tanpa blur).
enum LiquidGlassTier { thin, medium, dense }

/// Design token tunggal (warna, huruf, sudut, lapisan kaca, jarak, dan animasi)
/// untuk tampilan Liquid Glass Biru Laut CV Artha Techno di HP dan Windows.
@immutable
class LiquidGlassTheme extends ThemeExtension<LiquidGlassTheme> {
  const LiquidGlassTheme({
    required this.brightness,
    required this.clarity,
    required this.powerSaving,
    required this.backgroundGradient,
    required this.primaryGradient,
    required this.sheenGradient,
    required this.primaryAccent,
    required this.primaryAccentDeep,
    required this.sheenStart,
    required this.sheenEnd,
    required this.textPrimary,
    required this.textSecondary,
    required this.danger,
    required this.glassBaseColor,
    required this.thinAlpha,
    required this.mediumAlpha,
    required this.denseAlpha,
    required this.blurSigma,
    required this.glassBorderColor,
    required this.glassTopSheenColor,
    required this.shadowColor,
    required this.shadowBlur,
    required this.shadowOffsetY,
    required this.panelRadius,
    required this.cardRadius,
    required this.controlRadius,
    required this.chipRadius,
    required this.fontFamily,
    required this.fontFamilyFallback,
    required this.titleSize,
    required this.subtitleSize,
    required this.bodySize,
    required this.captionSize,
    required this.cardGap,
    required this.cardPadding,
    required this.pagePaddingDesktop,
    required this.pagePaddingMobile,
    required this.controlHeight,
    required this.tableRowHeight,
    required this.minTouchTarget,
    required this.sidebarWidth,
    required this.bottomBarMarginBottom,
    required this.menuTransitionDuration,
    required this.activePillDuration,
    required this.detailTransitionDuration,
    required this.dialogTransitionDuration,
    required this.loginTransitionDuration,
    required this.buttonPressDuration,
    required this.cardStaggerInterval,
    required this.cardStaggerDuration,
    required this.dangerPopupDuration,
    required this.reducedMotionDuration,
    required this.pressedScale,
  });

  // ---------------------------------------------------------------------------
  // Palet tetap dari PRD UI/UX Liquid Glass Biru Laut
  // ---------------------------------------------------------------------------
  static const Color primaryBlue = Color(0xFF0052F5);
  static const Color deepOceanBlue = Color(0xFF172D9D);
  static const Color sheenCyan = Color(0xFF00E2E0);
  static const Color sheenSky = Color(0xFF01A9F2);
  static const Color dangerSolid = Color(0xFFB42318);

  // Latar terang: #FFFFFF -> #99FFFF -> #6699FF, dilembutkan 50% ke putih
  static const Color lightBgStart = Color(0xFFFFFFFF);
  static const Color lightBgMid = Color(0xFFCCFFFF); // 50% putih + #99FFFF
  static const Color lightBgEnd = Color(0xFFB3CCFF); // 50% putih + #6699FF

  // Latar gelap: #07133A -> #172D9D
  static const Color darkBgStart = Color(0xFF07133A);
  static const Color darkBgEnd = Color(0xFF172D9D);

  // Dasar isi kaca
  static const Color lightGlassBase = Color(0xFFFFFFFF);
  static const Color darkGlassBase = Color(0xFF101F52);

  // Teks
  static const Color lightTextPrimary = Color(0xFF0B1B4D);
  static const Color lightTextSecondary = Color(0xFF46557A);
  static const Color darkTextPrimary = Color(0xFFEAF6FF);
  static const Color darkTextSecondary = Color(0xFFA9BBE0);

  // Blur standar untuk bar bawah HP, header tabel menempel, dan dialog.
  // Nilai blur tidak pernah dianimasikan (konstan 20, atau 0 saat mode hemat).
  static const double defaultBlurSigma = 20.0;

  // Batas blur keras sesuai PRD.
  static const int maxBackdropFiltersPerScreen = 2;

  /// Kurva "sedikit memanjang seperti cairan" yang halus (lebih lembut dari easeOutBack).
  static const Curve liquidBackCurve = Cubic(0.34, 1.24, 0.64, 1.0);

  static const String defaultFontFamily = 'Inter';
  static const List<String> defaultFontFallback = [
    'Segoe UI',
    'Roboto',
    'sans-serif',
  ];

  /// Mengambil token dari [BuildContext], dengan fallback aman ke mode terang.
  static LiquidGlassTheme of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<LiquidGlassTheme>() ??
        (theme.brightness == Brightness.dark
            ? LiquidGlassTheme.dark()
            : LiquidGlassTheme.light());
  }

  /// Menghitung opasitas lapisan kaca dari slider "Kejernihan kaca" (0.0 bening - 1.0 pekat).
  /// Nilai default `clarity = 0.5` tepat menghasilkan 55% / 70% / 90% sesuai PRD.
  static ({double thin, double medium, double dense}) _resolveAlphas({
    required double clarity,
    required bool powerSaving,
  }) {
    if (powerSaving) {
      return (thin: 1.0, medium: 1.0, dense: 1.0);
    }
    final c = clarity.clamp(0.0, 1.0);
    // 0.0 -> 0.40 / 0.58 / 0.82 | 0.5 -> 0.55 / 0.70 / 0.90 | 1.0 -> 0.80 / 0.88 / 0.98
    final thin = c <= 0.5
        ? lerpDouble(0.40, 0.55, c * 2)!
        : lerpDouble(0.55, 0.80, (c - 0.5) * 2)!;
    final medium = c <= 0.5
        ? lerpDouble(0.58, 0.70, c * 2)!
        : lerpDouble(0.70, 0.88, (c - 0.5) * 2)!;
    final dense = c <= 0.5
        ? lerpDouble(0.82, 0.90, c * 2)!
        : lerpDouble(0.90, 0.98, (c - 0.5) * 2)!;
    return (thin: thin, medium: medium, dense: dense);
  }

  factory LiquidGlassTheme.light({
    double clarity = 0.5,
    bool powerSaving = false,
  }) {
    final alphas = _resolveAlphas(clarity: clarity, powerSaving: powerSaving);
    return LiquidGlassTheme(
      brightness: Brightness.light,
      clarity: clarity.clamp(0.0, 1.0),
      powerSaving: powerSaving,
      backgroundGradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [lightBgStart, lightBgMid, lightBgEnd],
        stops: [0.0, 0.48, 1.0],
      ),
      primaryGradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [primaryBlue, deepOceanBlue],
      ),
      sheenGradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [sheenCyan, sheenSky],
      ),
      primaryAccent: primaryBlue,
      primaryAccentDeep: deepOceanBlue,
      sheenStart: sheenCyan,
      sheenEnd: sheenSky,
      textPrimary: lightTextPrimary,
      textSecondary: lightTextSecondary,
      danger: dangerSolid,
      glassBaseColor: lightGlassBase,
      thinAlpha: alphas.thin,
      mediumAlpha: alphas.medium,
      denseAlpha: alphas.dense,
      blurSigma: powerSaving ? 0.0 : defaultBlurSigma,
      glassBorderColor: Colors.white.withValues(alpha: powerSaving ? 0.90 : 0.60),
      glassTopSheenColor:
          Colors.white.withValues(alpha: powerSaving ? 0.0 : 0.55),
      shadowColor: const Color(0xFF0052F5).withValues(alpha: 0.12),
      shadowBlur: 24,
      shadowOffsetY: 8,
      panelRadius: 24,
      cardRadius: 20,
      controlRadius: 14,
      chipRadius: 999,
      fontFamily: defaultFontFamily,
      fontFamilyFallback: defaultFontFallback,
      titleSize: 24,
      subtitleSize: 16,
      bodySize: 14,
      captionSize: 12,
      cardGap: 16,
      cardPadding: 16,
      pagePaddingDesktop: 24,
      pagePaddingMobile: 16,
      controlHeight: 44,
      tableRowHeight: 52,
      minTouchTarget: 48,
      sidebarWidth: 240,
      bottomBarMarginBottom: 12,
      menuTransitionDuration: const Duration(milliseconds: 250),
      activePillDuration: const Duration(milliseconds: 320),
      detailTransitionDuration: const Duration(milliseconds: 300),
      dialogTransitionDuration: const Duration(milliseconds: 220),
      loginTransitionDuration: const Duration(milliseconds: 350),
      buttonPressDuration: const Duration(milliseconds: 100),
      cardStaggerInterval: const Duration(milliseconds: 40),
      cardStaggerDuration: const Duration(milliseconds: 250),
      dangerPopupDuration: const Duration(milliseconds: 180),
      reducedMotionDuration: const Duration(milliseconds: 100),
      pressedScale: 0.97,
    );
  }

  factory LiquidGlassTheme.dark({
    double clarity = 0.5,
    bool powerSaving = false,
  }) {
    final alphas = _resolveAlphas(clarity: clarity, powerSaving: powerSaving);
    return LiquidGlassTheme(
      brightness: Brightness.dark,
      clarity: clarity.clamp(0.0, 1.0),
      powerSaving: powerSaving,
      backgroundGradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [darkBgStart, darkBgEnd],
      ),
      primaryGradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [primaryBlue, deepOceanBlue],
      ),
      sheenGradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [sheenCyan, sheenSky],
      ),
      primaryAccent: primaryBlue,
      primaryAccentDeep: deepOceanBlue,
      sheenStart: sheenCyan,
      sheenEnd: sheenSky,
      textPrimary: darkTextPrimary,
      textSecondary: darkTextSecondary,
      danger: dangerSolid,
      glassBaseColor: darkGlassBase,
      thinAlpha: alphas.thin,
      mediumAlpha: alphas.medium,
      denseAlpha: alphas.dense,
      blurSigma: powerSaving ? 0.0 : defaultBlurSigma,
      glassBorderColor:
          Colors.white.withValues(alpha: powerSaving ? 0.22 : 0.24),
      glassTopSheenColor:
          const Color(0xFF99FFFF).withValues(alpha: powerSaving ? 0.0 : 0.22),
      shadowColor: const Color(0xFF02081F).withValues(alpha: 0.42),
      shadowBlur: 24,
      shadowOffsetY: 8,
      panelRadius: 24,
      cardRadius: 20,
      controlRadius: 14,
      chipRadius: 999,
      fontFamily: defaultFontFamily,
      fontFamilyFallback: defaultFontFallback,
      titleSize: 24,
      subtitleSize: 16,
      bodySize: 14,
      captionSize: 12,
      cardGap: 16,
      cardPadding: 16,
      pagePaddingDesktop: 24,
      pagePaddingMobile: 16,
      controlHeight: 44,
      tableRowHeight: 52,
      minTouchTarget: 48,
      sidebarWidth: 240,
      bottomBarMarginBottom: 12,
      menuTransitionDuration: const Duration(milliseconds: 250),
      activePillDuration: const Duration(milliseconds: 320),
      detailTransitionDuration: const Duration(milliseconds: 300),
      dialogTransitionDuration: const Duration(milliseconds: 220),
      loginTransitionDuration: const Duration(milliseconds: 350),
      buttonPressDuration: const Duration(milliseconds: 100),
      cardStaggerInterval: const Duration(milliseconds: 40),
      cardStaggerDuration: const Duration(milliseconds: 250),
      dangerPopupDuration: const Duration(milliseconds: 180),
      reducedMotionDuration: const Duration(milliseconds: 100),
      pressedScale: 0.97,
    );
  }

  final Brightness brightness;
  final double clarity;
  final bool powerSaving;

  // Gradients & Colors
  final LinearGradient backgroundGradient;
  final LinearGradient primaryGradient;
  final LinearGradient sheenGradient;
  final Color primaryAccent;
  final Color primaryAccentDeep;
  final Color sheenStart;
  final Color sheenEnd;
  final Color textPrimary;
  final Color textSecondary;
  final Color danger;

  // Glass layers
  final Color glassBaseColor;
  final double thinAlpha;
  final double mediumAlpha;
  final double denseAlpha;
  final double blurSigma;
  final Color glassBorderColor;
  final Color glassTopSheenColor;
  final Color shadowColor;
  final double shadowBlur;
  final double shadowOffsetY;

  // Radii
  final double panelRadius;
  final double cardRadius;
  final double controlRadius;
  final double chipRadius;

  // Typography
  final String fontFamily;
  final List<String> fontFamilyFallback;
  final double titleSize;
  final double subtitleSize;
  final double bodySize;
  final double captionSize;

  // Spacing & Layout
  final double cardGap;
  final double cardPadding;
  final double pagePaddingDesktop;
  final double pagePaddingMobile;
  final double controlHeight;
  final double tableRowHeight;
  final double minTouchTarget;
  final double sidebarWidth;
  final double bottomBarMarginBottom;

  // Motion
  final Duration menuTransitionDuration;
  final Duration activePillDuration;
  final Duration detailTransitionDuration;
  final Duration dialogTransitionDuration;
  final Duration loginTransitionDuration;
  final Duration buttonPressDuration;
  final Duration cardStaggerInterval;
  final Duration cardStaggerDuration;
  final Duration dangerPopupDuration;
  final Duration reducedMotionDuration;
  final double pressedScale;

  bool get isDark => brightness == Brightness.dark;

  Color fillFor(LiquidGlassTier tier) {
    final alpha = switch (tier) {
      LiquidGlassTier.thin => thinAlpha,
      LiquidGlassTier.medium => mediumAlpha,
      LiquidGlassTier.dense => denseAlpha,
    };
    return glassBaseColor.withValues(alpha: alpha);
  }

  /// Warna teks status yang selalu memenuhi kontras >= 4.5:1 pada mode terang/gelap.
  Color readableStatusTextColor(Color statusColor) {
    if (!isDark) {
      return Color.lerp(statusColor, Colors.black, 0.22)!;
    }
    return Color.lerp(statusColor, Colors.white, 0.62)!;
  }

  /// Warna batas tipis untuk kontrol sekunder/garis pemisah halus.
  Color get subtleDividerColor => isDark
      ? Colors.white.withValues(alpha: 0.12)
      : lightTextPrimary.withValues(alpha: 0.08);

  /// Warna hover lembut di atas permukaan kaca.
  Color get hoverOverlayColor => isDark
      ? Colors.white.withValues(alpha: 0.08)
      : primaryBlue.withValues(alpha: 0.06);

  /// Warna baris/item terpilih (bukan pill aktif utama).
  Color get selectedTintColor => isDark
      ? sheenSky.withValues(alpha: 0.18)
      : primaryBlue.withValues(alpha: 0.09);

  /// Bayangan kaca biru laut standar (blur 24, turun 8).
  List<BoxShadow> get glassShadows => powerSaving
      ? [
          BoxShadow(
            color: shadowColor.withValues(alpha: isDark ? 0.28 : 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ]
      : [
          BoxShadow(
            color: shadowColor,
            blurRadius: shadowBlur,
            offset: Offset(0, shadowOffsetY),
          ),
        ];

  /// Dekorasi kaca siap pakai tanpa blur (untuk sidebar, kartu, input, baris daftar).
  BoxDecoration glassDecoration({
    LiquidGlassTier tier = LiquidGlassTier.medium,
    double? radius,
    bool showShadow = true,
    Color? borderColor,
    double borderWidth = 1.0,
    Color? overrideColor,
  }) {
    final effectiveRadius = radius ?? cardRadius;
    return BoxDecoration(
      color: overrideColor ?? fillFor(tier),
      borderRadius: BorderRadius.circular(effectiveRadius),
      border: Border.all(
        color: borderColor ?? glassBorderColor,
        width: borderWidth,
      ),
      boxShadow: showShadow ? glassShadows : null,
    );
  }

  /// Mengembalikan durasi yang mengikuti preferensi sistem "kurangi gerak" (100 ms).
  Duration motionDuration(BuildContext context, Duration normal) {
    return MediaQuery.disableAnimationsOf(context)
        ? reducedMotionDuration
        : normal;
  }

  /// Mengembalikan kurva gerak yang menghormati preferensi sistem "kurangi gerak".
  Curve motionCurve(BuildContext context, Curve normal) {
    return MediaQuery.disableAnimationsOf(context) ? Curves.easeOut : normal;
  }

  TextStyle titleStyle({Color? color, FontWeight weight = FontWeight.w700}) {
    return TextStyle(
      fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback,
      fontSize: titleSize,
      height: 1.25,
      letterSpacing: -0.3,
      fontWeight: weight,
      color: color ?? textPrimary,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  TextStyle subtitleStyle({Color? color, FontWeight weight = FontWeight.w600}) {
    return TextStyle(
      fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback,
      fontSize: subtitleSize,
      height: 1.35,
      letterSpacing: -0.1,
      fontWeight: weight,
      color: color ?? textPrimary,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  TextStyle bodyStyle({Color? color, FontWeight weight = FontWeight.w400}) {
    return TextStyle(
      fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback,
      fontSize: bodySize,
      height: 1.45,
      fontWeight: weight,
      color: color ?? textPrimary,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  TextStyle captionStyle({Color? color, FontWeight weight = FontWeight.w500}) {
    return TextStyle(
      fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback,
      fontSize: captionSize,
      height: 1.35,
      fontWeight: weight,
      color: color ?? textSecondary,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  TextStyle statStyle({
    Color? color,
    double size = 28,
    FontWeight weight = FontWeight.w800,
  }) {
    return TextStyle(
      fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback,
      fontSize: size,
      height: 1.15,
      letterSpacing: -0.4,
      fontWeight: weight,
      color: color ?? textPrimary,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  @override
  LiquidGlassTheme copyWith({
    Brightness? brightness,
    double? clarity,
    bool? powerSaving,
    LinearGradient? backgroundGradient,
    LinearGradient? primaryGradient,
    LinearGradient? sheenGradient,
    Color? primaryAccent,
    Color? primaryAccentDeep,
    Color? sheenStart,
    Color? sheenEnd,
    Color? textPrimary,
    Color? textSecondary,
    Color? danger,
    Color? glassBaseColor,
    double? thinAlpha,
    double? mediumAlpha,
    double? denseAlpha,
    double? blurSigma,
    Color? glassBorderColor,
    Color? glassTopSheenColor,
    Color? shadowColor,
    double? shadowBlur,
    double? shadowOffsetY,
    double? panelRadius,
    double? cardRadius,
    double? controlRadius,
    double? chipRadius,
    String? fontFamily,
    List<String>? fontFamilyFallback,
    double? titleSize,
    double? subtitleSize,
    double? bodySize,
    double? captionSize,
    double? cardGap,
    double? cardPadding,
    double? pagePaddingDesktop,
    double? pagePaddingMobile,
    double? controlHeight,
    double? tableRowHeight,
    double? minTouchTarget,
    double? sidebarWidth,
    double? bottomBarMarginBottom,
    Duration? menuTransitionDuration,
    Duration? activePillDuration,
    Duration? detailTransitionDuration,
    Duration? dialogTransitionDuration,
    Duration? loginTransitionDuration,
    Duration? buttonPressDuration,
    Duration? cardStaggerInterval,
    Duration? cardStaggerDuration,
    Duration? dangerPopupDuration,
    Duration? reducedMotionDuration,
    double? pressedScale,
  }) {
    return LiquidGlassTheme(
      brightness: brightness ?? this.brightness,
      clarity: clarity ?? this.clarity,
      powerSaving: powerSaving ?? this.powerSaving,
      backgroundGradient: backgroundGradient ?? this.backgroundGradient,
      primaryGradient: primaryGradient ?? this.primaryGradient,
      sheenGradient: sheenGradient ?? this.sheenGradient,
      primaryAccent: primaryAccent ?? this.primaryAccent,
      primaryAccentDeep: primaryAccentDeep ?? this.primaryAccentDeep,
      sheenStart: sheenStart ?? this.sheenStart,
      sheenEnd: sheenEnd ?? this.sheenEnd,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      danger: danger ?? this.danger,
      glassBaseColor: glassBaseColor ?? this.glassBaseColor,
      thinAlpha: thinAlpha ?? this.thinAlpha,
      mediumAlpha: mediumAlpha ?? this.mediumAlpha,
      denseAlpha: denseAlpha ?? this.denseAlpha,
      blurSigma: blurSigma ?? this.blurSigma,
      glassBorderColor: glassBorderColor ?? this.glassBorderColor,
      glassTopSheenColor: glassTopSheenColor ?? this.glassTopSheenColor,
      shadowColor: shadowColor ?? this.shadowColor,
      shadowBlur: shadowBlur ?? this.shadowBlur,
      shadowOffsetY: shadowOffsetY ?? this.shadowOffsetY,
      panelRadius: panelRadius ?? this.panelRadius,
      cardRadius: cardRadius ?? this.cardRadius,
      controlRadius: controlRadius ?? this.controlRadius,
      chipRadius: chipRadius ?? this.chipRadius,
      fontFamily: fontFamily ?? this.fontFamily,
      fontFamilyFallback: fontFamilyFallback ?? this.fontFamilyFallback,
      titleSize: titleSize ?? this.titleSize,
      subtitleSize: subtitleSize ?? this.subtitleSize,
      bodySize: bodySize ?? this.bodySize,
      captionSize: captionSize ?? this.captionSize,
      cardGap: cardGap ?? this.cardGap,
      cardPadding: cardPadding ?? this.cardPadding,
      pagePaddingDesktop: pagePaddingDesktop ?? this.pagePaddingDesktop,
      pagePaddingMobile: pagePaddingMobile ?? this.pagePaddingMobile,
      controlHeight: controlHeight ?? this.controlHeight,
      tableRowHeight: tableRowHeight ?? this.tableRowHeight,
      minTouchTarget: minTouchTarget ?? this.minTouchTarget,
      sidebarWidth: sidebarWidth ?? this.sidebarWidth,
      bottomBarMarginBottom:
          bottomBarMarginBottom ?? this.bottomBarMarginBottom,
      menuTransitionDuration:
          menuTransitionDuration ?? this.menuTransitionDuration,
      activePillDuration: activePillDuration ?? this.activePillDuration,
      detailTransitionDuration:
          detailTransitionDuration ?? this.detailTransitionDuration,
      dialogTransitionDuration:
          dialogTransitionDuration ?? this.dialogTransitionDuration,
      loginTransitionDuration:
          loginTransitionDuration ?? this.loginTransitionDuration,
      buttonPressDuration: buttonPressDuration ?? this.buttonPressDuration,
      cardStaggerInterval: cardStaggerInterval ?? this.cardStaggerInterval,
      cardStaggerDuration: cardStaggerDuration ?? this.cardStaggerDuration,
      dangerPopupDuration: dangerPopupDuration ?? this.dangerPopupDuration,
      reducedMotionDuration:
          reducedMotionDuration ?? this.reducedMotionDuration,
      pressedScale: pressedScale ?? this.pressedScale,
    );
  }

  @override
  LiquidGlassTheme lerp(covariant ThemeExtension<LiquidGlassTheme>? other, double t) {
    if (other is! LiquidGlassTheme) return this;
    return LiquidGlassTheme(
      brightness: t < 0.5 ? brightness : other.brightness,
      clarity: lerpDouble(clarity, other.clarity, t)!,
      powerSaving: t < 0.5 ? powerSaving : other.powerSaving,
      backgroundGradient:
          LinearGradient.lerp(backgroundGradient, other.backgroundGradient, t)!,
      primaryGradient:
          LinearGradient.lerp(primaryGradient, other.primaryGradient, t)!,
      sheenGradient:
          LinearGradient.lerp(sheenGradient, other.sheenGradient, t)!,
      primaryAccent: Color.lerp(primaryAccent, other.primaryAccent, t)!,
      primaryAccentDeep:
          Color.lerp(primaryAccentDeep, other.primaryAccentDeep, t)!,
      sheenStart: Color.lerp(sheenStart, other.sheenStart, t)!,
      sheenEnd: Color.lerp(sheenEnd, other.sheenEnd, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      glassBaseColor: Color.lerp(glassBaseColor, other.glassBaseColor, t)!,
      thinAlpha: lerpDouble(thinAlpha, other.thinAlpha, t)!,
      mediumAlpha: lerpDouble(mediumAlpha, other.mediumAlpha, t)!,
      denseAlpha: lerpDouble(denseAlpha, other.denseAlpha, t)!,
      // Nilai blur tidak dianimasikan sesuai PRD performa.
      blurSigma: t < 0.5 ? blurSigma : other.blurSigma,
      glassBorderColor: Color.lerp(glassBorderColor, other.glassBorderColor, t)!,
      glassTopSheenColor:
          Color.lerp(glassTopSheenColor, other.glassTopSheenColor, t)!,
      shadowColor: Color.lerp(shadowColor, other.shadowColor, t)!,
      shadowBlur: lerpDouble(shadowBlur, other.shadowBlur, t)!,
      shadowOffsetY: lerpDouble(shadowOffsetY, other.shadowOffsetY, t)!,
      panelRadius: lerpDouble(panelRadius, other.panelRadius, t)!,
      cardRadius: lerpDouble(cardRadius, other.cardRadius, t)!,
      controlRadius: lerpDouble(controlRadius, other.controlRadius, t)!,
      chipRadius: lerpDouble(chipRadius, other.chipRadius, t)!,
      fontFamily: t < 0.5 ? fontFamily : other.fontFamily,
      fontFamilyFallback:
          t < 0.5 ? fontFamilyFallback : other.fontFamilyFallback,
      titleSize: lerpDouble(titleSize, other.titleSize, t)!,
      subtitleSize: lerpDouble(subtitleSize, other.subtitleSize, t)!,
      bodySize: lerpDouble(bodySize, other.bodySize, t)!,
      captionSize: lerpDouble(captionSize, other.captionSize, t)!,
      cardGap: lerpDouble(cardGap, other.cardGap, t)!,
      cardPadding: lerpDouble(cardPadding, other.cardPadding, t)!,
      pagePaddingDesktop:
          lerpDouble(pagePaddingDesktop, other.pagePaddingDesktop, t)!,
      pagePaddingMobile:
          lerpDouble(pagePaddingMobile, other.pagePaddingMobile, t)!,
      controlHeight: lerpDouble(controlHeight, other.controlHeight, t)!,
      tableRowHeight: lerpDouble(tableRowHeight, other.tableRowHeight, t)!,
      minTouchTarget: lerpDouble(minTouchTarget, other.minTouchTarget, t)!,
      sidebarWidth: lerpDouble(sidebarWidth, other.sidebarWidth, t)!,
      bottomBarMarginBottom:
          lerpDouble(bottomBarMarginBottom, other.bottomBarMarginBottom, t)!,
      menuTransitionDuration:
          t < 0.5 ? menuTransitionDuration : other.menuTransitionDuration,
      activePillDuration:
          t < 0.5 ? activePillDuration : other.activePillDuration,
      detailTransitionDuration:
          t < 0.5 ? detailTransitionDuration : other.detailTransitionDuration,
      dialogTransitionDuration:
          t < 0.5 ? dialogTransitionDuration : other.dialogTransitionDuration,
      loginTransitionDuration:
          t < 0.5 ? loginTransitionDuration : other.loginTransitionDuration,
      buttonPressDuration:
          t < 0.5 ? buttonPressDuration : other.buttonPressDuration,
      cardStaggerInterval:
          t < 0.5 ? cardStaggerInterval : other.cardStaggerInterval,
      cardStaggerDuration:
          t < 0.5 ? cardStaggerDuration : other.cardStaggerDuration,
      dangerPopupDuration:
          t < 0.5 ? dangerPopupDuration : other.dangerPopupDuration,
      reducedMotionDuration:
          t < 0.5 ? reducedMotionDuration : other.reducedMotionDuration,
      pressedScale: lerpDouble(pressedScale, other.pressedScale, t)!,
    );
  }
}

/// Latar gradasi Liquid Glass Biru Laut dengan [BackdropGroup] opsional agar
/// maksimal 2 permukaan blur berbagi satu pembacaan latar.
class LiquidGlassBackdrop extends StatelessWidget {
  const LiquidGlassBackdrop({
    super.key,
    required this.child,
    this.useBackdropGroup = true,
  });

  final Widget child;
  final bool useBackdropGroup;

  @override
  Widget build(BuildContext context) {
    final glass = LiquidGlassTheme.of(context);
    final painted = DecoratedBox(
      decoration: BoxDecoration(
        gradient: glass.backgroundGradient,
      ),
      child: child,
    );

    if (!useBackdropGroup || glass.powerSaving) {
      return painted;
    }
    return BackdropGroup(child: painted);
  }
}

/// Kilau tipis di sisi atas panel/kartu kaca (tanpa BackdropFilter).
class GlassTopSheen extends StatelessWidget {
  const GlassTopSheen({
    super.key,
    required this.radius,
    this.height = 18,
  });

  final double radius;
  final double height;

  @override
  Widget build(BuildContext context) {
    final glass = LiquidGlassTheme.of(context);
    if (glass.powerSaving) return const SizedBox.shrink();

    return IgnorePointer(
      child: Align(
        alignment: Alignment.topCenter,
        child: Container(
          height: height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.vertical(top: Radius.circular(radius)),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                glass.glassTopSheenColor,
                glass.glassTopSheenColor.withValues(alpha: 0.0),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
