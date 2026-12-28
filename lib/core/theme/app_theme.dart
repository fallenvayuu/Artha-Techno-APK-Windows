import 'package:flutter/material.dart';

import 'liquid_glass_theme.dart';

/// Tema Material 3 bersih dan mudah dipakai satu tangan untuk CV Artha Techno.
///
/// Tahap 1 PRD Liquid Glass Biru Laut:
/// - [lightTheme] tetap menjaga tampilan layar lama sebelum tahap 3, namun
///   sudah mendaftarkan [LiquidGlassTheme] sebagai `ThemeExtension`.
/// - [liquidLightTheme] dan [liquidDarkTheme] menyediakan tema penuh Liquid
///   Glass (mode terang/gelap, slider kejernihan kaca, dan mode hemat).
class AppTheme {
  AppTheme._();

  static const Color seedColor = Color(0xFF0F4C81); // Biru teknis elegan
  static const Color successColor = Color(0xFF15803D);
  static const Color warningColor = Color(0xFFB45309);
  static const Color dangerColor = Color(0xFFB91C1C);

  static ThemeData lightTheme() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: seedColor,
      brightness: Brightness.light,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: const Color(0xFFF5F7FA),
      extensions: [LiquidGlassTheme.light()],
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 1,
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        titleTextStyle: TextStyle(
          fontSize: 19,
          fontWeight: FontWeight.w700,
          color: colorScheme.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.6),
          ),
        ),
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surface,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.primary, width: 1.8),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 68,
        indicatorColor: colorScheme.primaryContainer,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: colorScheme.primary,
            );
          }
          return TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: colorScheme.onSurfaceVariant,
          );
        }),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }

  /// Tema penuh Liquid Glass Biru Laut — mode terang.
  static ThemeData liquidLightTheme({
    double clarity = 0.5,
    bool powerSaving = false,
  }) {
    final glass = LiquidGlassTheme.light(
      clarity: clarity,
      powerSaving: powerSaving,
    );
    return _buildLiquidTheme(glass);
  }

  /// Tema penuh Liquid Glass Biru Laut — mode gelap.
  static ThemeData liquidDarkTheme({
    double clarity = 0.5,
    bool powerSaving = false,
  }) {
    final glass = LiquidGlassTheme.dark(
      clarity: clarity,
      powerSaving: powerSaving,
    );
    return _buildLiquidTheme(glass);
  }

  static ThemeData _buildLiquidTheme(LiquidGlassTheme glass) {
    final isDark = glass.isDark;
    final colorScheme = ColorScheme(
      brightness: glass.brightness,
      primary: glass.primaryAccent,
      onPrimary: Colors.white,
      primaryContainer: isDark
          ? glass.primaryAccentDeep.withValues(alpha: 0.6)
          : const Color(0xFFDCE8FF),
      onPrimaryContainer: glass.textPrimary,
      secondary: glass.sheenEnd,
      onSecondary: const Color(0xFF06213D),
      secondaryContainer: isDark
          ? const Color(0xFF14355E)
          : const Color(0xFFD6F7FF),
      onSecondaryContainer: glass.textPrimary,
      error: glass.danger,
      onError: Colors.white,
      errorContainer: isDark
          ? const Color(0xFF551A18)
          : const Color(0xFFFEE4E2),
      onErrorContainer: isDark ? const Color(0xFFFFD6D3) : glass.danger,
      surface: glass.fillFor(LiquidGlassTier.dense),
      onSurface: glass.textPrimary,
      surfaceContainerHighest: isDark
          ? const Color(0xFF182A66)
          : const Color(0xFFE7EFFD),
      onSurfaceVariant: glass.textSecondary,
      outline: isDark
          ? Colors.white.withValues(alpha: 0.24)
          : glass.textPrimary.withValues(alpha: 0.16),
      outlineVariant: glass.subtleDividerColor,
      shadow: glass.shadowColor,
      scrim: Colors.black.withValues(alpha: 0.45),
      inverseSurface: isDark ? const Color(0xFFEAF6FF) : const Color(0xFF0B1B4D),
      onInverseSurface:
          isDark ? const Color(0xFF0B1B4D) : const Color(0xFFEAF6FF),
      inversePrimary: glass.sheenEnd,
    );

    final baseText = TextTheme(
      headlineSmall: glass.titleStyle(),
      titleLarge: glass.titleStyle(),
      titleMedium: glass.subtitleStyle(),
      titleSmall: glass.bodyStyle(weight: FontWeight.w700),
      bodyLarge: glass.bodyStyle(weight: FontWeight.w500),
      bodyMedium: glass.bodyStyle(),
      bodySmall: glass.captionStyle(),
      labelLarge: glass.bodyStyle(weight: FontWeight.w600),
      labelMedium: glass.captionStyle(weight: FontWeight.w600),
      labelSmall: glass.captionStyle(),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: glass.brightness,
      colorScheme: colorScheme,
      fontFamily: glass.fontFamily,
      fontFamilyFallback: glass.fontFamilyFallback,
      textTheme: baseText,
      scaffoldBackgroundColor: Colors.transparent,
      extensions: [glass],
      dividerTheme: DividerThemeData(
        color: glass.subtleDividerColor,
        thickness: 1,
        space: 1,
      ),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: glass.textPrimary,
        titleTextStyle: glass.titleStyle(),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: glass.fillFor(LiquidGlassTier.medium),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(glass.cardRadius),
          side: BorderSide(color: glass.glassBorderColor),
        ),
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: glass.fillFor(LiquidGlassTier.dense),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        hintStyle: glass.bodyStyle(color: glass.textSecondary),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(glass.controlRadius),
          borderSide: BorderSide(color: glass.glassBorderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(glass.controlRadius),
          borderSide: BorderSide(
            color: isDark
                ? Colors.white.withValues(alpha: 0.18)
                : glass.textPrimary.withValues(alpha: 0.12),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(glass.controlRadius),
          borderSide: BorderSide(color: glass.sheenEnd, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(glass.controlRadius),
          borderSide: BorderSide(color: glass.danger, width: 1.4),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(glass.controlRadius),
          borderSide: BorderSide(color: glass.danger, width: 1.8),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(glass.chipRadius),
        ),
      ),
    );
  }
}
