import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/database/database_provider.dart';
import '../../../core/services/native_alarm_service.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/liquid_glass_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/platform_info.dart';
import '../../../core/utils/service_alarm_helper.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/glass/glass.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/services_provider.dart';
import '../providers/windows_alarm_monitor.dart';
import 'custom_alarm_form_page.dart';
import 'service_detail_page.dart';
import 'widgets/tone_picker_sheet.dart';

/// Halaman Jadwal & Alarm (Liquid Glass Biru Laut):
/// - Satu kartu status alarm dengan tombol tes (info aturan dilipat agar rapi).
/// - Daftar jadwal alarm berurut tenggat.
class ScheduleAlarmsPage extends ConsumerWidget {
  const ScheduleAlarmsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alarmsAsync = ref.watch(activeServiceAlarmsProvider);
    final customAlarms = ref.watch(customAlarmsProvider);
    final defaultTone = ref.watch(defaultAlarmToneProvider);
    final brandAsync = ref.watch(deviceBrandInfoProvider);
    final winAlarm = ref.watch(windowsAlarmMonitorProvider);
    final glass = LiquidGlassTheme.of(context);
    final isWide = MediaQuery.sizeOf(context).width >= kWideLayoutBreakpoint;
    final hPad = isWide ? glass.pagePaddingDesktop : glass.pagePaddingMobile;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text('Jadwal & Alarm', style: glass.titleStyle()),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: IconButton(
              tooltip: PlatformInfo.isWindows
                  ? 'Cek Alarm Sekarang'
                  : 'Sinkron Ulang Semua Alarm',
              icon: Icon(Icons.alarm_on_rounded, color: glass.textPrimary),
              onPressed: () async {
                if (PlatformInfo.isWindows) {
                  await ref
                      .read(windowsAlarmMonitorProvider.notifier)
                      .checkNow(forcePopup: true);
                  if (context.mounted) {
                    showAppSnackBar(
                      context,
                      'Pengecekan jadwal alarm PC selesai dijalankan.',
                    );
                  }
                  return;
                }
                final orders =
                    await ref.read(serviceDaoProvider).getActiveOrders();
                await NotificationService.instance.syncServiceAlarms(
                  orders,
                  showOverdueSummary: true,
                  forceOverdueSummary: true,
                );
                await ref.read(customAlarmsProvider.notifier).reload();
                if (context.mounted) {
                  showAppSnackBar(
                    context,
                    'Semua jadwal alarm servis berhasil diperbarui.',
                  );
                }
              },
            ),
          ),
        ],
      ),
      body: alarmsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Gagal memuat jadwal: $err')),
        data: (alarms) {
          final now = DateTime.now();
          final overdue = alarms.where((a) => a.isOverdue).toList();
          final dueToday =
              alarms.where((a) => !a.isOverdue && a.isDueSoon).toList();
          final upcomingWeek = alarms
              .where(
                (a) =>
                    !a.isOverdue &&
                    !a.isDueSoon &&
                    a.dueAt.difference(now).inDays <= 7,
              )
              .toList();
          final later = alarms
              .where(
                (a) =>
                    !a.isOverdue &&
                    !a.isDueSoon &&
                    a.dueAt.difference(now).inDays > 7,
              )
              .toList();

          return ListView(
            padding: EdgeInsets.fromLTRB(hPad, 8, hPad, isWide ? 28 : 150),
            children: [
              // Satu kartu status alarm terpadu + info aturan dilipat (sesuai PRD)
              if (PlatformInfo.isWindows)
                _UnifiedWindowsAlarmStatusCard(winAlarm: winAlarm)
              else ...[
                GlassCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      ListTile(
                        leading: CircleAvatar(
                          backgroundColor: glass.primaryAccent
                              .withValues(alpha: glass.isDark ? 0.3 : 0.12),
                          child: Icon(
                            Icons.music_note_rounded,
                            color: glass.isDark
                                ? glass.sheenStart
                                : glass.primaryAccent,
                          ),
                        ),
                        title: Text(
                          'Nada Dering Alarm',
                          style: glass.bodyStyle(weight: FontWeight.w800),
                        ),
                        subtitle: Text(
                          '${defaultTone.title} • ${brandAsync.valueOrNull?.brand ?? 'Android'} / Penyimpanan Audio',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: glass.captionStyle(),
                        ),
                        trailing: Icon(
                          Icons.chevron_right_rounded,
                          color: glass.textSecondary,
                        ),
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
                            if (context.mounted) {
                              showAppSnackBar(
                                context,
                                'Nada alarm diganti ke "${picked.title}".',
                              );
                            }
                          }
                        },
                      ),
                      Divider(height: 1, color: glass.subtleDividerColor),
                      const _CollapsibleAlarmRules(),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Alarm Lanjutan',
                      style: glass.subtitleStyle(weight: FontWeight.w700),
                    ),
                    GlassButton(
                      label: 'Tambah Alarm',
                      variant: GlassButtonVariant.secondary,
                      icon: Icons.add_alarm_rounded,
                      height: 38,
                      onPressed: () {
                        Navigator.of(context).push(
                          GlassTransitions.detailRoute(
                            context,
                            const CustomAlarmFormPage(),
                          ),
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (customAlarms.isEmpty)
                  GlassCard(
                    child: Text(
                      'Belum ada alarm lanjutan. Ketuk "Tambah Alarm" untuk mengatur '
                      'hari, tanggal, bulan, jam, pengulangan, serta nada dering pilihan.',
                      style: glass.captionStyle(),
                    ),
                  )
                else
                  ...customAlarms.map((alarm) => _CustomAlarmCard(alarm: alarm)),
              ],

              const SizedBox(height: 16),

              if (alarms.isEmpty)
                GlassCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 34,
                  ),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: glass.primaryAccent.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.alarm_off_rounded,
                          size: 32,
                          color: glass.isDark
                              ? glass.sheenStart
                              : glass.primaryAccent,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Belum ada alarm servis otomatis.',
                        style: glass.subtitleStyle(),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Saat ada servisan masuk, jadwal alarm otomatis tampil berurut tenggat di sini.',
                        textAlign: TextAlign.center,
                        style: glass.captionStyle(),
                      ),
                      const SizedBox(height: 16),
                      GlassButton(
                        label: 'Lihat Daftar Servis',
                        variant: GlassButtonVariant.secondary,
                        icon: Icons.build_circle_outlined,
                        onPressed: () {
                          ref.read(navIndexProvider.notifier).state = 1;
                        },
                      ),
                    ],
                  ),
                )
              else ...[
                if (overdue.isNotEmpty) ...[
                  _AlarmSectionHeader(
                    title: 'Lewat Batas Waktu (${overdue.length})',
                    color: glass.danger,
                  ),
                  ...overdue.map((a) => _AlarmTile(alarm: a)),
                  const SizedBox(height: 12),
                ],
                if (dueToday.isNotEmpty) ...[
                  _AlarmSectionHeader(
                    title: 'Segera ≤ 24 Jam (${dueToday.length})',
                    color: AppTheme.warningColor,
                  ),
                  ...dueToday.map((a) => _AlarmTile(alarm: a)),
                  const SizedBox(height: 12),
                ],
                if (upcomingWeek.isNotEmpty) ...[
                  _AlarmSectionHeader(
                    title: '7 Hari Ke Depan (${upcomingWeek.length})',
                    color: glass.primaryAccent,
                  ),
                  ...upcomingWeek.map((a) => _AlarmTile(alarm: a)),
                  const SizedBox(height: 12),
                ],
                if (later.isNotEmpty) ...[
                  _AlarmSectionHeader(
                    title: 'Mendatang (${later.length})',
                    color: AppTheme.successColor,
                  ),
                  ...later.map((a) => _AlarmTile(alarm: a)),
                ],
              ],
            ],
          );
        },
      ),
    );
  }
}

class _UnifiedWindowsAlarmStatusCard extends ConsumerWidget {
  const _UnifiedWindowsAlarmStatusCard({required this.winAlarm});
  final WindowsAlarmState winAlarm;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final glass = LiquidGlassTheme.of(context);
    final snoozedCount = winAlarm.activeSnoozedCount;

    return GlassCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: glass.primaryAccent
                        .withValues(alpha: glass.isDark ? 0.28 : 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    Icons.notifications_active_rounded,
                    color:
                        glass.isDark ? glass.sheenStart : glass.primaryAccent,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pemantau Alarm PC (Tiap 30 detik)',
                        style: glass.subtitleStyle().copyWith(fontSize: 15),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        winAlarm.lastCheckedAt != null
                            ? 'Cek terakhir: ${AppFormatters.dateTime(winAlarm.lastCheckedAt!)}'
                                '${snoozedCount > 0 ? ' • $snoozedCount ditunda 1 jam' : ''}'
                            : 'Menunggu pengecekan jadwal pertama...',
                        style: glass.captionStyle(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    GlassButton(
                      label: 'Tes Pop-up DANGER',
                      variant: GlassButtonVariant.danger,
                      icon: Icons.warning_amber_rounded,
                      height: 40,
                      onPressed: () {
                        ref
                            .read(windowsAlarmMonitorProvider.notifier)
                            .triggerTestAlarm();
                      },
                    ),
                    if (snoozedCount > 0)
                      GlassButton(
                        label: 'Aktifkan Ulang ($snoozedCount)',
                        variant: GlassButtonVariant.secondary,
                        icon: Icons.restart_alt_rounded,
                        height: 40,
                        onPressed: () {
                          ref
                              .read(windowsAlarmMonitorProvider.notifier)
                              .clearAllSnoozesAndCheck();
                        },
                      ),
                  ],
                ),
              ],
            ),
          ),
          Divider(height: 1, color: glass.subtleDividerColor),
          const _CollapsibleAlarmRules(),
        ],
      ),
    );
  }
}

class _CollapsibleAlarmRules extends StatelessWidget {
  const _CollapsibleAlarmRules();

  @override
  Widget build(BuildContext context) {
    final glass = LiquidGlassTheme.of(context);
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        leading: Icon(Icons.info_outline_rounded,
            size: 18, color: glass.sheenEnd),
        title: Text(
          'Lihat Aturan Alarm Otomatis',
          style: glass.captionStyle(
            color: glass.textPrimary,
            weight: FontWeight.w700,
          ),
        ),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              PlatformInfo.isWindows
                  ? '• Pengecekan: 2 hari (alarm) & batas 3 hari info customer\n'
                      '• Pengerjaan: maksimal 7 hari (1 minggu) harus selesai\n'
                      '• Pengambilan: maksimal 1 bulan (30 hari) setelah selesai\n'
                      'Di PC dicek tiap 30 detik & muncul pop-up merah DANGER always-on-top.'
                  : '• Pengecekan: 2 hari (alarm) & batas 3 hari info customer\n'
                      '• Pengerjaan: maksimal 7 hari (1 minggu) harus selesai\n'
                      '• Pengambilan: maksimal 1 bulan (30 hari) setelah selesai\n'
                      'Berbunyi di layar terkunci/mati memakai nada alarm di atas.',
              style: glass.captionStyle().copyWith(height: 1.5),
            ),
          ),
        ],
      ),
    );
  }
}

class _CustomAlarmCard extends ConsumerWidget {
  const _CustomAlarmCard({required this.alarm});
  final CustomAlarm alarm;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final glass = LiquidGlassTheme.of(context);
    final timeText = DateFormat('HH:mm', 'id_ID').format(alarm.dateTime);
    final dateText =
        DateFormat('EEEE, dd MMM yyyy', 'id_ID').format(alarm.nextTriggerAt);
    final defaultTone = ref.watch(defaultAlarmToneProvider);
    final toneLabel =
        alarm.toneUri.isEmpty ? defaultTone.title : alarm.toneTitle;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GlassCard(
        onTap: () {
          Navigator.of(context).push(
            GlassTransitions.detailRoute(
              context,
              CustomAlarmFormPage(existing: alarm),
            ),
          );
        },
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        timeText,
                        style: glass.statStyle(
                          size: 24,
                          color: alarm.enabled
                              ? (glass.isDark
                                  ? glass.sheenStart
                                  : glass.primaryAccent)
                              : glass.textSecondary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      GlassStatusChip(
                        label: alarm.repeatLabel,
                        compact: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    alarm.title,
                    style: glass.bodyStyle(weight: FontWeight.w700),
                  ),
                  Text(
                    '$dateText • Nada: $toneLabel',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: glass.captionStyle(),
                  ),
                ],
              ),
            ),
            Switch(
              value: alarm.enabled,
              onChanged: (v) async {
                await ref
                    .read(customAlarmsProvider.notifier)
                    .toggle(alarm, v);
              },
            ),
            IconButton(
              tooltip: 'Hapus Alarm',
              icon: Icon(
                Icons.delete_outline_rounded,
                color: glass.isDark ? const Color(0xFFFCA5A5) : glass.danger,
                size: 20,
              ),
              onPressed: () async {
                final ok = await showConfirmDialog(
                  context,
                  title: 'Hapus Alarm?',
                  message: 'Alarm "${alarm.title}" akan dihapus.',
                  confirmLabel: 'Hapus',
                  destructive: true,
                );
                if (ok) {
                  await ref
                      .read(customAlarmsProvider.notifier)
                      .remove(alarm.id);
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _AlarmSectionHeader extends StatelessWidget {
  const _AlarmSectionHeader({required this.title, required this.color});
  final String title;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final glass = LiquidGlassTheme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 2),
      child: Text(
        title,
        style: glass.bodyStyle(
          color: glass.readableStatusTextColor(color),
          weight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _AlarmTile extends ConsumerWidget {
  const _AlarmTile({required this.alarm});
  final ActiveServiceAlarm alarm;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final order = alarm.order;
    final glass = LiquidGlassTheme.of(context);
    final accent = glass.readableStatusTextColor(alarm.accentColor);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GlassCard(
        onTap: () {
          Navigator.of(context).push(
            GlassTransitions.detailRoute(
              context,
              ServiceDetailPage(orderId: order.id),
            ),
          );
        },
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: alarm.accentColor
                        .withValues(alpha: glass.isDark ? 0.25 : 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    alarm.isOverdue
                        ? Icons.warning_amber_rounded
                        : Icons.alarm_rounded,
                    color: accent,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        order.customerName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: glass.bodyStyle(weight: FontWeight.w800),
                      ),
                      Text(
                        '${order.deviceType} ${order.brandModel} • ${AppFormatters.formatServiceCodeDisplay(order.serviceCode)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: glass.captionStyle(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                GlassStatusChip.status(
                  label: alarm.countdownText,
                  color: alarm.accentColor,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${alarm.shortLabel}: ${AppFormatters.dateTime(alarm.dueAt)}',
              style: glass.captionStyle(color: accent, weight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                TextButton.icon(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    foregroundColor: glass.readableStatusTextColor(
                      const Color(0xFF15803D),
                    ),
                  ),
                  onPressed: () => contactCustomerViaWhatsApp(context, order),
                  icon: const Icon(Icons.chat_outlined, size: 16),
                  label: const Text('Info WA'),
                ),
                TextButton.icon(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    foregroundColor: glass.isDark
                        ? glass.sheenStart
                        : glass.primaryAccent,
                  ),
                  onPressed: () async {
                    final actor = ref.read(currentUserProvider);
                    if (actor == null) return;
                    final picked = await pickDateTime(
                      context,
                      initial: alarm.dueAt,
                    );
                    if (picked == null) return;
                    final result = await ref
                        .read(serviceDaoProvider)
                        .updateAlarmSchedule(
                          existing: order,
                          newAlarmAt: picked,
                          actor: actor,
                        );
                    await ServiceSyncHelper.afterOrderMutated(
                      ref: ref,
                      order: result.order,
                      log: result.log,
                      eventTitle: 'Jadwal Alarm Diubah',
                      actor: actor,
                    );
                    if (context.mounted) {
                      showAppSnackBar(context, 'Alarm diperbarui.');
                    }
                  },
                  icon: const Icon(Icons.edit_calendar_outlined, size: 16),
                  label: const Text('Ubah Alarm'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
