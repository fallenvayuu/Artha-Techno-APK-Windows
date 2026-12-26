import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/services/windows_alarm_sound_service.dart';
import '../../../core/services/windows_desktop_service.dart';
import '../../../core/utils/platform_info.dart';
import '../../../core/utils/service_alarm_helper.dart';
import 'services_provider.dart';

/// Kunci unik untuk menyimpan status tunda/snooze satu alarm servis.
String windowsAlarmKey(ActiveServiceAlarm alarm) =>
    '${alarm.order.syncUuid}:${alarm.kind.code}';

/// Evaluasi murni aturan alarm Windows berdasarkan [ServiceAlarmHelper].
///
/// - Hanya menyertakan servis aktif (status `sudahDiambil` dan `dibatalkan`
///   otomatis menghasilkan `null` dari `activeAlarmFor` sehingga berhenti).
/// - Menyertakan alarm yang melewati batas (`isOverdue`) serta — jika
///   [includeDueSoon] aktif — yang mendekati batas (`isDueSoon`, ≤ 24 jam).
/// - Mengabaikan alarm yang sedang dalam masa snooze (`snoozedUntil > now`).
/// - Mengurutkan dari yang paling mendesak (overdue paling lama di paling atas).
List<ActiveServiceAlarm> evaluateWindowsAlarmAlerts({
  required List<ServiceOrder> orders,
  required DateTime now,
  required Map<String, DateTime> snoozedUntilByKey,
  required bool includeDueSoon,
}) {
  final alerts = <ActiveServiceAlarm>[];
  for (final order in orders) {
    final alarm = ServiceAlarmHelper.activeAlarmFor(order, now: now);
    if (alarm == null) continue;

    final shouldTrigger =
        alarm.isOverdue || (includeDueSoon && alarm.isDueSoon);
    if (!shouldTrigger) continue;

    final key = windowsAlarmKey(alarm);
    final snoozedUntil = snoozedUntilByKey[key];
    if (snoozedUntil != null && snoozedUntil.isAfter(now)) {
      continue;
    }

    alerts.add(alarm);
  }

  alerts.sort((a, b) {
    if (a.isOverdue != b.isOverdue) {
      return a.isOverdue ? -1 : 1;
    }
    return a.dueAt.compareTo(b.dueAt);
  });
  return alerts;
}

/// State pop-up alarm "DANGER" pada desktop Windows.
class WindowsAlarmState {
  const WindowsAlarmState({
    this.activeAlerts = const [],
    this.snoozedUntilByKey = const {},
    this.soundEnabled = true,
    this.includeDueSoon = true,
    this.isTestAlarm = false,
    this.lastCheckedAt,
    this.pendingDetailOrderId,
  });

  final List<ActiveServiceAlarm> activeAlerts;
  final Map<String, DateTime> snoozedUntilByKey;
  final bool soundEnabled;
  final bool includeDueSoon;
  final bool isTestAlarm;
  final DateTime? lastCheckedAt;
  final int? pendingDetailOrderId;

  bool get isOverlayVisible => activeAlerts.isNotEmpty || isTestAlarm;

  int get activeSnoozedCount {
    final now = DateTime.now();
    return snoozedUntilByKey.values.where((dt) => dt.isAfter(now)).length;
  }

  WindowsAlarmState copyWith({
    List<ActiveServiceAlarm>? activeAlerts,
    Map<String, DateTime>? snoozedUntilByKey,
    bool? soundEnabled,
    bool? includeDueSoon,
    bool? isTestAlarm,
    DateTime? lastCheckedAt,
    int? pendingDetailOrderId,
    bool clearPendingDetailOrderId = false,
  }) {
    return WindowsAlarmState(
      activeAlerts: activeAlerts ?? this.activeAlerts,
      snoozedUntilByKey: snoozedUntilByKey ?? this.snoozedUntilByKey,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      includeDueSoon: includeDueSoon ?? this.includeDueSoon,
      isTestAlarm: isTestAlarm ?? this.isTestAlarm,
      lastCheckedAt: lastCheckedAt ?? this.lastCheckedAt,
      pendingDetailOrderId: clearPendingDetailOrderId
          ? null
          : (pendingDetailOrderId ?? this.pendingDetailOrderId),
    );
  }
}

final windowsAlarmMonitorProvider =
    StateNotifierProvider<WindowsAlarmMonitor, WindowsAlarmState>((ref) {
  return WindowsAlarmMonitor(ref);
});

/// Pemantau alarm Windows:
/// - Mengecek sekali segera saat aplikasi dibuka (menangkap alarm terlewat).
/// - Mengecek ulang setiap 30 detik secara otomatis.
/// - Reaktif saat data servis berubah (input lokal maupun sinkronisasi Firestore).
/// - Berjalan walau user belum login PIN.
class WindowsAlarmMonitor extends StateNotifier<WindowsAlarmState> {
  WindowsAlarmMonitor(this._ref) : super(const WindowsAlarmState());

  static const Duration checkInterval = Duration(seconds: 30);
  static const Duration snoozeDuration = Duration(hours: 1);
  static const Duration detailPauseDuration = Duration(minutes: 5);

  static const String _prefSnoozes = 'win_alarm_snoozes_v1';
  static const String _prefSoundEnabled = 'win_alarm_sound_enabled_v1';
  static const String _prefIncludeDueSoon = 'win_alarm_include_due_soon_v1';

  final Ref _ref;
  Timer? _timer;
  ProviderSubscription<AsyncValue<List<ServiceOrder>>>? _ordersSub;
  bool _started = false;
  bool _checking = false;
  Set<String> _lastAlertKeys = {};
  Map<String, DateTime> _snoozedMap = {};

  /// Memulai pemantau jadwal Windows (aman dipanggil berulang kali).
  Future<void> start() async {
    if (!PlatformInfo.isWindowsRuntime || _started) return;
    _started = true;

    await _loadPreferences();

    WindowsDesktopService.instance.bindCallbacks(
      onCheckAlarmsNow: () => unawaited(checkNow(forcePopup: true)),
    );

    // Dengarkan perubahan database lokal / hasil sinkronisasi real-time Firestore.
    _ordersSub = _ref.listen<AsyncValue<List<ServiceOrder>>>(
      allServiceOrdersProvider,
      (_, next) {
        final orders = next.valueOrNull;
        if (orders != null) {
          unawaited(_evaluateOrders(orders));
        }
      },
    );

    // Cek sekali segera saat aplikasi dibuka (untuk alarm yang terlewat).
    await checkNow();

    // Cek rutin setiap 30 detik.
    _timer?.cancel();
    _timer = Timer.periodic(checkInterval, (_) {
      unawaited(checkNow());
    });
  }

  Future<void> _loadPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final soundEnabled = prefs.getBool(_prefSoundEnabled) ?? true;
      final includeDueSoon = prefs.getBool(_prefIncludeDueSoon) ?? true;
      final rawSnoozes = prefs.getString(_prefSnoozes);
      final loaded = <String, DateTime>{};
      final now = DateTime.now();

      if (rawSnoozes != null && rawSnoozes.isNotEmpty) {
        final decoded = jsonDecode(rawSnoozes);
        if (decoded is Map) {
          for (final entry in decoded.entries) {
            final ms = entry.value is num ? (entry.value as num).toInt() : 0;
            final dt = DateTime.fromMillisecondsSinceEpoch(ms);
            if (dt.isAfter(now)) {
              loaded[entry.key.toString()] = dt;
            }
          }
        }
      }

      _snoozedMap = loaded;
      if (mounted) {
        state = state.copyWith(
          soundEnabled: soundEnabled,
          includeDueSoon: includeDueSoon,
          snoozedUntilByKey: Map.unmodifiable(_snoozedMap),
        );
      }
    } catch (e) {
      debugPrint('Gagal memuat preferensi alarm Windows: $e');
    }
  }

  Future<void> _persistSnoozes() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final now = DateTime.now();
      _snoozedMap.removeWhere((_, dt) => !dt.isAfter(now));
      final encoded = jsonEncode(
        _snoozedMap.map((k, v) => MapEntry(k, v.millisecondsSinceEpoch)),
      );
      await prefs.setString(_prefSnoozes, encoded);
    } catch (e) {
      debugPrint('Gagal menyimpan snooze alarm Windows: $e');
    }
  }

  /// Menjalankan pengecekan jadwal servis dari database lokal Drift.
  Future<void> checkNow({bool forcePopup = false}) async {
    if (!PlatformInfo.isWindowsRuntime || _checking) return;
    _checking = true;
    try {
      final orders = await _ref.read(serviceDaoProvider).getActiveOrders();
      await _evaluateOrders(orders, forcePopup: forcePopup);
    } catch (e) {
      debugPrint('checkNow error: $e');
    } finally {
      _checking = false;
    }
  }

  Future<void> _evaluateOrders(
    List<ServiceOrder> orders, {
    bool forcePopup = false,
  }) async {
    if (!mounted) return;
    final now = DateTime.now();

    // Bersihkan entri snooze kedaluwarsa atau milik servis yang sudah ditutup.
    final activeKeys = orders
        .map((o) => ServiceAlarmHelper.activeAlarmFor(o, now: now))
        .whereType<ActiveServiceAlarm>()
        .map(windowsAlarmKey)
        .toSet();
    final beforeCount = _snoozedMap.length;
    _snoozedMap.removeWhere(
      (key, dt) => !dt.isAfter(now) || !activeKeys.contains(key),
    );
    if (_snoozedMap.length != beforeCount) {
      unawaited(_persistSnoozes());
    }

    final alerts = evaluateWindowsAlarmAlerts(
      orders: orders,
      now: now,
      snoozedUntilByKey: _snoozedMap,
      includeDueSoon: state.includeDueSoon,
    );

    final nextKeys = alerts.map(windowsAlarmKey).toSet();
    final hasNewAlert = nextKeys.any((k) => !_lastAlertKeys.contains(k));
    final hadOverlay = state.isOverlayVisible;
    _lastAlertKeys = nextKeys;

    state = state.copyWith(
      activeAlerts: alerts,
      snoozedUntilByKey: Map.unmodifiable(_snoozedMap),
      lastCheckedAt: now,
    );

    await WindowsDesktopService.instance.updateTrayAlarmCount(alerts.length);

    if (alerts.isNotEmpty || state.isTestAlarm) {
      if (forcePopup || hasNewAlert || !hadOverlay) {
        await WindowsDesktopService.instance.bringToFrontForAlarm();
      }
      if (state.soundEnabled) {
        await WindowsAlarmSoundService.instance.startLoop();
      } else {
        WindowsAlarmSoundService.instance.stop();
      }
    } else {
      // Semua servis sudah diambil / cancel / diubah jadwal / di-snooze.
      WindowsAlarmSoundService.instance.stop();
      await WindowsDesktopService.instance.releaseAlarmWindowState();
    }
  }

  /// Tunda seluruh alarm yang sedang muncul selama 1 jam.
  Future<void> snoozeAllForOneHour() async {
    final until = DateTime.now().add(snoozeDuration);
    for (final alarm in state.activeAlerts) {
      _snoozedMap[windowsAlarmKey(alarm)] = until;
    }
    await _persistSnoozes();
    _lastAlertKeys = {};

    WindowsAlarmSoundService.instance.stop();
    await WindowsDesktopService.instance.releaseAlarmWindowState();
    await WindowsDesktopService.instance.updateTrayAlarmCount(0);

    if (mounted) {
      state = state.copyWith(
        activeAlerts: const [],
        isTestAlarm: false,
        snoozedUntilByKey: Map.unmodifiable(_snoozedMap),
      );
    }
  }

  /// Tunda satu alarm tertentu selama 1 jam.
  Future<void> snoozeOneForOneHour(ActiveServiceAlarm alarm) async {
    final key = windowsAlarmKey(alarm);
    _snoozedMap[key] = DateTime.now().add(snoozeDuration);
    await _persistSnoozes();

    final remaining =
        state.activeAlerts.where((a) => windowsAlarmKey(a) != key).toList();
    _lastAlertKeys = remaining.map(windowsAlarmKey).toSet();

    if (mounted) {
      state = state.copyWith(
        activeAlerts: remaining,
        snoozedUntilByKey: Map.unmodifiable(_snoozedMap),
      );
    }

    await WindowsDesktopService.instance.updateTrayAlarmCount(remaining.length);
    if (remaining.isEmpty && !state.isTestAlarm) {
      WindowsAlarmSoundService.instance.stop();
      await WindowsDesktopService.instance.releaseAlarmWindowState();
    }
  }

  /// Dipanggil saat user menekan "Lihat Detail": hentikan suara & jeda overlay
  /// singkat (5 menit) agar detail servis dapat dibaca & diupdate dengan nyaman.
  Future<void> prepareOpenDetail(
    ActiveServiceAlarm? alarm, {
    required bool isLoggedIn,
  }) async {
    final pauseUntil = DateTime.now().add(detailPauseDuration);
    if (alarm != null) {
      for (final item in state.activeAlerts) {
        _snoozedMap[windowsAlarmKey(item)] = pauseUntil;
      }
      await _persistSnoozes();
    }

    _lastAlertKeys = {};
    WindowsAlarmSoundService.instance.stop();
    await WindowsDesktopService.instance.releaseAlarmWindowState();
    await WindowsDesktopService.instance.updateTrayAlarmCount(0);

    if (mounted) {
      state = state.copyWith(
        activeAlerts: const [],
        isTestAlarm: false,
        snoozedUntilByKey: Map.unmodifiable(_snoozedMap),
        pendingDetailOrderId:
            (!isLoggedIn && alarm != null) ? alarm.order.id : null,
        clearPendingDetailOrderId: isLoggedIn || alarm == null,
      );
    }
  }

  /// Ambil lalu kosongkan order yang menunggu dibuka setelah login PIN.
  int? consumePendingDetailOrderId() {
    final id = state.pendingDetailOrderId;
    if (id != null && mounted) {
      state = state.copyWith(clearPendingDetailOrderId: true);
    }
    return id;
  }

  /// Menghapus seluruh snooze agar alarm aktif langsung dicek ulang.
  Future<void> clearAllSnoozesAndCheck() async {
    _snoozedMap.clear();
    await _persistSnoozes();
    _lastAlertKeys = {};
    if (mounted) {
      state = state.copyWith(snoozedUntilByKey: const {});
    }
    await checkNow(forcePopup: true);
  }

  Future<void> setSoundEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefSoundEnabled, enabled);
    if (mounted) {
      state = state.copyWith(soundEnabled: enabled);
    }
    if (!enabled) {
      WindowsAlarmSoundService.instance.stop();
    } else if (state.isOverlayVisible) {
      await WindowsAlarmSoundService.instance.startLoop();
    }
  }

  Future<void> setIncludeDueSoon(bool include) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefIncludeDueSoon, include);
    if (mounted) {
      state = state.copyWith(includeDueSoon: include);
    }
    await checkNow();
  }

  /// Menampilkan simulasi pop-up DANGER beserta suara (tanpa mengubah data asli).
  Future<void> triggerTestAlarm() async {
    if (!mounted) return;
    state = state.copyWith(isTestAlarm: true);
    await WindowsDesktopService.instance.bringToFrontForAlarm();
    if (state.soundEnabled) {
      await WindowsAlarmSoundService.instance.startLoop();
    }
  }

  Future<void> dismissTestAlarm() async {
    if (!mounted) return;
    state = state.copyWith(isTestAlarm: false);
    if (state.activeAlerts.isEmpty) {
      WindowsAlarmSoundService.instance.stop();
      await WindowsDesktopService.instance.releaseAlarmWindowState();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _ordersSub?.close();
    WindowsAlarmSoundService.instance.stop();
    super.dispose();
  }
}
