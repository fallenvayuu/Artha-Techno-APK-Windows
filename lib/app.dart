import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/constants/app_constants.dart';
import 'core/database/database_provider.dart';
import 'core/services/background_monitor_service.dart';
import 'core/services/cloud_sync_service.dart';
import 'core/services/notification_service.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/liquid_glass_theme.dart';
import 'core/theme/theme_settings_provider.dart';
import 'core/utils/platform_info.dart';
import 'core/widgets/app_scaffold.dart';
import 'core/widgets/glass/glass_motion.dart';
import 'features/auth/presentation/login_pin_page.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/reports/providers/reports_provider.dart';
import 'features/services/presentation/service_detail_page.dart';
import 'features/services/presentation/widgets/danger_alarm_overlay.dart';
import 'features/services/providers/windows_alarm_monitor.dart';
import 'features/splash/presentation/splash_screen.dart';

class ArthaTechnoApp extends ConsumerStatefulWidget {
  const ArthaTechnoApp({super.key});

  @override
  ConsumerState<ArthaTechnoApp> createState() => _ArthaTechnoAppState();
}

class _ArthaTechnoAppState extends ConsumerState<ArthaTechnoApp>
    with WidgetsBindingObserver {
  final _navigatorKey = GlobalKey<NavigatorState>();
  bool _splashFadingOut = false;
  bool _splashRemoved = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (PlatformInfo.isWindowsRuntime) {
      // Mulai pemantau alarm PC segera (sekali saat dibuka + tiap 30 detik),
      // termasuk sebelum user login PIN agar alarm terlewat langsung muncul.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        unawaited(ref.read(windowsAlarmMonitorProvider.notifier).start());
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && PlatformInfo.isAndroidRuntime) {
      // Pastikan notifikasi lama "Pemantau Aktif" tetap bersih tanpa pop-up permanen.
      unawaited(BackgroundMonitorService.stop());
    }
  }

  /// Menyalakan izin, menjadwalkan alarm native tepat waktu, dan listener Firebase
  /// SEGERA saat aplikasi dibuka (tanpa notifikasi "sedang memantau" permanen).
  Future<void> _bootstrapRealtimeAlerts(
    SplashProgressCallback onProgress,
  ) async {
    onProgress(0.15, 'Menyiapkan aplikasi...');
    try {
      if (PlatformInfo.isAndroidRuntime) {
        await NotificationService.instance.requestPermission();
        await BackgroundMonitorService.stop();
      }

      onProgress(0.45, 'Memuat data servis...');
      final orders = await ref.read(serviceDaoProvider).getActiveOrders();
      if (PlatformInfo.isAndroidRuntime) {
        await NotificationService.instance.syncServiceAlarms(
          orders,
          showOverdueSummary: true,
        );
      } else if (PlatformInfo.isWindowsRuntime) {
        await ref.read(windowsAlarmMonitorProvider.notifier).checkNow();
      }
      onProgress(0.72, 'Memuat data servis...');
    } catch (_) {}

    onProgress(0.84, 'Hampir selesai...');
    await ref.read(cloudSyncServiceProvider).start(
          onDataChanged: () {
            ref.invalidate(serviceReportSummaryProvider);
            if (PlatformInfo.isWindowsRuntime) {
              unawaited(
                ref.read(windowsAlarmMonitorProvider.notifier).checkNow(),
              );
            }
          },
        );
  }

  void _handleSplashCompleted() {
    if (!mounted || _splashFadingOut) return;
    setState(() => _splashFadingOut = true);
  }

  void _openServiceDetailById(int orderId) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final nav = _navigatorKey.currentState;
      if (nav == null) return;
      nav.push(
        GlassTransitions.detailRoute(
          nav.context,
          ServiceDetailPage(orderId: orderId),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    // Setelah login PIN berhasil, buka detail servis jika sebelumnya dipicu dari alarm DANGER.
    ref.listen(currentUserProvider, (prev, next) {
      if (prev == null && next != null) {
        final pendingId = ref
            .read(windowsAlarmMonitorProvider.notifier)
            .consumePendingDetailOrderId();
        if (pendingId != null) {
          _openServiceDetailById(pendingId);
        }
      }
    });

    final currentUser = ref.watch(currentUserProvider);
    final winAlarm = ref.watch(windowsAlarmMonitorProvider);
    final themeSettings = ref.watch(themeSettingsProvider);
    final activeTheme = themeSettings.darkMode
        ? AppTheme.liquidDarkTheme(
            clarity: themeSettings.glassClarity,
            powerSaving: themeSettings.powerSaving,
          )
        : AppTheme.liquidLightTheme(
            clarity: themeSettings.glassClarity,
            powerSaving: themeSettings.powerSaving,
          );
    final destination = currentUser == null
        ? const LoginPinPage(key: ValueKey('login_pin'))
        : const AppScaffold(key: ValueKey('app_scaffold'));

    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: activeTheme,
      themeMode: themeSettings.darkMode ? ThemeMode.dark : ThemeMode.light,
      locale: const Locale('id', 'ID'),
      supportedLocales: const [
        Locale('id', 'ID'),
        Locale('en', 'US'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) {
        final baseChild = LiquidGlassBackdrop(
          child: child ?? const SizedBox.shrink(),
        );
        if (!PlatformInfo.isWindowsRuntime || !winAlarm.isOverlayVisible) {
          return baseChild;
        }
        return Stack(
          fit: StackFit.expand,
          children: [
            ExcludeFocus(child: baseChild),
            DangerAlarmOverlay(
              alerts: winAlarm.activeAlerts,
              soundEnabled: winAlarm.soundEnabled,
              isTestAlarm: winAlarm.isTestAlarm,
              isLoggedIn: currentUser != null,
              onViewDetail: (alarm) async {
                final loggedIn = ref.read(currentUserProvider) != null;
                await ref
                    .read(windowsAlarmMonitorProvider.notifier)
                    .prepareOpenDetail(alarm, isLoggedIn: loggedIn);
                if (loggedIn) {
                  _openServiceDetailById(alarm.order.id);
                }
              },
              onSnoozeOne: (alarm) {
                unawaited(
                  ref
                      .read(windowsAlarmMonitorProvider.notifier)
                      .snoozeOneForOneHour(alarm),
                );
              },
              onSnoozeAll: () {
                unawaited(
                  ref
                      .read(windowsAlarmMonitorProvider.notifier)
                      .snoozeAllForOneHour(),
                );
              },
              onToggleSound: () {
                unawaited(
                  ref
                      .read(windowsAlarmMonitorProvider.notifier)
                      .setSoundEnabled(!winAlarm.soundEnabled),
                );
              },
              onDismissTest: () {
                unawaited(
                  ref
                      .read(windowsAlarmMonitorProvider.notifier)
                      .dismissTestAlarm(),
                );
              },
            ),
          ],
        );
      },
      home: Stack(
        fit: StackFit.expand,
        children: [
          ExcludeFocus(
            excluding: !_splashRemoved && !_splashFadingOut,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 350),
              switchInCurve: Curves.easeInOut,
              switchOutCurve: Curves.easeInOut,
              child: destination,
            ),
          ),
          if (!_splashRemoved)
            IgnorePointer(
              ignoring: _splashFadingOut,
              child: AnimatedOpacity(
                opacity: _splashFadingOut ? 0.0 : 1.0,
                duration: const Duration(milliseconds: 500),
                curve: Curves.easeOut,
                onEnd: () {
                  if (_splashFadingOut && mounted && !_splashRemoved) {
                    setState(() => _splashRemoved = true);
                  }
                },
                child: SplashScreen(
                  onLoad: _bootstrapRealtimeAlerts,
                  onCompleted: _handleSplashCompleted,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
