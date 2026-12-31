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
import '../../../core/theme/liquid_glass_theme.dart';
import '../../../core/theme/theme_settings_provider.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/platform_info.dart';
import '../../../core/utils/service_alarm_helper.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/glass/glass.dart';
import '../../../core/widgets/update_banner.dart';
import '../../archive/presentation/legacy_archive_page.dart';
import '../../archive/presentation/widgets/import_mysql_dialog.dart';
import '../../auth/providers/auth_provider.dart';
import '../../dot_matrix/presentation/dot_matrix_settings_page.dart';
import '../../printer/presentation/printer_settings_page.dart';
import '../../reports/presentation/reports_page.dart';
import '../../services/presentation/widgets/tone_picker_sheet.dart';
import '../../services/providers/windows_alarm_monitor.dart';
import 'manage_users_page.dart';

/// Halaman Pengaturan (Liquid Glass Biru Laut):
/// Dikelompokkan menjadi 4 bagian jelas: **Tampilan**, **Akun**, **Perangkat**, dan **Data**.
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
    final themeSettings = ref.watch(themeSettingsProvider);
    final glass = LiquidGlassTheme.of(context);
    final isWide = MediaQuery.sizeOf(context).width >= kWideLayoutBreakpoint;
    final hPad = isWide ? glass.pagePaddingDesktop : glass.pagePaddingMobile;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: Text('Pengaturan', style: glass.titleStyle())),
      body: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: isWide ? 840 : double.infinity),
          child: ListView(
            padding: EdgeInsets.fromLTRB(hPad, 8, hPad, isWide ? 36 : 150),
            children: [
              // 1. TAMPILAN (slider kejernihan kaca, mode gelap, mode hemat)
              const _SettingsGroupHeader(
                icon: Icons.palette_outlined,
                title: 'Tampilan',
              ),
              GlassCard(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Kejernihan kaca',
                                style: glass.bodyStyle(weight: FontWeight.w700),
                              ),
                              Text(
                                themeSettings.powerSaving
                                    ? 'Terkunci (Mode hemat)'
                                    : '${(themeSettings.glassClarity * 100).round()}%',
                                style: glass.captionStyle(
                                  weight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          Slider(
                            value: themeSettings.glassClarity,
                            activeColor: glass.primaryAccent,
                            onChanged: themeSettings.powerSaving
                                ? null
                                : (v) => ref
                                    .read(themeSettingsProvider.notifier)
                                    .setGlassClarity(v),
                          ),
                        ],
                      ),
                    ),
                    Divider(height: 1, color: glass.subtleDividerColor),
                    SwitchListTile(
                      secondary: Icon(
                        themeSettings.darkMode
                            ? Icons.dark_mode_rounded
                            : Icons.light_mode_rounded,
                        color: glass.sheenEnd,
                      ),
                      title: Text(
                        'Mode gelap',
                        style: glass.bodyStyle(weight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        'Gunakan tema biru laut malam (#07133A → #172D9D)',
                        style: glass.captionStyle(),
                      ),
                      value: themeSettings.darkMode,
                      onChanged: (v) => ref
                          .read(themeSettingsProvider.notifier)
                          .setDarkMode(v),
                    ),
                    Divider(height: 1, color: glass.subtleDividerColor),
                    SwitchListTile(
                      secondary: Icon(
                        Icons.energy_savings_leaf_outlined,
                        color: glass.readableStatusTextColor(
                          AppTheme.successColor,
                        ),
                      ),
                      title: Text(
                        'Mode hemat',
                        style: glass.bodyStyle(weight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        'Matikan seluruh efek blur & jadikan panel solid (cocok untuk PC/HP lama)',
                        style: glass.captionStyle(),
                      ),
                      value: themeSettings.powerSaving,
                      onChanged: (v) => ref
                          .read(themeSettingsProvider.notifier)
                          .setPowerSaving(v),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // 2. AKUN
              const _SettingsGroupHeader(
                icon: Icons.person_outline_rounded,
                title: 'Akun',
              ),
              GlassCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    if (user != null) ...[
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 24,
                              backgroundColor: glass.primaryAccent.withValues(
                                alpha: glass.isDark ? 0.34 : 0.14,
                              ),
                              child: Icon(
                                isAdmin
                                    ? Icons.admin_panel_settings_rounded
                                    : Icons.person_rounded,
                                size: 26,
                                color: glass.isDark
                                    ? glass.sheenStart
                                    : glass.primaryAccent,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    user.name,
                                    style: glass.subtitleStyle(
                                      weight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    isAdmin
                                        ? 'Peran: Admin (akses penuh termasuk modal & hapus servis)'
                                        : 'Peran: Karyawan (input & update proses servis)',
                                    style: glass.captionStyle(),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      Divider(height: 1, color: glass.subtleDividerColor),
                    ],
                    if (isAdmin) ...[
                      ListTile(
                        leading: const Icon(Icons.manage_accounts_outlined),
                        title: Text(
                          'Kelola Pengguna & PIN',
                          style: glass.bodyStyle(weight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          'Tambah, ubah peran, aktif/nonaktif akun (sinkron cloud)',
                          style: glass.captionStyle(),
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () {
                          Navigator.of(context).push(
                            GlassTransitions.detailRoute(
                              context,
                              const ManageUsersPage(),
                            ),
                          );
                        },
                      ),
                      Divider(height: 1, color: glass.subtleDividerColor),
                    ],
                    ListTile(
                      leading: Icon(
                        Icons.logout_rounded,
                        color: glass.isDark
                            ? const Color(0xFFFCA5A5)
                            : glass.danger,
                      ),
                      title: Text(
                        'Keluar / Ganti Akun',
                        style: glass.bodyStyle(
                          color: glass.isDark
                              ? const Color(0xFFFCA5A5)
                              : glass.danger,
                          weight: FontWeight.w700,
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

              // 3. PERANGKAT
              const _SettingsGroupHeader(
                icon: Icons.devices_outlined,
                title: 'Perangkat',
              ),
              GlassCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.print_outlined),
                      title: Text(
                        'Printer Thermal Kassen DT-369',
                        style: glass.bodyStyle(weight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        'USB Spooler, Bluetooth COM, kalibrasi, PDF 80 mm & reprint',
                        style: glass.captionStyle(),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () {
                        if (isWide) {
                          ref.read(navIndexProvider.notifier).state = 5;
                        } else {
                          Navigator.of(context).push(
                            GlassTransitions.detailRoute(
                              context,
                              const PrinterSettingsPage(),
                            ),
                          );
                        }
                      },
                    ),
                    Divider(height: 1, color: glass.subtleDividerColor),
                    ListTile(
                      leading: const Icon(Icons.receipt_long_outlined),
                      title: Text(
                        'Printer Nota (Epson LX-300+II)',
                        style: glass.bodyStyle(weight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        'Dot matrix ESC/P rangkap, logo 1-bit, tanpa HPP/Laba',
                        style: glass.captionStyle(),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () {
                        if (isWide) {
                          ref.read(navIndexProvider.notifier).state = 7;
                        } else {
                          Navigator.of(context).push(
                            GlassTransitions.detailRoute(
                              context,
                              const DotMatrixSettingsPage(),
                            ),
                          );
                        }
                      },
                    ),
                    Divider(height: 1, color: glass.subtleDividerColor),
                    ...(PlatformInfo.isWindows
                        ? [
                            SwitchListTile(
                              secondary:
                                  const Icon(Icons.power_settings_new_rounded),
                              title: Text(
                                'Jalankan otomatis saat Windows menyala',
                                style: glass.bodyStyle(weight: FontWeight.w600),
                              ),
                              subtitle: Text(
                                'Standby di system tray agar alarm tetap terpantau',
                                style: glass.captionStyle(),
                              ),
                              value: _autoStartEnabled,
                              onChanged: (value) async {
                                final ok = await WindowsDesktopService.instance
                                    .setAutoStartEnabled(value);
                                if (mounted) {
                                  setState(
                                    () => _autoStartEnabled = value && ok
                                        ? true
                                        : (value ? _autoStartEnabled : false),
                                  );
                                  showAppSnackBar(
                                    context,
                                    value
                                        ? 'Auto-start Windows diaktifkan.'
                                        : 'Auto-start Windows dimatikan.',
                                  );
                                }
                              },
                            ),
                            Divider(height: 1, color: glass.subtleDividerColor),
                            SwitchListTile(
                              secondary: const Icon(Icons.volume_up_rounded),
                              title: Text(
                                'Suara alarm DANGER berulang',
                                style: glass.bodyStyle(weight: FontWeight.w600),
                              ),
                              subtitle: Text(
                                'Berbunyi terus sampai ditunda, dibuka, atau servis ditutup',
                                style: glass.captionStyle(),
                              ),
                              value: winAlarm.soundEnabled,
                              onChanged: (value) {
                                ref
                                    .read(windowsAlarmMonitorProvider.notifier)
                                    .setSoundEnabled(value);
                              },
                            ),
                            Divider(height: 1, color: glass.subtleDividerColor),
                            SwitchListTile(
                              secondary:
                                  const Icon(Icons.warning_amber_rounded),
                              title: Text(
                                'Peringatkan saat mendekati batas (≤ 24 jam)',
                                style: glass.bodyStyle(weight: FontWeight.w600),
                              ),
                              subtitle: Text(
                                'Jika dimatikan, pop-up DANGER hanya muncul saat lewat batas',
                                style: glass.captionStyle(),
                              ),
                              value: winAlarm.includeDueSoon,
                              onChanged: (value) {
                                ref
                                    .read(windowsAlarmMonitorProvider.notifier)
                                    .setIncludeDueSoon(value);
                              },
                            ),
                            Divider(height: 1, color: glass.subtleDividerColor),
                            ListTile(
                              leading: Icon(
                                Icons.notification_important_outlined,
                                color: glass.isDark
                                    ? const Color(0xFFFCA5A5)
                                    : glass.danger,
                              ),
                              title: Text(
                                'Tes Pop-up Alarm DANGER',
                                style: glass.bodyStyle(weight: FontWeight.w600),
                              ),
                              subtitle: Text(
                                'Uji tampilan merah always-on-top & suara alarm di PC',
                                style: glass.captionStyle(),
                              ),
                              trailing: const Icon(Icons.chevron_right_rounded),
                              onTap: () {
                                ref
                                    .read(windowsAlarmMonitorProvider.notifier)
                                    .triggerTestAlarm();
                              },
                            ),
                            Divider(height: 1, color: glass.subtleDividerColor),
                            ListTile(
                              leading: const Icon(Icons.alarm_rounded),
                              title: Text(
                                'Cek Alarm Sekarang',
                                style: glass.bodyStyle(weight: FontWeight.w600),
                              ),
                              subtitle: Text(
                                'Periksa servis yang mendekati atau melewati jadwal alarm',
                                style: glass.captionStyle(),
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
                            Divider(height: 1, color: glass.subtleDividerColor),
                            ListTile(
                              leading: const Icon(Icons.minimize_rounded),
                              title: Text(
                                'Sembunyikan ke System Tray',
                                style: glass.bodyStyle(weight: FontWeight.w600),
                              ),
                              subtitle: Text(
                                'Tombol X juga akan menyembunyikan jendela ke tray',
                                style: glass.captionStyle(),
                              ),
                              onTap: () =>
                                  WindowsDesktopService.instance.hideToTray(),
                            ),
                            Divider(height: 1, color: glass.subtleDividerColor),
                            ListTile(
                              leading: Icon(
                                Icons.exit_to_app_rounded,
                                color: glass.isDark
                                    ? const Color(0xFFFCA5A5)
                                    : glass.danger,
                              ),
                              title: Text(
                                'Keluar Penuh dari Aplikasi',
                                style: glass.bodyStyle(
                                  color: glass.isDark
                                      ? const Color(0xFFFCA5A5)
                                      : glass.danger,
                                  weight: FontWeight.w700,
                                ),
                              ),
                              subtitle: Text(
                                'Menghentikan pemantauan alarm sampai aplikasi dibuka lagi',
                                style: glass.captionStyle(),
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
                              secondary: const Icon(
                                Icons.notifications_active_outlined,
                              ),
                              title: Text(
                                'Alarm & Pop-up Latar Belakang',
                                style: glass.bodyStyle(weight: FontWeight.w600),
                              ),
                              subtitle: Text(
                                'Notifikasi cek 2–3 hr, pengerjaan 7 hr, ambil 1 bln & update servis di ke-2 HP',
                                style: glass.captionStyle(),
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
                            Divider(height: 1, color: glass.subtleDividerColor),
                            ListTile(
                              leading: const Icon(Icons.music_note_rounded),
                              title: Text(
                                'Nada Dering Alarm',
                                style: glass.bodyStyle(weight: FontWeight.w600),
                              ),
                              subtitle: Text(
                                '${defaultTone.title} • Bawaan ${brandAsync.valueOrNull?.brand ?? 'HP'} / Audio Penyimpanan',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: glass.captionStyle(),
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
                            Divider(height: 1, color: glass.subtleDividerColor),
                            ListTile(
                              leading: const Icon(Icons.alarm_rounded),
                              title: Text(
                                'Cek Alarm Terlambat Sekarang',
                                style: glass.bodyStyle(weight: FontWeight.w600),
                              ),
                              subtitle: Text(
                                'Periksa servis yang melewati batas cek, pengerjaan, atau ambil',
                                style: glass.captionStyle(),
                              ),
                              trailing: const Icon(Icons.chevron_right_rounded),
                              onTap: () async {
                                final orders = await ref
                                    .read(serviceDaoProvider)
                                    .getActiveOrders();
                                final now = DateTime.now();
                                final overdue = orders
                                    .map(
                                      (o) => ServiceAlarmHelper.activeAlarmFor(
                                        o,
                                        now: now,
                                      ),
                                    )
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
                          ]),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // 4. DATA
              const _SettingsGroupHeader(
                icon: Icons.storage_outlined,
                title: 'Data',
              ),
              GlassCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    ListTile(
                      leading: Icon(
                        syncStatus.available
                            ? Icons.cloud_done_outlined
                            : Icons.cloud_off_outlined,
                        color: syncStatus.available
                            ? glass.readableStatusTextColor(
                                AppTheme.successColor,
                              )
                            : glass.textSecondary,
                      ),
                      title: Text(
                        syncStatus.syncing
                            ? 'Menyinkronkan data...'
                            : syncStatus.message,
                        style: glass.bodyStyle(weight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        syncStatus.lastSyncedAt != null
                            ? 'Terakhir sinkron: ${AppFormatters.dateTime(syncStatus.lastSyncedAt!)}'
                            : (PlatformInfo.isWindows
                                ? 'Input servisan dari HP otomatis muncul di PC (database lokal SQLite aman)'
                                : 'Input servisan otomatis muncul di ke-2 HP'),
                        style: glass.captionStyle(),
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
                                await ref
                                    .read(cloudSyncServiceProvider)
                                    .syncNow();
                                if (mounted) {
                                  showAppSnackBar(
                                    context,
                                    'Sinkronisasi cloud selesai.',
                                  );
                                }
                              },
                            ),
                    ),
                    Divider(height: 1, color: glass.subtleDividerColor),
                    ListTile(
                      leading: const Icon(Icons.assessment_outlined),
                      title: Text(
                        'Laporan Servis (Excel & PDF)',
                        style: glass.bodyStyle(weight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        'Rekap servis masuk, selesai, diambil, cancel & omzet',
                        style: glass.captionStyle(),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () {
                        if (isWide) {
                          ref.read(navIndexProvider.notifier).state = 4;
                        } else {
                          Navigator.of(context).push(
                            GlassTransitions.detailRoute(
                              context,
                              const ReportsPage(),
                            ),
                          );
                        }
                      },
                    ),
                    if (PlatformInfo.isWindows) ...[
                      Divider(height: 1, color: glass.subtleDividerColor),
                      ListTile(
                        leading: const Icon(Icons.archive_outlined),
                        title: Text(
                          'Arsip Lama (MySQL)',
                          style: glass.bodyStyle(weight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          'Lihat data servis impor lokal Windows (tidak masuk Firestore/HP)',
                          style: glass.captionStyle(),
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () {
                          if (isWide) {
                            ref.read(navIndexProvider.notifier).state = 6;
                          } else {
                            Navigator.of(context).push(
                              GlassTransitions.detailRoute(
                                context,
                                const LegacyArchivePage(),
                              ),
                            );
                          }
                        },
                      ),
                    ],
                    if (PlatformInfo.isWindows && isAdmin) ...[
                      Divider(height: 1, color: glass.subtleDividerColor),
                      ListTile(
                        leading: const Icon(Icons.upload_file_rounded),
                        title: Text(
                          'Import Database (MySQL .SQL)',
                          style: glass.bodyStyle(weight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          'Khusus Admin • Backup otomatis • Hanya tabel servis, pelanggan & itemservis',
                          style: glass.captionStyle(),
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => showImportMysqlDialog(context, ref),
                      ),
                    ],
                    Divider(height: 1, color: glass.subtleDividerColor),
                    ListTile(
                      leading: const Icon(Icons.system_update_rounded),
                      title: Text(
                        'Cek Pembaruan Aplikasi',
                        style: glass.bodyStyle(weight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        'Versi terpasang: v${ref.watch(installedVersionProvider).valueOrNull ?? '1.6.0'} • GitHub Releases',
                        style: glass.captionStyle(),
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
                    Divider(height: 1, color: glass.subtleDividerColor),
                    ListTile(
                      leading: const Icon(Icons.info_outline_rounded),
                      title: Text(
                        AppConstants.appName,
                        style: glass.bodyStyle(weight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        PlatformInfo.isWindows
                            ? 'Versi Windows Desktop (v${ref.watch(installedVersionProvider).valueOrNull ?? '1.6.0'})\n'
                                'Sinkronisasi: Cloud Firestore REST API v1 • Database lokal SQLite (Drift) tetap aman.'
                            : 'Tracking Proses Servis & Alarm Otomatis\nDatabase SQLite (Drift) + Firebase Cloud Sync • Rupiah (IDR)',
                        style: glass.captionStyle(),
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

class _SettingsGroupHeader extends StatelessWidget {
  const _SettingsGroupHeader({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    final glass = LiquidGlassTheme.of(context);
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 17, color: glass.sheenEnd),
          const SizedBox(width: 6),
          Text(
            title,
            style: glass.captionStyle(
              color: glass.textPrimary,
              weight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
