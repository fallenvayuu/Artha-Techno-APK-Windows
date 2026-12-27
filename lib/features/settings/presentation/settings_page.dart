import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/services/app_update_service.dart';
import '../../../core/services/cloud_sync_service.dart';
import '../../../core/services/native_alarm_service.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/services/windows_desktop_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/platform_info.dart';
import '../../../core/utils/service_alarm_helper.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/update_banner.dart';
import '../../archive/presentation/legacy_archive_page.dart';
import '../../archive/presentation/widgets/import_mysql_dialog.dart';
import '../../auth/providers/auth_provider.dart';
import '../../printer/presentation/printer_settings_page.dart';
import '../../reports/presentation/reports_page.dart';
import '../../services/presentation/widgets/tone_picker_sheet.dart';
import '../../services/providers/windows_alarm_monitor.dart';
import 'manage_users_page.dart';

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  bool _autoStartEnabled = true;

  @override
  void initState() {
    super.initState();
    if (PlatformInfo.isWindowsRuntime) {
      WindowsDesktopService.instance.isAutoStartEnabled().then((val) {
        if (mounted) setState(() => _autoStartEnabled = val);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final isAdmin = ref.watch(isAdminProvider);
    final notifEnabled = ref.watch(notificationsEnabledProvider);
    final defaultTone = ref.watch(defaultAlarmToneProvider);
    final brandAsync = ref.watch(deviceBrandInfoProvider);
    final syncStatus = ref.watch(cloudSyncStatusProvider);
    final winAlarm = ref.watch(windowsAlarmMonitorProvider);
    final cs = Theme.of(context).colorScheme;
    final isWide = MediaQuery.sizeOf(context).width >= kWideLayoutBreakpoint;

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: isWide ? 820 : double.infinity),
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              isWide ? 24 : 16,
              12,
              isWide ? 24 : 16,
              96,
            ),
        children: [
          if (user != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: cs.primaryContainer,
                      child: Icon(
                        isAdmin
                            ? Icons.admin_panel_settings_rounded
                            : Icons.person_rounded,
                        size: 28,
                        color: cs.primary,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            isAdmin
                                ? 'Peran: Admin (akses penuh termasuk modal & hapus servis)'
                                : 'Peran: Karyawan (input & update proses servis)',
                            style: TextStyle(
                              color: cs.onSurfaceVariant,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

          const SizedBox(height: 16),

          Text(
            'Akses & Laporan',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.assessment_outlined),
                  title: const Text('Laporan Servis (Excel & PDF)'),
                  subtitle: const Text(
                    'Rekap servis masuk, selesai, diambil, cancel & omzet',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const ReportsPage()),
                    );
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.print_outlined),
                  title: const Text('Printer Thermal Kassen DT-369'),
                  subtitle: const Text(
                    'USB Spooler, Bluetooth COM, kalibrasi, PDF 80 mm & reprint',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const PrinterSettingsPage(),
                      ),
                    );
                  },
                ),
                const Divider(height: 1),
                if (PlatformInfo.isWindows) ...[
                  ListTile(
                    leading: const Icon(Icons.archive_outlined),
                    title: const Text('Arsip Lama (MySQL)'),
                    subtitle: const Text(
                      'Lihat data servis impor lokal Windows (tidak masuk Firestore/HP)',
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const LegacyArchivePage(),
                        ),
                      );
                    },
                  ),
                  const Divider(height: 1),
                ],
                if (PlatformInfo.isWindows && isAdmin) ...[
                  ListTile(
                    leading: const Icon(Icons.upload_file_rounded),
                    title: const Text('Import Database (MySQL .SQL)'),
                    subtitle: const Text(
                      'Khusus Admin • Backup otomatis • Hanya tabel servis, pelanggan & itemservis',
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => showImportMysqlDialog(context, ref),
                  ),
                  const Divider(height: 1),
                ],
                if (isAdmin) ...[
                  ListTile(
                    leading: const Icon(Icons.manage_accounts_outlined),
                    title: const Text('Kelola Pengguna & PIN'),
                    subtitle: const Text(
                      'Tambah, ubah peran, aktif/nonaktif akun (sinkron cloud)',
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const ManageUsersPage(),
                        ),
                      );
                    },
                  ),
                  const Divider(height: 1),
                ],
                ListTile(
                  leading: const Icon(
                    Icons.logout_rounded,
                    color: AppTheme.dangerColor,
                  ),
                  title: const Text(
                    'Keluar / Ganti Akun',
                    style: TextStyle(
                      color: AppTheme.dangerColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onTap: () async {
                    final ok = await showConfirmDialog(
                      context,
                      title: 'Keluar Akun?',
                      message:
                          'Anda akan kembali ke layar Login PIN untuk masuk dengan akun lain.',
                      confirmLabel: 'Keluar',
                    );
                    if (ok) {
                      ref.read(currentUserProvider.notifier).logout();
                    }
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          Text(
            'Sinkronisasi Firebase Real-Time',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: Icon(
                syncStatus.available
                    ? Icons.cloud_done_outlined
                    : Icons.cloud_off_outlined,
                color: syncStatus.available
                    ? AppTheme.successColor
                    : cs.onSurfaceVariant,
              ),
              title: Text(
                syncStatus.syncing
                    ? 'Menyinkronkan data...'
                    : syncStatus.message,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                syncStatus.lastSyncedAt != null
                    ? 'Terakhir sinkron: ${AppFormatters.dateTime(syncStatus.lastSyncedAt!)}'
                    : (PlatformInfo.isWindows
                        ? 'Input servisan dari HP otomatis muncul di PC (database lokal SQLite tetap aman)'
                        : 'Input servisan otomatis muncul di ke-2 HP'),
              ),
              trailing: syncStatus.syncing
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : IconButton(
                      tooltip: 'Sinkronkan Sekarang',
                      icon: const Icon(Icons.sync_rounded),
                      onPressed: () async {
                        await ref.read(cloudSyncServiceProvider).syncNow();
                        if (mounted) {
                          showAppSnackBar(
                            context,
                            'Sinkronisasi cloud selesai.',
                          );
                        }
                      },
                    ),
            ),
          ),

          const SizedBox(height: 18),

          Text(
            PlatformInfo.isWindows
                ? 'Alarm DANGER & Desktop Windows'
                : 'Alarm & Notifikasi Pop-up',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: PlatformInfo.isWindows
                  ? [
                      SwitchListTile(
                        secondary: const Icon(Icons.power_settings_new_rounded),
                        title: const Text(
                          'Jalankan otomatis saat Windows menyala',
                        ),
                        subtitle: const Text(
                          'Aplikasi standby di system tray agar alarm tetap terpantau',
                        ),
                        value: _autoStartEnabled,
                        onChanged: (value) async {
                          final ok = await WindowsDesktopService.instance
                              .setAutoStartEnabled(value);
                          if (mounted) {
                            setState(() => _autoStartEnabled = value && ok
                                ? true
                                : (value ? _autoStartEnabled : false));
                            showAppSnackBar(
                              context,
                              value
                                  ? 'Auto-start Windows diaktifkan.'
                                  : 'Auto-start Windows dimatikan.',
                            );
                          }
                        },
                      ),
                      const Divider(height: 1),
                      SwitchListTile(
                        secondary: const Icon(Icons.volume_up_rounded),
                        title: const Text('Suara alarm DANGER berulang'),
                        subtitle: const Text(
                          'Berbunyi terus sampai ditunda, dibuka, atau servis ditutup',
                        ),
                        value: winAlarm.soundEnabled,
                        onChanged: (value) {
                          ref
                              .read(windowsAlarmMonitorProvider.notifier)
                              .setSoundEnabled(value);
                        },
                      ),
                      const Divider(height: 1),
                      SwitchListTile(
                        secondary: const Icon(Icons.warning_amber_rounded),
                        title: const Text(
                          'Peringatkan juga saat mendekati batas (≤ 24 jam)',
                        ),
                        subtitle: const Text(
                          'Jika dimatikan, pop-up DANGER hanya muncul saat lewat batas',
                        ),
                        value: winAlarm.includeDueSoon,
                        onChanged: (value) {
                          ref
                              .read(windowsAlarmMonitorProvider.notifier)
                              .setIncludeDueSoon(value);
                        },
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(
                          Icons.notification_important_outlined,
                          color: AppTheme.dangerColor,
                        ),
                        title: const Text('Tes Pop-up Alarm DANGER'),
                        subtitle: const Text(
                          'Uji tampilan merah always-on-top & suara alarm di PC',
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () {
                          ref
                              .read(windowsAlarmMonitorProvider.notifier)
                              .triggerTestAlarm();
                        },
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.alarm_rounded),
                        title: const Text('Cek Alarm Sekarang'),
                        subtitle: const Text(
                          'Periksa servis yang mendekati atau melewati jadwal alarm',
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () async {
                          await ref
                              .read(windowsAlarmMonitorProvider.notifier)
                              .checkNow(forcePopup: true);
                          final count = ref
                              .read(windowsAlarmMonitorProvider)
                              .activeAlerts
                              .length;
                          if (mounted && count == 0) {
                            showAppSnackBar(
                              context,
                              'Mantap! Tidak ada servis yang sedang masuk alarm.',
                            );
                          }
                        },
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.minimize_rounded),
                        title: const Text('Sembunyikan ke System Tray'),
                        subtitle: const Text(
                          'Tombol X juga akan menyembunyikan jendela ke tray',
                        ),
                        onTap: () => WindowsDesktopService.instance.hideToTray(),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(
                          Icons.exit_to_app_rounded,
                          color: AppTheme.dangerColor,
                        ),
                        title: const Text(
                          'Keluar Penuh dari Aplikasi',
                          style: TextStyle(
                            color: AppTheme.dangerColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: const Text(
                          'Menghentikan pemantauan alarm sampai aplikasi dibuka lagi',
                        ),
                        onTap: () async {
                          final ok = await showConfirmDialog(
                            context,
                            title: 'Keluar dari Aplikasi?',
                            message:
                                'Pemantau alarm 30 detik di PC akan berhenti hingga aplikasi dibuka kembali.',
                            confirmLabel: 'Keluar',
                            destructive: true,
                          );
                          if (ok) {
                            await WindowsDesktopService.instance
                                .exitApplication();
                          }
                        },
                      ),
                    ]
                  : [
                      SwitchListTile(
                        secondary:
                            const Icon(Icons.notifications_active_outlined),
                        title: const Text('Alarm & Pop-up Latar Belakang'),
                        subtitle: const Text(
                          'Notifikasi cek 2-3 hr, pengerjaan 7 hr, ambil 1 bln & update servis di ke-2 HP',
                        ),
                        value: notifEnabled,
                        onChanged: (value) async {
                          await ref
                              .read(notificationsEnabledProvider.notifier)
                              .setEnabled(value);
                          if (value) {
                            final orders = await ref
                                .read(serviceDaoProvider)
                                .getActiveOrders();
                            await NotificationService.instance
                                .syncServiceAlarms(orders);
                          }
                          if (mounted) {
                            showAppSnackBar(
                              context,
                              value
                                  ? 'Alarm & notifikasi pop-up diaktifkan.'
                                  : 'Alarm & notifikasi pop-up dimatikan.',
                            );
                          }
                        },
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.music_note_rounded),
                        title: const Text('Nada Dering Alarm'),
                        subtitle: Text(
                          '${defaultTone.title} • Bawaan ${brandAsync.valueOrNull?.brand ?? 'HP'} / Audio Penyimpanan',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () async {
                          final picked = await showAlarmTonePickerSheet(
                            context,
                            currentUri: defaultTone.uri,
                          );
                          if (picked != null) {
                            await ref
                                .read(defaultAlarmToneProvider.notifier)
                                .setTone(picked);
                            final orders = await ref
                                .read(serviceDaoProvider)
                                .getActiveOrders();
                            await NotificationService.instance
                                .syncServiceAlarms(orders);
                            if (mounted) {
                              showAppSnackBar(
                                context,
                                'Nada alarm diganti ke "${picked.title}".',
                              );
                            }
                          }
                        },
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.alarm_rounded),
                        title: const Text('Cek Alarm Terlambat Sekarang'),
                        subtitle: const Text(
                          'Periksa servis yang melewati batas cek, pengerjaan, atau ambil',
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () async {
                          final orders = await ref
                              .read(serviceDaoProvider)
                              .getActiveOrders();
                          final now = DateTime.now();
                          final overdue = orders
                              .map((o) => ServiceAlarmHelper.activeAlarmFor(
                                  o,
                                  now: now))
                              .whereType<ActiveServiceAlarm>()
                              .where((a) => a.isOverdue)
                              .toList();

                          if (overdue.isEmpty) {
                            if (mounted) {
                              showAppSnackBar(
                                context,
                                'Mantap! Tidak ada servis yang melewati jadwal alarm.',
                              );
                            }
                            return;
                          }
                          await NotificationService.instance
                              .showOverdueSummaryNow(overdue);
                          if (mounted) {
                            showAppSnackBar(
                              context,
                              'Ditemukan ${overdue.length} servis melewati jadwal alarm.',
                            );
                          }
                        },
                      ),
                    ],
            ),
          ),

          const SizedBox(height: 18),

          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.system_update_rounded),
                  title: const Text('Cek Pembaruan Aplikasi'),
                  subtitle: Text(
                    'Versi terpasang: v${ref.watch(installedVersionProvider).valueOrNull ?? '1.1.0'} • GitHub Releases',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () async {
                    final info =
                        await AppUpdateService.instance.checkForUpdate();
                    if (!mounted) return;
                    if (info == null) {
                      showAppSnackBar(
                        context,
                        'Aplikasi sudah menggunakan versi terbaru.',
                      );
                    } else {
                      ref.invalidate(appUpdateProvider);
                      await showUpdateDialog(context, info);
                    }
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.info_outline_rounded),
                  title: const Text(AppConstants.appName),
                  subtitle: Text(
                    PlatformInfo.isWindows
                        ? 'Versi Windows Desktop (v${ref.watch(installedVersionProvider).valueOrNull ?? '1.4.0'})\n'
                            'Sinkronisasi: Cloud Firestore REST API v1 (SLA produksi resmi) • Database lokal SQLite (Drift) tetap aman.'
                        : 'Tracking Proses Servis & Alarm Otomatis\nDatabase SQLite (Drift) + Firebase Cloud Sync • Rupiah (IDR)',
                  ),
                  isThreeLine: true,
                ),
              ],
            ),
          ),
        ],
          ),
        ),
      ),
    );
  }
}
