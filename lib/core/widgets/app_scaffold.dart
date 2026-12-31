import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/archive/presentation/legacy_archive_page.dart';
import '../../features/auth/providers/auth_provider.dart';
import '../../features/dashboard/presentation/dashboard_page.dart';
import '../../features/dot_matrix/presentation/dot_matrix_settings_page.dart';
import '../../features/printer/presentation/printer_settings_page.dart';
import '../../features/printer/providers/printer_provider.dart';
import '../../features/reports/presentation/reports_page.dart';
import '../../features/services/presentation/schedule_alarms_page.dart';
import '../../features/services/presentation/service_form_page.dart';
import '../../features/services/presentation/service_list_page.dart';
import '../../features/services/providers/services_provider.dart';
import '../../features/settings/presentation/settings_page.dart';
import '../constants/app_constants.dart';
import '../services/cloud_sync_service.dart';
import '../theme/app_theme.dart';
import '../theme/liquid_glass_theme.dart';
import '../utils/platform_info.dart';
import 'confirm_dialog.dart';
import 'glass/glass.dart';

/// Breakpoint responsif untuk tata letak layar lebar (Windows / tablet landscape).
const double kWideLayoutBreakpoint = 900;

/// Indeks tab navigasi utama yang dapat dikontrol dari halaman lain:
/// 0: Beranda | 1: Servis | 2: Jadwal | 3: Pengaturan / Lainnya | 4: Laporan | 5: Printer Kassen DT-369 | 6: Arsip Lama (khusus Windows) | 7: Printer Nota LX-300+II
final navIndexProvider = StateProvider<int>((ref) => 0);

/// Shell navigasi utama aplikasi proses servis CV Artha Techno (Liquid Glass Biru Laut).
/// - Layar sempit (< 900 px / HP Android): `GlassBottomBar` melayang 12 px + FAB.
/// - Layar lebar (>= 900 px / PC Windows): `GlassSidebar` kiri 240 px (tanpa blur)
///   dengan logo asli CV Artha Techno & transisi halaman halus tanpa antrean animasi.
class AppScaffold extends ConsumerWidget {
  const AppScaffold({super.key});

  static const _pages = [
    DashboardPage(),
    ServiceListPage(),
    ScheduleAlarmsPage(),
    SettingsPage(),
    ReportsPage(),
    PrinterSettingsPage(),
    LegacyArchivePage(),
    DotMatrixSettingsPage(),
  ];

  // Urutan menu di sidebar agar Pengaturan terpisah garis pembatas di paling bawah.
  static const List<int> _windowsNavOrder = [0, 1, 2, 4, 5, 7, 6, 3];
  static const List<int> _nonWindowsNavOrder = [0, 1, 2, 4, 5, 7, 3];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final width = MediaQuery.sizeOf(context).width;
    final rawIndex = ref.watch(navIndexProvider);
    final isWide = width >= kWideLayoutBreakpoint;
    final glass = LiquidGlassTheme.of(context);

    if (!isWide) {
      final mobileIndex = rawIndex >= 4 ? 0 : rawIndex;
      return Scaffold(
        backgroundColor: Colors.transparent,
        extendBody: true,
        body: Stack(
          fit: StackFit.expand,
          children: [
            GlassPageTransitionShell(
              index: mobileIndex,
              children: _pages.sublist(0, 4),
            ),
            Positioned(
              right: 16,
              bottom: 92,
              child: _MobileNewServiceFab(
                onPressed: () {
                  Navigator.of(context).push(
                    GlassTransitions.detailRoute(
                      context,
                      const ServiceFormPage(),
                    ),
                  );
                },
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: GlassBottomBar(
                items: GlassBottomBar.defaultMobileItems,
                selectedIndex: mobileIndex,
                onSelected: (next) {
                  ref.read(navIndexProvider.notifier).state = next;
                },
              ),
            ),
          ],
        ),
      );
    }

    final user = ref.watch(currentUserProvider);
    final syncStatus = ref.watch(cloudSyncStatusProvider);
    final overdueCount = ref
            .watch(serviceDashboardSummaryProvider)
            .valueOrNull
            ?.overdueCount ??
        0;
    final failedPrintCount = ref.watch(failedPrintRecordsProvider).length;

    final showArchive = PlatformInfo.isWindows;
    final navOrder = showArchive ? _windowsNavOrder : _nonWindowsNavOrder;
    final sidebarItems = <GlassNavItem>[
      const GlassNavItem(
        icon: Icons.dashboard_outlined,
        selectedIcon: Icons.dashboard_rounded,
        label: 'Beranda',
      ),
      const GlassNavItem(
        icon: Icons.build_circle_outlined,
        selectedIcon: Icons.build_circle_rounded,
        label: 'Daftar Servis',
      ),
      GlassNavItem(
        icon: Icons.alarm_outlined,
        selectedIcon: Icons.alarm_rounded,
        label: 'Jadwal & Alarm',
        badgeCount: overdueCount,
      ),
      const GlassNavItem(
        icon: Icons.assessment_outlined,
        selectedIcon: Icons.assessment_rounded,
        label: 'Laporan Excel/PDF',
      ),
      GlassNavItem(
        icon: Icons.print_outlined,
        selectedIcon: Icons.print_rounded,
        label: 'Printer Kassen DT-369',
        badgeCount: failedPrintCount,
      ),
      const GlassNavItem(
        icon: Icons.receipt_long_outlined,
        selectedIcon: Icons.receipt_long_rounded,
        label: 'Printer Nota LX-300',
      ),
      if (showArchive)
        const GlassNavItem(
          icon: Icons.archive_outlined,
          selectedIcon: Icons.archive_rounded,
          label: 'Arsip Lama',
        ),
      const GlassNavItem(
        icon: Icons.settings_outlined,
        selectedIcon: Icons.settings_rounded,
        label: 'Pengaturan',
      ),
    ];

    final activeSidebarIndex = navOrder.indexOf(rawIndex).clamp(
          0,
          sidebarItems.length - 1,
        );

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Row(
        children: [
          GlassSidebar(
            items: sidebarItems,
            selectedIndex: activeSidebarIndex,
            dividerBeforeIndex: sidebarItems.length - 1,
            onSelected: (pos) {
              ref.read(navIndexProvider.notifier).state = navOrder[pos];
            },
            header: Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      // Logo asli CV Artha Techno tetap dipertahankan
                      Container(
                        width: 42,
                        height: 42,
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Color(0xFF04162B),
                              LiquidGlassTheme.deepOceanBlue,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.28),
                          ),
                          boxShadow: glass.powerSaving
                              ? null
                              : [
                                  BoxShadow(
                                    color: LiquidGlassTheme.deepOceanBlue
                                        .withValues(alpha: 0.24),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                        ),
                        child: Image.asset(
                          'assets/images/logo_artha_techno.png',
                          fit: BoxFit.contain,
                        ),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppConstants.appName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: glass.subtitleStyle().copyWith(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                            ),
                            Text(
                              'Servis & Alarm PC',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: glass.captionStyle().copyWith(
                                    fontSize: 11.2,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  GlassButton(
                    label: 'Servis Baru',
                    icon: Icons.add_rounded,
                    expand: true,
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
            footer: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: (syncStatus.available
                              ? AppTheme.successColor
                              : glass.textSecondary)
                          .withValues(alpha: glass.isDark ? 0.22 : 0.12),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: (syncStatus.available
                                ? AppTheme.successColor
                                : glass.textSecondary)
                            .withValues(alpha: 0.28),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          syncStatus.syncing
                              ? Icons.sync_rounded
                              : (syncStatus.available
                                  ? Icons.cloud_done_outlined
                                  : Icons.cloud_off_outlined),
                          size: 16,
                          color: syncStatus.available
                              ? (glass.isDark
                                  ? const Color(0xFF86EFAC)
                                  : AppTheme.successColor)
                              : glass.textSecondary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            syncStatus.syncing
                                ? 'Menyinkronkan...'
                                : (syncStatus.available
                                    ? 'Cloud aktif'
                                    : 'Mode offline lokal'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: glass.captionStyle(
                              weight: FontWeight.w700,
                              color: syncStatus.available
                                  ? (glass.isDark
                                      ? const Color(0xFF86EFAC)
                                      : AppTheme.successColor)
                                  : glass.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (user != null) ...[
                    const SizedBox(height: 10),
                    GlassCard(
                      padding: const EdgeInsets.all(10),
                      radius: 14,
                      showShadow: false,
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 17,
                            backgroundColor: glass.primaryAccent
                                .withValues(alpha: glass.isDark ? 0.34 : 0.14),
                            child: Icon(
                              UserRole.fromCode(user.role) == UserRole.admin
                                  ? Icons.admin_panel_settings_rounded
                                  : Icons.person_rounded,
                              size: 18,
                              color: glass.isDark
                                  ? glass.sheenStart
                                  : glass.primaryAccent,
                            ),
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  user.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: glass.captionStyle(
                                    color: glass.textPrimary,
                                    weight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  UserRole.fromCode(user.role).label,
                                  style: glass.captionStyle().copyWith(
                                        fontSize: 10.8,
                                      ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Keluar / Ganti Akun',
                            visualDensity: VisualDensity.compact,
                            onPressed: () async {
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
                            icon: Icon(
                              Icons.logout_rounded,
                              size: 19,
                              color: glass.isDark
                                  ? const Color(0xFFFCA5A5)
                                  : glass.danger,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          Expanded(
            child: GlassPageTransitionShell(
              index: rawIndex,
              children: _pages,
            ),
          ),
        ],
      ),
    );
  }
}

class _MobileNewServiceFab extends StatelessWidget {
  const _MobileNewServiceFab({required this.onPressed});
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final glass = LiquidGlassTheme.of(context);
    return GlassButton(
      label: 'Servis Baru',
      icon: Icons.add_rounded,
      height: glass.minTouchTarget,
      onPressed: onPressed,
    );
  }
}
