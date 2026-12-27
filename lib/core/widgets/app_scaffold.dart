import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/archive/presentation/legacy_archive_page.dart';
import '../../features/auth/providers/auth_provider.dart';
import '../../features/dashboard/presentation/dashboard_page.dart';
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
import '../utils/platform_info.dart';
import 'confirm_dialog.dart';

/// Breakpoint responsif untuk tata letak layar lebar (Windows / tablet landscape).
const double kWideLayoutBreakpoint = 900;

/// Indeks tab navigasi utama yang dapat dikontrol dari halaman lain:
/// 0: Beranda | 1: Servis | 2: Jadwal | 3: Pengaturan | 4: Laporan | 5: Printer Kassen DT-369 | 6: Arsip Lama (khusus Windows)
final navIndexProvider = StateProvider<int>((ref) => 0);

/// Shell navigasi utama aplikasi proses servis CV Artha Techno.
/// - Layar sempit (< 900 px / HP Android): tetap NavigationBar bawah + FAB.
/// - Layar lebar (>= 900 px / PC Windows): sidebar kiri permanen dengan akses Laporan, Printer & Arsip Lama.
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
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final width = MediaQuery.sizeOf(context).width;
    final rawIndex = ref.watch(navIndexProvider);
    final isWide = width >= kWideLayoutBreakpoint;

    if (!isWide) {
      final mobileIndex = rawIndex >= 4 ? 0 : rawIndex;
      return Scaffold(
        body: IndexedStack(
          index: mobileIndex,
          children: _pages.sublist(0, 4),
        ),
        floatingActionButton: FloatingActionButton.extended(
          heroTag: 'global_new_service_fab',
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const ServiceFormPage()),
            );
          },
          icon: const Icon(Icons.add_rounded),
          label: const Text('Servis Baru'),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: mobileIndex,
          onDestinationSelected: (next) {
            ref.read(navIndexProvider.notifier).state = next;
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard_rounded),
              label: 'Beranda',
            ),
            NavigationDestination(
              icon: Icon(Icons.build_circle_outlined),
              selectedIcon: Icon(Icons.build_circle_rounded),
              label: 'Servis',
            ),
            NavigationDestination(
              icon: Icon(Icons.alarm_outlined),
              selectedIcon: Icon(Icons.alarm_rounded),
              label: 'Jadwal',
            ),
            NavigationDestination(
              icon: Icon(Icons.settings_outlined),
              selectedIcon: Icon(Icons.settings_rounded),
              label: 'Pengaturan',
            ),
          ],
        ),
      );
    }

    return Scaffold(
      body: Row(
        children: [
          _DesktopSidebar(selectedIndex: rawIndex),
          const VerticalDivider(width: 1, thickness: 1),
          Expanded(
            child: IndexedStack(
              index: rawIndex,
              children: _pages,
            ),
          ),
        ],
      ),
    );
  }
}

class _DesktopSidebar extends ConsumerWidget {
  const _DesktopSidebar({required this.selectedIndex});

  final int selectedIndex;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final user = ref.watch(currentUserProvider);
    final syncStatus = ref.watch(cloudSyncStatusProvider);
    final overdueCount = ref
            .watch(serviceDashboardSummaryProvider)
            .valueOrNull
            ?.overdueCount ??
        0;
    final failedPrintCount = ref.watch(failedPrintRecordsProvider).length;

    return Container(
      width: 248,
      color: cs.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Brand header
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 20, 18, 16),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF04162B), AppTheme.seedColor],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Image.asset(
                    'assets/images/logo_artha_techno.png',
                    fit: BoxFit.contain,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppConstants.appName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 15,
                          color: AppTheme.seedColor,
                        ),
                      ),
                      Text(
                        'Servis & Alarm PC',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Tombol aksi cepat utama
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size(double.infinity, 46),
              ),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const ServiceFormPage()),
                );
              },
              icon: const Icon(Icons.add_rounded),
              label: const Text('Servis Baru'),
            ),
          ),

          const SizedBox(height: 16),

          // Navigasi utama
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              children: [
                _SidebarNavTile(
                  icon: Icons.dashboard_outlined,
                  selectedIcon: Icons.dashboard_rounded,
                  label: 'Beranda',
                  selected: selectedIndex == 0,
                  onTap: () => ref.read(navIndexProvider.notifier).state = 0,
                ),
                _SidebarNavTile(
                  icon: Icons.build_circle_outlined,
                  selectedIcon: Icons.build_circle_rounded,
                  label: 'Daftar Servis',
                  selected: selectedIndex == 1,
                  onTap: () => ref.read(navIndexProvider.notifier).state = 1,
                ),
                _SidebarNavTile(
                  icon: Icons.alarm_outlined,
                  selectedIcon: Icons.alarm_rounded,
                  label: 'Jadwal & Alarm',
                  selected: selectedIndex == 2,
                  badgeCount: overdueCount,
                  onTap: () => ref.read(navIndexProvider.notifier).state = 2,
                ),
                _SidebarNavTile(
                  icon: Icons.assessment_outlined,
                  selectedIcon: Icons.assessment_rounded,
                  label: 'Laporan Excel/PDF',
                  selected: selectedIndex == 4,
                  onTap: () => ref.read(navIndexProvider.notifier).state = 4,
                ),
                _SidebarNavTile(
                  icon: Icons.print_outlined,
                  selectedIcon: Icons.print_rounded,
                  label: 'Printer Kassen DT-369',
                  selected: selectedIndex == 5,
                  badgeCount: failedPrintCount,
                  onTap: () => ref.read(navIndexProvider.notifier).state = 5,
                ),
                if (PlatformInfo.isWindows)
                  _SidebarNavTile(
                    icon: Icons.archive_outlined,
                    selectedIcon: Icons.archive_rounded,
                    label: 'Arsip Lama',
                    selected: selectedIndex == 6,
                    onTap: () => ref.read(navIndexProvider.notifier).state = 6,
                  ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8, horizontal: 6),
                  child: Divider(height: 1),
                ),
                _SidebarNavTile(
                  icon: Icons.settings_outlined,
                  selectedIcon: Icons.settings_rounded,
                  label: 'Pengaturan',
                  selected: selectedIndex == 3,
                  onTap: () => ref.read(navIndexProvider.notifier).state = 3,
                ),
              ],
            ),
          ),

          // Status cloud sync & pengguna aktif
          Padding(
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
                            : cs.outlineVariant)
                        .withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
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
                            ? AppTheme.successColor
                            : cs.onSurfaceVariant,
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
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: syncStatus.available
                                ? AppTheme.successColor
                                : cs.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (user != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: cs.surfaceContainerHighest.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 17,
                          backgroundColor: cs.primaryContainer,
                          child: Icon(
                            UserRole.fromCode(user.role) == UserRole.admin
                                ? Icons.admin_panel_settings_rounded
                                : Icons.person_rounded,
                            size: 18,
                            color: cs.primary,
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
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12.5,
                                ),
                              ),
                              Text(
                                UserRole.fromCode(user.role).label,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: cs.onSurfaceVariant,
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
                          icon: const Icon(
                            Icons.logout_rounded,
                            size: 19,
                            color: AppTheme.dangerColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SidebarNavTile extends StatelessWidget {
  const _SidebarNavTile({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badgeCount = 0,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: selected
            ? cs.primaryContainer.withValues(alpha: 0.85)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Icon(
                  selected ? selectedIcon : icon,
                  size: 21,
                  color: selected ? cs.primary : cs.onSurfaceVariant,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                      color: selected ? cs.primary : cs.onSurface,
                    ),
                  ),
                ),
                if (badgeCount > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.dangerColor,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '$badgeCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
