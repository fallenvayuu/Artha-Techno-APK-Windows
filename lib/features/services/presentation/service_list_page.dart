import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/database/app_database.dart';
import '../../../core/theme/liquid_glass_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/platform_info.dart';
import '../../../core/utils/service_alarm_helper.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/glass/glass.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/services_provider.dart';
import 'service_detail_page.dart';
import 'service_form_page.dart';
import 'widgets/service_card.dart';

/// Daftar seluruh servis barang diterima (Liquid Glass Biru Laut):
/// - 3 kartu ringkasan di atas (`Masuk`, `Dikerjakan`, `Mendekati batas` / `Tenggat`).
/// - Pencarian kaca + chip filter bulat penuh.
/// - Windows (>= 900 px): `GlassDataTable` baris 52 px + header menempel blur.
/// - HP (< 900 px): `ListView.builder` berisi kartu `ServiceCard`.
class ServiceListPage extends ConsumerStatefulWidget {
  const ServiceListPage({super.key});

  @override
  ConsumerState<ServiceListPage> createState() => _ServiceListPageState();
}

class _ServiceListPageState extends ConsumerState<ServiceListPage> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _openNewService() {
    Navigator.of(context).push(
      GlassTransitions.detailRoute(context, const ServiceFormPage()),
    );
  }

  void _openDetail(ServiceOrder order) {
    Navigator.of(context).push(
      GlassTransitions.detailRoute(
        context,
        ServiceDetailPage(orderId: order.id),
      ),
    );
  }

  Future<void> _confirmAndDelete(ServiceOrder order) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Hapus Servis?',
      message: PlatformInfo.isWindows
          ? 'Hapus ${order.serviceCode} (${order.customerName}) dari HP & PC?'
          : 'Hapus ${order.serviceCode} (${order.customerName}) dari ke-2 HP?',
      confirmLabel: 'Hapus',
      destructive: true,
    );
    if (!ok) return;
    await ServiceSyncHelper.deleteOrder(ref: ref, order: order);
    if (mounted) {
      showAppSnackBar(context, 'Data servis berhasil dihapus.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final ordersAsync = ref.watch(allServiceOrdersProvider);
    final query = ref.watch(serviceSearchQueryProvider).trim().toLowerCase();
    final filter = ref.watch(serviceListFilterProvider);
    final isAdmin = ref.watch(isAdminProvider);
    final glass = LiquidGlassTheme.of(context);
    final isWide = MediaQuery.sizeOf(context).width >= kWideLayoutBreakpoint;
    final hPad = isWide ? glass.pagePaddingDesktop : glass.pagePaddingMobile;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text('Daftar Servis', style: glass.titleStyle()),
        actions: [
          if (isWide)
            Padding(
              padding: const EdgeInsets.only(right: 24),
              child: GlassButton(
                label: 'Terima Servis Baru',
                icon: Icons.add_rounded,
                onPressed: _openNewService,
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: IconButton(
                tooltip: 'Terima Servis Baru',
                icon: Icon(
                  Icons.add_circle_outline_rounded,
                  color: glass.textPrimary,
                ),
                onPressed: _openNewService,
              ),
            ),
        ],
      ),
      body: ordersAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Gagal memuat servis: $err')),
        data: (orders) {
          final now = DateTime.now();

          var incomingCount = 0;
          var workingCount = 0;
          var nearDueCount = 0;
          for (final o in orders) {
            final st = ServiceStatus.fromCode(o.status);
            if (st.isCheckingPhase) incomingCount++;
            if (st == ServiceStatus.pengerjaan) workingCount++;
            final alarm = ServiceAlarmHelper.activeAlarmFor(o, now: now);
            if (alarm != null && (alarm.isOverdue || alarm.isDueSoon)) {
              nearDueCount++;
            }
          }

          final filtered = orders.where((o) {
            final status = ServiceStatus.fromCode(o.status);
            final alarm = ServiceAlarmHelper.activeAlarmFor(o, now: now);

            final matchesFilter = switch (filter) {
              ServiceListFilter.semua => true,
              ServiceListFilter.lewatBatas => alarm != null && alarm.isOverdue,
              ServiceListFilter.diterima => status == ServiceStatus.diterima,
              ServiceListFilter.prosesCek => status == ServiceStatus.prosesCek,
              ServiceListFilter.pengerjaan =>
                status == ServiceStatus.pengerjaan,
              ServiceListFilter.selesai => status == ServiceStatus.selesai,
              ServiceListFilter.sudahDiambil =>
                status == ServiceStatus.sudahDiambil,
              ServiceListFilter.dibatalkan =>
                status == ServiceStatus.dibatalkan,
            };
            if (!matchesFilter) return false;

            if (query.isEmpty) return true;
            final haystack = [
              o.serviceCode,
              if (AppFormatters.isProvisionalServiceCode(o.serviceCode))
                'sementara',
              o.customerName,
              o.customerPhone,
              o.deviceType,
              o.brandModel,
              o.complaint,
              o.cancelReason,
              o.technicianName,
            ].join(' ').toLowerCase();
            return haystack.contains(query);
          }).toList();

          return Column(
            children: [
              // 3 kartu ringkasan sesuai PRD (Masuk, Dikerjakan, Mendekati batas / Tenggat)
              Padding(
                padding: EdgeInsets.fromLTRB(hPad, 4, hPad, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: _ListStatCard(
                        label: 'Masuk',
                        value: '$incomingCount',
                        accent: glass.primaryAccent,
                        onTap: () => ref
                            .read(serviceListFilterProvider.notifier)
                            .state = ServiceListFilter.prosesCek,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _ListStatCard(
                        label: 'Dikerjakan',
                        value: '$workingCount',
                        accent: glass.sheenEnd,
                        onTap: () => ref
                            .read(serviceListFilterProvider.notifier)
                            .state = ServiceListFilter.pengerjaan,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _ListStatCard(
                        label: isWide ? 'Mendekati batas' : 'Tenggat',
                        value: '$nearDueCount',
                        accent: glass.danger,
                        onTap: () => ref
                            .read(serviceListFilterProvider.notifier)
                            .state = ServiceListFilter.lewatBatas,
                      ),
                    ),
                  ],
                ),
              ),

              // Kolom pencarian kaca pekat
              Padding(
                padding: EdgeInsets.fromLTRB(hPad, 0, hPad, 10),
                child: GlassInput.search(
                  controller: _searchCtrl,
                  hintText: 'Cari kode, nama pelanggan, HP, merek, keluhan...',
                  onChanged: (v) {
                    ref.read(serviceSearchQueryProvider.notifier).state = v;
                  },
                  onClear: () {
                    _searchCtrl.clear();
                    ref.read(serviceSearchQueryProvider.notifier).state = '';
                  },
                ),
              ),

              // Chip filter bulat penuh
              SizedBox(
                height: 40,
                child: ListView.separated(
                  padding: EdgeInsets.symmetric(horizontal: hPad),
                  scrollDirection: Axis.horizontal,
                  itemCount: ServiceListFilter.values.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final f = ServiceListFilter.values[i];
                    return GlassStatusChip(
                      label: f.label,
                      selected: filter == f,
                      onTap: () {
                        ref.read(serviceListFilterProvider.notifier).state = f;
                      },
                    );
                  },
                ),
              ),

              const SizedBox(height: 12),

              Expanded(
                child: isWide
                    ? Padding(
                        padding: EdgeInsets.fromLTRB(hPad, 0, hPad, 20),
                        child: GlassDataTable<ServiceOrder>(
                          items: filtered,
                          onRowTap: (order, _) => _openDetail(order),
                          emptyIcon: Icons.build_circle_outlined,
                          emptyMessage: orders.isEmpty
                              ? 'Belum ada data servis yang tercatat.'
                              : 'Tidak ada servis sesuai filter atau kata kunci.',
                          emptyActionLabel: orders.isEmpty
                              ? 'Terima Servis Baru'
                              : 'Reset Filter',
                          onEmptyAction: () {
                            if (orders.isEmpty) {
                              _openNewService();
                            } else {
                              _searchCtrl.clear();
                              ref
                                  .read(serviceSearchQueryProvider.notifier)
                                  .state = '';
                              ref
                                  .read(serviceListFilterProvider.notifier)
                                  .state = ServiceListFilter.semua;
                            }
                          },
                          minWidth: 920,
                          columns: [
                            GlassTableColumn<ServiceOrder>(
                              label: 'Kode',
                              width: 132,
                              cellBuilder: (ctx, order, _) => Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Flexible(
                                        child: Text(
                                          order.serviceCode,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: glass.bodyStyle(
                                            weight: FontWeight.w800,
                                          ).copyWith(fontSize: 12.5),
                                        ),
                                      ),
                                    ],
                                  ),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        AppFormatters.dateNumeric(
                                          order.receivedAt,
                                        ),
                                        style: glass.captionStyle().copyWith(
                                              fontSize: 11,
                                            ),
                                      ),
                                      if (AppFormatters
                                          .isProvisionalServiceCode(
                                        order.serviceCode,
                                      )) ...[
                                        const SizedBox(width: 4),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 5,
                                            vertical: 1,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFD97706)
                                                .withValues(alpha: 0.16),
                                            borderRadius:
                                                BorderRadius.circular(5),
                                          ),
                                          child: const Text(
                                            'Sementara',
                                            style: TextStyle(
                                              fontSize: 9.2,
                                              fontWeight: FontWeight.w800,
                                              color: Color(0xFF92400E),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            GlassTableColumn<ServiceOrder>(
                              label: 'Pelanggan & HP',
                              flex: 2,
                              cellBuilder: (ctx, order, _) => Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    order.customerName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: glass.bodyStyle(
                                      weight: FontWeight.w700,
                                    ).copyWith(fontSize: 13),
                                  ),
                                  Text(
                                    order.customerPhone.isEmpty
                                        ? '-'
                                        : order.customerPhone,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: glass.captionStyle().copyWith(
                                          fontSize: 11.2,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                            GlassTableColumn<ServiceOrder>(
                              label: 'Unit',
                              flex: 2,
                              cellBuilder: (ctx, order, _) => Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    order.brandModel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: glass.bodyStyle(
                                      weight: FontWeight.w600,
                                    ).copyWith(fontSize: 12.8),
                                  ),
                                  Text(
                                    order.deviceType,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: glass.captionStyle().copyWith(
                                          fontSize: 11,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                            GlassTableColumn<ServiceOrder>(
                              label: 'Keluhan / Cancel',
                              flex: 2,
                              cellBuilder: (ctx, order, _) {
                                final status =
                                    ServiceStatus.fromCode(order.status);
                                return Text(
                                  status == ServiceStatus.dibatalkan &&
                                          order.cancelReason.isNotEmpty
                                      ? 'Cancel: ${order.cancelReason}'
                                      : order.complaint,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: glass.captionStyle(
                                    color: status == ServiceStatus.dibatalkan
                                        ? glass.readableStatusTextColor(
                                            ServiceAlarmHelper.statusColor(
                                              status,
                                            ),
                                          )
                                        : glass.textPrimary,
                                  ),
                                );
                              },
                            ),
                            GlassTableColumn<ServiceOrder>(
                              label: 'Status',
                              width: 146,
                              cellBuilder: (ctx, order, _) {
                                final status =
                                    ServiceStatus.fromCode(order.status);
                                return GlassStatusChip.status(
                                  label: status.label,
                                  color: ServiceAlarmHelper.statusColor(status),
                                );
                              },
                            ),
                            GlassTableColumn<ServiceOrder>(
                              label: 'Batas Alarm',
                              width: 132,
                              cellBuilder: (ctx, order, _) {
                                final alarm = ServiceAlarmHelper.activeAlarmFor(
                                  order,
                                  now: now,
                                );
                                if (alarm == null) {
                                  return Text(
                                    'Nonaktif',
                                    style: glass.captionStyle(),
                                  );
                                }
                                return Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      alarm.countdownText,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: glass.captionStyle(
                                        color: glass.readableStatusTextColor(
                                          alarm.accentColor,
                                        ),
                                        weight: FontWeight.w800,
                                      ),
                                    ),
                                    Text(
                                      AppFormatters.dateNumeric(alarm.dueAt),
                                      style: glass.captionStyle().copyWith(
                                            fontSize: 10.8,
                                          ),
                                    ),
                                  ],
                                );
                              },
                            ),
                            GlassTableColumn<ServiceOrder>(
                              label: 'Biaya',
                              width: 112,
                              alignment: Alignment.centerRight,
                              cellBuilder: (ctx, order, _) {
                                final cost = order.finalCost > 0
                                    ? order.finalCost
                                    : order.estimatedCost;
                                return Text(
                                  cost > 0 ? AppFormatters.rupiah(cost) : '-',
                                  style: glass.bodyStyle(
                                    color: glass.isDark
                                        ? glass.textPrimary
                                        : glass.primaryAccentDeep,
                                    weight: FontWeight.w700,
                                  ).copyWith(fontSize: 12.4),
                                );
                              },
                            ),
                            GlassTableColumn<ServiceOrder>(
                              label: 'Aksi',
                              width: isAdmin ? 96 : 64,
                              alignment: Alignment.centerRight,
                              cellBuilder: (ctx, order, _) => Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    tooltip: 'WhatsApp',
                                    visualDensity: VisualDensity.compact,
                                    icon: Icon(
                                      Icons.chat_outlined,
                                      size: 18,
                                      color: glass.readableStatusTextColor(
                                        const Color(0xFF15803D),
                                      ),
                                    ),
                                    onPressed: () => contactCustomerViaWhatsApp(
                                      context,
                                      order,
                                    ),
                                  ),
                                  if (isAdmin)
                                    IconButton(
                                      tooltip: 'Hapus Servis (Admin)',
                                      visualDensity: VisualDensity.compact,
                                      icon: Icon(
                                        Icons.delete_outline_rounded,
                                        size: 18,
                                        color: glass.isDark
                                            ? const Color(0xFFFCA5A5)
                                            : glass.danger,
                                      ),
                                      onPressed: () => _confirmAndDelete(order),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      )
                    : filtered.isEmpty
                        ? Padding(
                            padding: EdgeInsets.all(hPad),
                            child: GlassCard(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.build_circle_outlined,
                                    size: 36,
                                    color: glass.primaryAccent,
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    orders.isEmpty
                                        ? 'Belum ada data servis yang tercatat.'
                                        : 'Tidak ada servis sesuai filter saat ini.',
                                    textAlign: TextAlign.center,
                                    style: glass.bodyStyle(
                                      color: glass.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  GlassButton(
                                    label: orders.isEmpty
                                        ? 'Terima Servis Baru'
                                        : 'Reset Filter',
                                    onPressed: () {
                                      if (orders.isEmpty) {
                                        _openNewService();
                                      } else {
                                        _searchCtrl.clear();
                                        ref
                                            .read(serviceSearchQueryProvider
                                                .notifier)
                                            .state = '';
                                        ref
                                            .read(serviceListFilterProvider
                                                .notifier)
                                            .state = ServiceListFilter.semua;
                                      }
                                    },
                                  ),
                                ],
                              ),
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 152),
                            itemCount: filtered.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 12),
                            itemBuilder: (_, idx) {
                              final order = filtered[idx];
                              return ServiceCard(
                                order: order,
                                onTap: () => _openDetail(order),
                                onWhatsApp: () =>
                                    contactCustomerViaWhatsApp(context, order),
                                onDelete: isAdmin
                                    ? () => _confirmAndDelete(order)
                                    : null,
                              );
                            },
                          ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ListStatCard extends StatelessWidget {
  const _ListStatCard({
    required this.label,
    required this.value,
    required this.accent,
    required this.onTap,
  });

  final String label;
  final String value;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final glass = LiquidGlassTheme.of(context);
    return GlassCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: glass.captionStyle(weight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: glass.statStyle(
              color: glass.isDark ? glass.textPrimary : accent,
            ),
          ),
        ],
      ),
    );
  }
}
