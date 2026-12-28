import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/services/app_update_service.dart';
import '../../../core/services/cloud_sync_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/liquid_glass_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/platform_info.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/glass/glass.dart';
import '../../../core/widgets/update_banner.dart';
import '../../auth/providers/auth_provider.dart';
import '../../reports/presentation/reports_page.dart';
import '../../services/presentation/service_detail_page.dart';
import '../../services/presentation/service_form_page.dart';
import '../../services/presentation/widgets/service_card.dart';
import '../../services/providers/services_provider.dart';

/// Halaman utama (Beranda) aplikasi proses servis CV Artha Techno (Liquid Glass Biru Laut).
class DashboardPage extends ConsumerStatefulWidget {
  const DashboardPage({super.key});

  @override
  ConsumerState<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends ConsumerState<DashboardPage> {
  String? _autoPromptedVersion;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _maybeAutoPopupUpdate(ref.read(appUpdateProvider).valueOrNull);
    });
  }

  Future<void> _refreshDashboard(BuildContext context, WidgetRef ref) async {
    final results = await Future.wait<Object?>([
      ref.read(cloudSyncServiceProvider).syncNow().then<Object?>((_) => null),
      ref
          .refresh(appUpdateProvider.future)
          .then<Object?>((info) => info)
          .catchError((_) => null),
    ]);

    if (!context.mounted) return;
    final updateInfo = results[1] as AppUpdateInfo?;
    if (updateInfo != null) {
      await showUpdateDialog(context, updateInfo);
    } else {
      showAppSnackBar(
        context,
        'Data tersinkron • Aplikasi sudah versi terbaru.',
      );
    }
  }

  void _maybeAutoPopupUpdate(AppUpdateInfo? info) {
    if (!PlatformInfo.isWindows || info == null) return;
    if (_autoPromptedVersion == info.tagName) return;
    _autoPromptedVersion = info.tagName;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      showUpdateDialog(context, info);
    });
  }

  @override
  Widget build(BuildContext context) {
    // Otomatis munculkan pop-up update di Dashboard Windows bila ada rilis windows-v* baru.
    ref.listen<AsyncValue<AppUpdateInfo?>>(appUpdateProvider, (_, next) {
      _maybeAutoPopupUpdate(next.valueOrNull);
    });

    final user = ref.watch(currentUserProvider);
    final summaryAsync = ref.watch(serviceDashboardSummaryProvider);
    final alarmsAsync = ref.watch(activeServiceAlarmsProvider);
    final syncStatus = ref.watch(cloudSyncStatusProvider);
    final isAdmin = ref.watch(isAdminProvider);
    final glass = LiquidGlassTheme.of(context);
    final isWide = MediaQuery.sizeOf(context).width >= kWideLayoutBreakpoint;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Beranda',
              style: glass.titleStyle(),
            ),
            if (user != null)
              Text(
                'Halo, ${user.name} (${UserRole.fromCode(user.role).label})',
                style: glass.captionStyle(),
              ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: IconButton(
              tooltip: 'Sinkronkan Data Servis',
              icon: syncStatus.syncing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(
                      syncStatus.available
                          ? Icons.cloud_done_outlined
                          : Icons.sync_rounded,
                      color: glass.textPrimary,
                    ),
              onPressed: syncStatus.syncing
                  ? null
                  : () => _refreshDashboard(context, ref),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => _refreshDashboard(context, ref),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            isWide ? glass.pagePaddingDesktop : glass.pagePaddingMobile,
            8,
            isWide ? glass.pagePaddingDesktop : glass.pagePaddingMobile,
            isWide ? 28 : 148,
          ),
          children: [
            // Banner biru auto-update dari GitHub Releases (Android APK & Windows Setup)
            const UpdateBannerCard(),

            // Banner peringatan merah solid bila ada servis lewat batas alarm
            summaryAsync.maybeWhen(
              data: (s) {
                if (s.overdueCount <= 0) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Material(
                    color: glass.danger,
                    borderRadius: BorderRadius.circular(glass.cardRadius),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(glass.cardRadius),
                      onTap: () {
                        ref.read(serviceListFilterProvider.notifier).state =
                            ServiceListFilter.lewatBatas;
                        ref.read(navIndexProvider.notifier).state = 1;
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 13,
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.warning_amber_rounded,
                              color: Colors.white,
                              size: 26,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${s.overdueCount} Servis Lewat Batas Alarm!',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14.5,
                                    ),
                                  ),
                                  const Text(
                                    'Ketuk untuk melihat & segera hubungi customer',
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.chevron_right_rounded,
                              color: Colors.white,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
              orElse: () => const SizedBox.shrink(),
            ),

            // Tombol hero utama gradasi biru laut: Terima Servis Baru
            GlassStaggeredItem(
              index: 0,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: glass.primaryGradient,
                  borderRadius: BorderRadius.circular(glass.panelRadius),
                  boxShadow: glass.powerSaving
                      ? null
                      : [
                          BoxShadow(
                            color: glass.primaryAccent.withValues(alpha: 0.28),
                            blurRadius: 22,
                            offset: const Offset(0, 8),
                          ),
                        ],
                ),
                child: Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(glass.panelRadius),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(glass.panelRadius),
                    onTap: () {
                      Navigator.of(context).push(
                        GlassTransitions.detailRoute(
                          context,
                          const ServiceFormPage(),
                        ),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(
                              Icons.add_task_rounded,
                              color: Colors.white,
                              size: 30,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Terima Servis Baru',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 17,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  PlatformInfo.isWindows
                                      ? 'Alarm cek 2–3 hr otomatis & sinkron real-time dengan HP'
                                      : 'Alarm cek 2–3 hr otomatis & langsung muncul di 2 HP',
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: Colors.white,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 12),

            // Aksi cepat
            Row(
              children: [
                Expanded(
                  child: GlassButton(
                    label: 'Jadwal Alarm',
                    variant: GlassButtonVariant.secondary,
                    icon: Icons.alarm_rounded,
                    expand: true,
                    onPressed: () {
                      ref.read(navIndexProvider.notifier).state = 2;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: GlassButton(
                    label: 'Laporan',
                    variant: GlassButtonVariant.secondary,
                    icon: Icons.assessment_outlined,
                    expand: true,
                    onPressed: () {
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
                ),
              ],
            ),

            const SizedBox(height: 20),

            Text(
              'Ringkasan Proses Servis',
              style: glass.subtitleStyle(weight: FontWeight.w700),
            ),
            const SizedBox(height: 12),

            summaryAsync.when(
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(),
                ),
              ),
              error: (e, _) => Text('Gagal memuat ringkasan: $e'),
              data: (s) {
                final cards = [
                  _SummaryCard(
                    title: 'Antri / Cek',
                    value: AppFormatters.number(s.waitingCheckCount),
                    subtitle: 'Alarm 2–3 hari',
                    icon: Icons.troubleshoot_rounded,
                    color: const Color(0xFF0369A1),
                    onTap: () {
                      ref.read(serviceListFilterProvider.notifier).state =
                          ServiceListFilter.prosesCek;
                      ref.read(navIndexProvider.notifier).state = 1;
                    },
                  ),
                  _SummaryCard(
                    title: 'Pengerjaan',
                    value: AppFormatters.number(s.workingCount),
                    subtitle: 'Maks. 7 hari',
                    icon: Icons.build_rounded,
                    color: AppTheme.warningColor,
                    onTap: () {
                      ref.read(serviceListFilterProvider.notifier).state =
                          ServiceListFilter.pengerjaan;
                      ref.read(navIndexProvider.notifier).state = 1;
                    },
                  ),
                  _SummaryCard(
                    title: 'Siap Diambil',
                    value: AppFormatters.number(s.readyPickupCount),
                    subtitle: 'Maks. 1 bulan',
                    icon: Icons.task_alt_rounded,
                    color: AppTheme.successColor,
                    onTap: () {
                      ref.read(serviceListFilterProvider.notifier).state =
                          ServiceListFilter.selesai;
                      ref.read(navIndexProvider.notifier).state = 1;
                    },
                  ),
                  _SummaryCard(
                    title: 'Lewat Batas',
                    value: AppFormatters.number(s.overdueCount),
                    subtitle: 'Perlu tindak lanjut',
                    icon: Icons.warning_amber_rounded,
                    color: glass.danger,
                    onTap: () {
                      ref.read(serviceListFilterProvider.notifier).state =
                          ServiceListFilter.lewatBatas;
                      ref.read(navIndexProvider.notifier).state = 1;
                    },
                  ),
                ];

                return Column(
                  children: [
                    if (isWide)
                      Row(
                        children: [
                          for (var i = 0; i < cards.length; i++) ...[
                            if (i > 0) SizedBox(width: glass.cardGap),
                            Expanded(
                              child: GlassStaggeredItem(
                                index: i + 1,
                                child: cards[i],
                              ),
                            ),
                          ],
                        ],
                      )
                    else ...[
                      Row(
                        children: [
                          Expanded(child: cards[0]),
                          const SizedBox(width: 12),
                          Expanded(child: cards[1]),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(child: cards[2]),
                          const SizedBox(width: 12),
                          Expanded(child: cards[3]),
                        ],
                      ),
                    ],
                    const SizedBox(height: 12),
                    GlassStaggeredItem(
                      index: 5,
                      child: GlassCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 14,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _MiniStat(
                              label: 'Masuk Hari Ini',
                              value: '${s.receivedTodayCount}',
                              color: glass.primaryAccent,
                            ),
                            _MiniStat(
                              label: 'Selesai Hari Ini',
                              value: '${s.completedTodayCount}',
                              color: AppTheme.successColor,
                            ),
                            _MiniStat(
                              label: 'Cancel Hari Ini',
                              value: '${s.cancelledTodayCount}',
                              color: glass.danger,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),

            const SizedBox(height: 22),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Prioritas Alarm Terdekat',
                  style: glass.subtitleStyle(weight: FontWeight.w700),
                ),
                TextButton(
                  onPressed: () {
                    ref.read(navIndexProvider.notifier).state = 2;
                  },
                  child: Text(
                    'Lihat Semua',
                    style: glass.bodyStyle(
                      color: glass.isDark
                          ? glass.sheenStart
                          : glass.primaryAccent,
                      weight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),

            alarmsAsync.when(
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
              data: (alarms) {
                if (alarms.isEmpty) {
                  return GlassCard(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Column(
                        children: [
                          Icon(
                            Icons.task_alt_rounded,
                            size: 32,
                            color: glass.sheenEnd,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Belum ada servis aktif dengan alarm saat ini.',
                            textAlign: TextAlign.center,
                            style: glass.bodyStyle(color: glass.textSecondary),
                          ),
                          const SizedBox(height: 12),
                          GlassButton(
                            label: 'Terima Servis Baru',
                            icon: Icons.add_rounded,
                            onPressed: () {
                              Navigator.of(context).push(
                                GlassTransitions.detailRoute(
                                  context,
                                  const ServiceFormPage(),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  );
                }
                final topList = alarms.take(isWide ? 6 : 4).toList();
                Widget buildCard(int i) => ServiceCard(
                      order: topList[i].order,
                      onTap: () {
                        Navigator.of(context).push(
                          GlassTransitions.detailRoute(
                            context,
                            ServiceDetailPage(orderId: topList[i].order.id),
                          ),
                        );
                      },
                      onWhatsApp: () => contactCustomerViaWhatsApp(
                        context,
                        topList[i].order,
                      ),
                      onDelete: isAdmin
                          ? () async {
                              final ok = await showConfirmDialog(
                                context,
                                title: 'Hapus Servis?',
                                message: PlatformInfo.isWindows
                                    ? 'Hapus ${topList[i].order.serviceCode} dari HP & PC?'
                                    : 'Hapus ${topList[i].order.serviceCode} dari ke-2 HP?',
                                confirmLabel: 'Hapus',
                                destructive: true,
                              );
                              if (!ok) return;
                              await ServiceSyncHelper.deleteOrder(
                                ref: ref,
                                order: topList[i].order,
                              );
                              if (context.mounted) {
                                showAppSnackBar(
                                  context,
                                  'Data servis berhasil dihapus.',
                                );
                              }
                            }
                          : null,
                    );

                if (isWide) {
                  return Column(
                    children: [
                      for (var i = 0; i < topList.length; i += 2) ...[
                        if (i > 0) const SizedBox(height: 12),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: buildCard(i)),
                            const SizedBox(width: 12),
                            Expanded(
                              child: i + 1 < topList.length
                                  ? buildCard(i + 1)
                                  : const SizedBox.shrink(),
                            ),
                          ],
                        ),
                      ],
                    ],
                  );
                }
                return Column(
                  children: [
                    for (var i = 0; i < topList.length; i++) ...[
                      if (i > 0) const SizedBox(height: 12),
                      buildCard(i),
                    ],
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final glass = LiquidGlassTheme.of(context);
    final readableAccent = glass.readableStatusTextColor(color);
    return GlassCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: glass.isDark ? 0.24 : 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 18, color: readableAccent),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: glass.captionStyle(
                    color: glass.textPrimary,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: glass.statStyle(color: readableAccent),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: glass.captionStyle(),
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final glass = LiquidGlassTheme.of(context);
    return Column(
      children: [
        Text(
          value,
          style: glass.statStyle(
            size: 20,
            color: glass.readableStatusTextColor(color),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: glass.captionStyle().copyWith(fontSize: 11.2),
        ),
      ],
    );
  }
}
