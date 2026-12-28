import 'dart:math' as math;

import 'package:cv_artha_techno_stok/core/constants/app_constants.dart';
import 'package:cv_artha_techno_stok/core/theme/app_theme.dart';
import 'package:cv_artha_techno_stok/core/theme/liquid_glass_theme.dart';
import 'package:cv_artha_techno_stok/core/utils/service_alarm_helper.dart';
import 'package:cv_artha_techno_stok/core/widgets/glass/glass.dart';
import 'package:cv_artha_techno_stok/features/theme_preview/presentation/liquid_glass_showcase_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

double _relativeLuminance(Color c) {
  double channel(double v) =>
      v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * channel(c.r) +
      0.7152 * channel(c.g) +
      0.0722 * channel(c.b);
}

double _contrastRatio(Color a, Color b) {
  final la = _relativeLuminance(a);
  final lb = _relativeLuminance(b);
  final lighter = math.max(la, lb);
  final darker = math.min(la, lb);
  return (lighter + 0.05) / (darker + 0.05);
}

Color _composite(Color fg, Color bg) => Color.alphaBlend(fg, bg);

void main() {
  group('LiquidGlassTheme tokens', () {
    test('default light and dark tokens match PRD specs', () {
      final light = LiquidGlassTheme.light();
      expect(light.thinAlpha, closeTo(0.55, 0.001));
      expect(light.mediumAlpha, closeTo(0.70, 0.001));
      expect(light.denseAlpha, closeTo(0.90, 0.001));
      expect(light.blurSigma, 20.0);
      expect(light.panelRadius, 24);
      expect(light.cardRadius, 20);
      expect(light.controlRadius, 14);
      expect(light.chipRadius, 999);
      expect(light.sidebarWidth, 240);
      expect(light.tableRowHeight, 52);
      expect(light.controlHeight, 44);
      expect(light.minTouchTarget, 48);

      final dark = LiquidGlassTheme.dark();
      expect(dark.glassBaseColor, const Color(0xFF101F52));
      expect(dark.textPrimary, const Color(0xFFEAF6FF));
      expect(dark.textSecondary, const Color(0xFFA9BBE0));
      expect(dark.blurSigma, 20.0);
    });

    test('powerSaving disables blur and turns glass fills opaque', () {
      final saving = LiquidGlassTheme.light(powerSaving: true);
      expect(saving.blurSigma, 0.0);
      expect(saving.thinAlpha, 1.0);
      expect(saving.mediumAlpha, 1.0);
      expect(saving.denseAlpha, 1.0);
    });

    test('clarity slider adjusts alphas safely without changing blur', () {
      final clear = LiquidGlassTheme.light(clarity: 0.0);
      final tinted = LiquidGlassTheme.light(clarity: 1.0);
      expect(clear.thinAlpha, lessThan(tinted.thinAlpha));
      expect(clear.mediumAlpha, lessThan(tinted.mediumAlpha));
      expect(clear.denseAlpha, lessThan(tinted.denseAlpha));
      expect(clear.blurSigma, tinted.blurSigma);
    });

    test('lerp and copyWith work cleanly', () {
      final light = LiquidGlassTheme.light();
      final dark = LiquidGlassTheme.dark();
      final mid = light.lerp(dark, 0.5);
      expect(mid.textPrimary, isNot(light.textPrimary));
      expect(mid.blurSigma, 20.0);
      expect(light.copyWith(controlRadius: 16).controlRadius, 16);
    });

    test('AppTheme registers LiquidGlassTheme extension', () {
      final existing = AppTheme.lightTheme();
      expect(existing.extension<LiquidGlassTheme>(), isNotNull);
      expect(AppTheme.liquidLightTheme().extension<LiquidGlassTheme>(), isNotNull);
      expect(AppTheme.liquidDarkTheme().extension<LiquidGlassTheme>(), isNotNull);
    });

    test('core colors satisfy WCAG AA >= 4.5:1 contrast', () {
      final light = LiquidGlassTheme.light();
      final dark = LiquidGlassTheme.dark();

      expect(_contrastRatio(Colors.white, light.primaryAccent), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(Colors.white, light.primaryAccentDeep), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(Colors.white, light.danger), greaterThanOrEqualTo(4.5));

      final lightCardSurface = _composite(
        light.fillFor(LiquidGlassTier.medium),
        LiquidGlassTheme.lightBgEnd,
      );
      expect(_contrastRatio(light.textPrimary, lightCardSurface), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(light.textSecondary, lightCardSurface), greaterThanOrEqualTo(4.5));

      final darkCardSurface = _composite(
        dark.fillFor(LiquidGlassTier.medium),
        LiquidGlassTheme.darkBgEnd,
      );
      expect(_contrastRatio(dark.textPrimary, darkCardSurface), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(dark.textSecondary, darkCardSurface), greaterThanOrEqualTo(4.5));

      for (final status in ServiceStatus.values) {
        final raw = ServiceAlarmHelper.statusColor(status);
        final lightChipBg = _composite(
          raw.withValues(alpha: 0.13),
          _composite(light.fillFor(LiquidGlassTier.dense), LiquidGlassTheme.lightBgEnd),
        );
        expect(
          _contrastRatio(light.readableStatusTextColor(raw), lightChipBg),
          greaterThanOrEqualTo(4.5),
          reason: 'Light chip contrast for ${status.label}',
        );

        final darkChipBg = _composite(
          raw.withValues(alpha: 0.24),
          _composite(dark.fillFor(LiquidGlassTier.dense), LiquidGlassTheme.darkBgStart),
        );
        expect(
          _contrastRatio(dark.readableStatusTextColor(raw), darkChipBg),
          greaterThanOrEqualTo(4.5),
          reason: 'Dark chip contrast for ${status.label}',
        );
      }
    });
  });

  group('LiquidGlassShowcasePage & blur budget', () {
    testWidgets('desktop showcase uses <= 2 BackdropFilters and no sidebar blur', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const MaterialApp(home: LiquidGlassShowcasePage()),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      final sidebarFinder = find.byType(GlassSidebar);
      expect(sidebarFinder, findsOneWidget);
      expect(
        find.descendant(
          of: sidebarFinder,
          matching: find.byType(BackdropFilter),
        ),
        findsNothing,
      );

      final blurCount = find.byType(BackdropFilter).evaluate().length;
      expect(blurCount, lessThanOrEqualTo(LiquidGlassTheme.maxBackdropFiltersPerScreen));
      expect(blurCount, 1);

      // Rapid sidebar clicks should glide directly without queuing error
      await tester.tap(find.text('Jadwal & Alarm'));
      await tester.pump(const Duration(milliseconds: 60));
      await tester.tap(find.text('Pengaturan'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);
    });

    testWidgets('mobile showcase uses <= 2 BackdropFilters', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const MaterialApp(home: LiquidGlassShowcasePage()),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(GlassBottomBar), findsOneWidget);
      final barSize = tester.getSize(find.byType(GlassBottomBar));
      expect(barSize.height, lessThanOrEqualTo(90));
      final blurCount = find.byType(BackdropFilter).evaluate().length;
      expect(blurCount, lessThanOrEqualTo(LiquidGlassTheme.maxBackdropFiltersPerScreen));
      expect(blurCount, 2);

      // Switch tab on bottom bar
      await tester.tap(find.text('Jadwal'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);
    });

    testWidgets('power saving removes all BackdropFilters on desktop and mobile', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const MaterialApp(
          home: LiquidGlassShowcasePage(initialPowerSaving: true),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(BackdropFilter), findsNothing);

      tester.view.physicalSize = const Size(390, 844);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(BackdropFilter), findsNothing);
    });

    testWidgets('empty table state renders icon, message, and action button', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const MaterialApp(
          home: LiquidGlassShowcasePage(initialShowEmptyTable: true),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Tidak ada servis yang cocok dengan filter saat ini.'), findsOneWidget);
      expect(find.text('Tampilkan Contoh'), findsOneWidget);

      await tester.ensureVisible(find.text('Tampilkan Contoh'));
      await tester.pump();
      await tester.tap(find.text('Tampilkan Contoh'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('LPTP-001'), findsWidgets);
    });
  });
}
