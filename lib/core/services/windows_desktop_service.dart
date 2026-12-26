import 'dart:ffi' as ffi;
import 'dart:io';

import 'package:ffi/ffi.dart';
import 'package:flutter/material.dart';
import 'package:launch_at_startup/launch_at_startup.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tray_manager/tray_manager.dart';
import 'package:window_manager/window_manager.dart';

import '../utils/platform_info.dart';
import 'windows_alarm_sound_service.dart';

typedef _FindWindowWNative = ffi.IntPtr Function(
  ffi.Pointer<Utf16> lpClassName,
  ffi.Pointer<Utf16> lpWindowName,
);
typedef _FindWindowWDart = int Function(
  ffi.Pointer<Utf16> lpClassName,
  ffi.Pointer<Utf16> lpWindowName,
);
typedef _SetForegroundWindowNative = ffi.Int32 Function(ffi.IntPtr hWnd);
typedef _SetForegroundWindowDart = int Function(int hWnd);
typedef _ShowWindowNative = ffi.Int32 Function(ffi.IntPtr hWnd, ffi.Int32 nCmdShow);
typedef _ShowWindowDart = int Function(int hWnd, int nCmdShow);
typedef _IsIconicNative = ffi.Int32 Function(ffi.IntPtr hWnd);
typedef _IsIconicDart = int Function(int hWnd);

/// Layanan khusus desktop Windows:
/// - Kontrol jendela (`window_manager`): ukuran awal layar lebar, always-on-top,
///   pulihkan dari minimize/tray, dan tombol X menyembunyikan ke system tray.
/// - System tray (`tray_manager`): ikon CV Artha Techno, tooltip, menu konteks.
/// - Auto-start (`launch_at_startup`): otomatis berjalan saat Windows menyala.
class WindowsDesktopService with WindowListener, TrayListener {
  WindowsDesktopService._();

  static final WindowsDesktopService instance = WindowsDesktopService._();

  static const String windowTitle = 'CV Artha Techno - Proses Servis & Alarm';
  static const String _autoStartAppName = 'CVArthaTechnoServis';
  static const String _prefAutoStartInitialized =
      'win_auto_start_initialized_v1';
  static const String _trayIconAsset = 'assets/icons/app_icon.ico';
  static const int _swRestore = 9;
  static const int _swShow = 5;

  bool _initialized = false;
  bool _exiting = false;
  bool _alarmWindowActive = false;
  int _lastTrayAlertCount = -1;
  VoidCallback? _onCheckAlarmsNow;
  VoidCallback? _onOpenApp;

  bool get isInitialized => _initialized;
  bool get isAlarmWindowActive => _alarmWindowActive;

  Future<void> initialize({
    required bool startMinimized,
    VoidCallback? onCheckAlarmsNow,
    VoidCallback? onOpenApp,
  }) async {
    _onCheckAlarmsNow = onCheckAlarmsNow;
    _onOpenApp = onOpenApp;

    if (!PlatformInfo.isWindowsRuntime || _initialized) return;

    await windowManager.ensureInitialized();
    await windowManager.setPreventClose(true);
    windowManager.addListener(this);

    final options = WindowOptions(
      size: const Size(1280, 800),
      minimumSize: const Size(1024, 680),
      center: true,
      title: windowTitle,
      skipTaskbar: startMinimized,
    );

    await windowManager.waitUntilReadyToShow(options, () async {
      await windowManager.setTitle(windowTitle);
      if (startMinimized) {
        await windowManager.hide();
        await windowManager.setSkipTaskbar(true);
      } else {
        await windowManager.show();
        await windowManager.focus();
      }
    });

    await _initTray();
    await _initAutoStart();
    _initialized = true;
  }

  void bindCallbacks({
    VoidCallback? onCheckAlarmsNow,
    VoidCallback? onOpenApp,
  }) {
    if (onCheckAlarmsNow != null) _onCheckAlarmsNow = onCheckAlarmsNow;
    if (onOpenApp != null) _onOpenApp = onOpenApp;
  }

  Future<void> _initTray() async {
    try {
      trayManager.addListener(this);
      await _setTrayIconSafe();
      await trayManager.setToolTip(
        'CV Artha Techno - Pemantau Servis Aktif',
      );
      await _rebuildTrayMenu(activeAlertCount: 0);
    } catch (e) {
      debugPrint('Tray init failed: $e');
    }
  }

  Future<void> _setTrayIconSafe() async {
    try {
      await trayManager.setIcon(_trayIconAsset);
      return;
    } catch (_) {}
    final exeDir = p.dirname(Platform.resolvedExecutable);
    final fallbackPath = p.join(
      exeDir,
      'data',
      'flutter_assets',
      'assets',
      'icons',
      'app_icon.ico',
    );
    if (await File(fallbackPath).exists()) {
      await trayManager.setIcon(fallbackPath);
    }
  }

  Future<void> _rebuildTrayMenu({required int activeAlertCount}) async {
    final statusLabel = activeAlertCount > 0
        ? 'PERINGATAN: $activeAlertCount alarm aktif!'
        : 'Status: Semua jadwal aman';
    final menu = Menu(
      items: [
        MenuItem(
          key: 'show_window',
          label: 'Buka Aplikasi',
        ),
        MenuItem(
          key: 'check_alarms',
          label: 'Cek Alarm Sekarang',
        ),
        MenuItem(
          key: 'status_info',
          label: statusLabel,
          disabled: true,
        ),
        MenuItem.separator(),
        MenuItem(
          key: 'exit_app',
          label: 'Keluar Aplikasi',
        ),
      ],
    );
    await trayManager.setContextMenu(menu);
  }

  Future<void> _initAutoStart() async {
    try {
      launchAtStartup.setup(
        appName: _autoStartAppName,
        appPath: Platform.resolvedExecutable,
        args: const ['--minimized'],
      );
      final prefs = await SharedPreferences.getInstance();
      final initializedBefore = prefs.getBool(_prefAutoStartInitialized) ?? false;
      if (!initializedBefore) {
        // Sesuai PRD: default aktif otomatis saat Windows menyala.
        await launchAtStartup.enable();
        await prefs.setBool(_prefAutoStartInitialized, true);
      } else if (await launchAtStartup.isEnabled()) {
        // Pastikan path registry tetap sinkron bila folder .exe dipindahkan.
        await launchAtStartup.enable();
      }
    } catch (e) {
      debugPrint('LaunchAtStartup init failed: $e');
    }
  }

  Future<bool> isAutoStartEnabled() async {
    if (!PlatformInfo.isWindowsRuntime) return false;
    try {
      launchAtStartup.setup(
        appName: _autoStartAppName,
        appPath: Platform.resolvedExecutable,
        args: const ['--minimized'],
      );
      return await launchAtStartup.isEnabled();
    } catch (_) {
      return false;
    }
  }

  Future<bool> setAutoStartEnabled(bool enabled) async {
    if (!PlatformInfo.isWindowsRuntime) return false;
    try {
      launchAtStartup.setup(
        appName: _autoStartAppName,
        appPath: Platform.resolvedExecutable,
        args: const ['--minimized'],
      );
      if (enabled) {
        return await launchAtStartup.enable();
      }
      return await launchAtStartup.disable();
    } catch (e) {
      debugPrint('setAutoStartEnabled error: $e');
      return false;
    }
  }

  Future<void> updateTrayAlarmCount(int count) async {
    if (!PlatformInfo.isWindowsRuntime || !_initialized) return;
    if (_lastTrayAlertCount == count) return;
    _lastTrayAlertCount = count;
    try {
      final tooltip = count > 0
          ? 'CV Artha Techno — $count ALARM SERVIS AKTIF!'
          : 'CV Artha Techno — Pemantau Servis Aktif';
      await trayManager.setToolTip(tooltip);
      await _rebuildTrayMenu(activeAlertCount: count);
    } catch (e) {
      debugPrint('updateTrayAlarmCount error: $e');
    }
  }

  /// Tombol X menyembunyikan jendela ke system tray tanpa menghentikan proses.
  Future<void> hideToTray() async {
    if (!PlatformInfo.isWindowsRuntime || !_initialized) return;
    try {
      await windowManager.hide();
      await windowManager.setSkipTaskbar(true);
    } catch (e) {
      debugPrint('hideToTray error: $e');
    }
  }

  Future<void> showFromTray() async {
    if (!PlatformInfo.isWindowsRuntime || !_initialized) return;
    try {
      await windowManager.setSkipTaskbar(false);
      if (await windowManager.isMinimized()) {
        await windowManager.restore();
      }
      await windowManager.show();
      await windowManager.focus();
      _forceForegroundWin32();
      _onOpenApp?.call();
    } catch (e) {
      debugPrint('showFromTray error: $e');
    }
  }

  /// Memaksa jendela naik ke depan (always on top), walau sedang minimize / di tray.
  Future<void> bringToFrontForAlarm() async {
    if (!PlatformInfo.isWindowsRuntime || !_initialized) return;
    _alarmWindowActive = true;
    try {
      await windowManager.setSkipTaskbar(false);
      if (!await windowManager.isVisible()) {
        await windowManager.show();
      }
      if (await windowManager.isMinimized()) {
        await windowManager.restore();
      }
      await windowManager.setAlwaysOnTop(true);
      await windowManager.focus();
      _forceForegroundWin32();
    } catch (e) {
      debugPrint('bringToFrontForAlarm error: $e');
    }
  }

  /// Mematikan status always-on-top setelah alarm di-snooze / ditangani / berhenti.
  Future<void> releaseAlarmWindowState() async {
    if (!PlatformInfo.isWindowsRuntime || !_initialized) return;
    _alarmWindowActive = false;
    try {
      await windowManager.setAlwaysOnTop(false);
    } catch (e) {
      debugPrint('releaseAlarmWindowState error: $e');
    }
  }

  /// Keluar penuh dari aplikasi (dipanggil hanya dari menu system tray).
  Future<void> exitApplication() async {
    if (!PlatformInfo.isWindowsRuntime) return;
    _exiting = true;
    WindowsAlarmSoundService.instance.stop();
    try {
      await trayManager.destroy();
    } catch (_) {}
    try {
      await windowManager.setAlwaysOnTop(false);
      await windowManager.setPreventClose(false);
      await windowManager.destroy();
    } catch (_) {
      exit(0);
    }
  }

  /// Fallback Win32 `SetForegroundWindow` agar jendela tetap naik ke depan saat
  /// aplikasi lain sedang aktif (mengurangi efek hanya berkedip di taskbar).
  void _forceForegroundWin32() {
    if (!PlatformInfo.isWindowsRuntime) return;
    try {
      final user32 = ffi.DynamicLibrary.open('user32.dll');
      final findWindow = user32
          .lookup<ffi.NativeFunction<_FindWindowWNative>>('FindWindowW')
          .asFunction<_FindWindowWDart>();
      final setForeground = user32
          .lookup<ffi.NativeFunction<_SetForegroundWindowNative>>(
              'SetForegroundWindow')
          .asFunction<_SetForegroundWindowDart>();
      final showWindow = user32
          .lookup<ffi.NativeFunction<_ShowWindowNative>>('ShowWindow')
          .asFunction<_ShowWindowDart>();
      final isIconic = user32
          .lookup<ffi.NativeFunction<_IsIconicNative>>('IsIconic')
          .asFunction<_IsIconicDart>();

      final classPtr = 'FLUTTER_RUNNER_WIN32_WINDOW'.toNativeUtf16();
      final titlePtr = windowTitle.toNativeUtf16();
      try {
        final hwnd = findWindow(classPtr, titlePtr);
        if (hwnd != 0) {
          if (isIconic(hwnd) != 0) {
            showWindow(hwnd, _swRestore);
          } else {
            showWindow(hwnd, _swShow);
          }
          setForeground(hwnd);
        }
      } finally {
        calloc.free(classPtr);
        calloc.free(titlePtr);
      }
    } catch (_) {}
  }

  @override
  void onWindowClose() {
    if (_exiting) return;
    hideToTray();
  }

  @override
  void onTrayIconMouseDown() {
    showFromTray();
  }

  @override
  void onTrayIconRightMouseDown() {
    trayManager.popUpContextMenu();
  }

  @override
  void onTrayMenuItemClick(MenuItem menuItem) {
    switch (menuItem.key) {
      case 'show_window':
        showFromTray();
        break;
      case 'check_alarms':
        _onCheckAlarmsNow?.call();
        break;
      case 'exit_app':
        exitApplication();
        break;
    }
  }

  void dispose() {
    if (!_initialized) return;
    windowManager.removeListener(this);
    trayManager.removeListener(this);
    WindowsAlarmSoundService.instance.stop();
  }
}
