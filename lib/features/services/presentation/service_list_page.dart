import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/database/app_database.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/platform_info.dart';
import '../../../core/utils/service_alarm_helper.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/empty_state.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/services_provider.dart';
import 'service_detail_page.dart';
import 'service_form_page.dart';
import 'widgets/service_card.dart';

/// Daftar seluruh servis barang diterima dengan pencarian & filter status.
/// - Layar sempit (< 900 px): kartu `ServiceCard`.
/// - Layar lebar (>= 900 px): tabel lebar `DataTable` lengkap dengan aksi cepat.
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
    final isWide = MediaQuery.sizeOf(context).width >= kWideLayoutBreakpoint;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Daftar Servis'),
        actions: [
          if (isWide)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 40),
                ),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const ServiceFormPage()),
                  );
                },
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Terima Servis Baru'),
              ),
            )
          else
            IconButton(
              tooltip: 'Terima Servis Baru',
              icon: const Icon(Icons.add_circle_outline_rounded),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const ServiceFormPage()),
                );
              },
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(isWide ? 24 : 16, 8, isWide ? 24 : 16, 8),
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'Cari nama, kode servis, HP, merek, keluhan...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _searchCtrl.clear();
                          ref.read(serviceSearchQueryProvider.notifier).state =
                              '';
                        },
                      ),
              ),
              onChanged: (v) {
                ref.read(serviceSearchQueryProvider.notifier).state = v;
              },
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView.separated(
              padding: EdgeInsets.symmetric(horizontal: isWide ? 24 : 16),
              scrollDirection: Axis.horizontal,
              itemCount: ServiceListFilter.values.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final f = ServiceListFilter.values[i];
                final selected = filter == f;
                return ChoiceChip(
                  label: Text(f.label),
                  selected: selected,
                  onSelected: (_) {
                    ref.read(serviceListFilterProvider.notifier).state = f;
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ordersAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) =>
                  Center(child: Text('Gagal memuat servis: $err')),
              data: (orders) {
                final now = DateTime.now();
                final filtered = orders.where((o) {
                  final status = ServiceStatus.fromCode(o.status);
                  final alarm = ServiceAlarmHelper.activeAlarmFor(o, now: now);

                  final matchesFilter = switch (filter) {
                    ServiceListFilter.semua => true,
                    ServiceListFilter.lewatBatas =>
                      alarm != null && alarm.isOverdue,
                    ServiceListFilter.diterima =>
                      status == ServiceStatus.diterima,
                    ServiceListFilter.prosesCek =>
                      status == ServiceStatus.prosesCek,
                    ServiceListFilter.pengerjaan =>
                      status == ServiceStatus.pengerjaan,
                    ServiceListFilter.selesai =>
                      status == ServiceStatus.selesai,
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

                if (filtered.isEmpty) {
                  return EmptyState(
                    icon: Icons.build_circle_outlined,
                    title: orders.isEmpty
                        ? 'Belum ada data servis'
                        : 'Tidak ada servis sesuai filter',
                    subtitle: orders.isEmpty
                        ? 'Klik tombol "Servis Baru" untuk mencatat unit yang diterima.'
                        : 'Coba ubah kata kunci atau filter status di atas.',
                  );
                }

                if (isWide) {
                  return _ServiceDataTable(
                    orders: filtered,
                    now: now,
                    isAdmin: isAdmin,
                    onTap: (order) {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => ServiceDetailPage(orderId: order.id),
                        ),
                      );
                    },
                    onWhatsApp: (order) =>
                        contactCustomerViaWhatsApp(context, order),
                    onDelete: isAdmin ? _confirmAndDelete : null,
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 96),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, idx) {
                    final order = filtered[idx];
                    return ServiceCard(
                      order: order,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                ServiceDetailPage(orderId: order.id),
                          ),
                        );
                      },
                      onWhatsApp: () =>
                          contactCustomerViaWhatsApp(context, order),
                      onDelete:
                          isAdmin ? () => _confirmAndDelete(order) : null,
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ServiceDataTable extends StatelessWidget {
  const _ServiceDataTable({
    required this.orders,
    required this.now,
    required this.isAdmin,
    required this.onTap,
    required this.onWhatsApp,
    this.onDelete,
  });

  final List<ServiceOrder> orders;
  final DateTime now;
  final bool isAdmin;
  final ValueChanged<ServiceOrder> onTap;
  final ValueChanged<ServiceOrder> onWhatsApp;
  final ValueChanged<ServiceOrder>? onDelete;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: ConstrainedBox(
                  constraints: BoxConstraints(minWidth: constraints.maxWidth),
                  child: DataTable(
                    showCheckboxColumn: false,
                    headingRowColor: WidgetStatePropertyAll(
                      cs.surfaceContainerHighest.withValues(alpha: 0.55),
                    ),
                    headingTextStyle: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 12.5,
                      color: cs.onSurface,
                    ),
                    dataRowMinHeight: 58,
                    dataRowMaxHeight: 72,
                    columnSpacing: 20,
                    columns: const [
                      DataColumn(label: Text('Kode')),
                      DataColumn(label: Text('Pelanggan & HP')),
                      DataColumn(label: Text('Unit')),
                      DataColumn(label: Text('Keluhan / Cancel')),
                      DataColumn(label: Text('Status')),
                      DataColumn(label: Text('Batas Alarm')),
                      DataColumn(label: Text('Biaya')),
                      DataColumn(label: Text('Aksi')),
                    ],
                    rows: orders.map((order) {
                      final status = ServiceStatus.fromCode(order.status);
                      final statusColor =
                          ServiceAlarmHelper.statusColor(status);
                      final alarm = ServiceAlarmHelper.activeAlarmFor(
                        order,
                        now: now,
                      );
                      final cost = order.finalCost > 0
                          ? order.finalCost
                          : order.estimatedCost;

                      return DataRow(
                        onSelectChanged: (_) => onTap(order),
                        color: alarm != null && alarm.isOverdue
                            ? WidgetStatePropertyAll(
                                const Color(0xFFB91C1C).withValues(alpha: 0.05),
                              )
                            : null,
                        cells: [
                          DataCell(
                            Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  order.serviceCode,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12.5,
                                  ),
                                ),
                                if (AppFormatters.isProvisionalServiceCode(
                                    order.serviceCode))
                                  Container(
                                    margin: const EdgeInsets.only(top: 2),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 1,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFD97706)
                                          .withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(
                                        color: const Color(0xFFD97706)
                                            .withValues(alpha: 0.45),
                                      ),
                                    ),
                                    child: const Text(
                                      'Sementara',
                                      style: TextStyle(
                                        fontSize: 9.8,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFFB45309),
                                      ),
                                    ),
                                  ),
                                Text(
                                  AppFormatters.dateNumeric(order.receivedAt),
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: cs.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          DataCell(
                            SizedBox(
                              width: 170,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    order.customerName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                    ),
                                  ),
                                  Text(
                                    order.customerPhone.isEmpty
                                        ? '-'
                                        : order.customerPhone,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: cs.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          DataCell(
                            SizedBox(
                              width: 160,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    order.brandModel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 12.8,
                                    ),
                                  ),
                                  Text(
                                    order.deviceType,
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: cs.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          DataCell(
                            SizedBox(
                              width: 200,
                              child: Text(
                                status == ServiceStatus.dibatalkan &&
                                        order.cancelReason.isNotEmpty
                                    ? 'Cancel: ${order.cancelReason}'
                                    : order.complaint,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.2,
                                  color: status == ServiceStatus.dibatalkan
                                      ? statusColor
                                      : cs.onSurface,
                                ),
                              ),
                            ),
                          ),
                          DataCell(
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: statusColor.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: statusColor.withValues(alpha: 0.35),
                                ),
                              ),
                              child: Text(
                                status.label,
                                style: TextStyle(
                                  color: statusColor,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          DataCell(
                            alarm == null
                                ? Text(
                                    'Selesai / Nonaktif',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: cs.onSurfaceVariant,
                                    ),
                                  )
                                : Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        alarm.countdownText,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 12,
                                          color: alarm.accentColor,
                                        ),
                                      ),
                                      Text(
                                        AppFormatters.dateTime(alarm.dueAt),
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: cs.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                          DataCell(
                            Text(
                              cost > 0 ? AppFormatters.rupiah(cost) : '-',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 12.5,
                                color: cs.primary,
                              ),
                            ),
                          ),
                          DataCell(
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'Lihat Detail',
                                  visualDensity: VisualDensity.compact,
                                  icon: const Icon(
                                    Icons.open_in_new_rounded,
                                    size: 19,
                                  ),
                                  onPressed: () => onTap(order),
                                ),
                                IconButton(
                                  tooltip: 'WhatsApp',
                                  visualDensity: VisualDensity.compact,
                                  icon: const Icon(
                                    Icons.chat_outlined,
                                    size: 19,
                                    color: Color(0xFF15803D),
                                  ),
                                  onPressed: () => onWhatsApp(order),
                                ),
                                if (onDelete != null)
                                  IconButton(
                                    tooltip: 'Hapus Servis (Admin)',
                                    visualDensity: VisualDensity.compact,
                                    icon: Icon(
                                      Icons.delete_outline_rounded,
                                      size: 19,
                                      color: cs.error,
                                    ),
                                    onPressed: () => onDelete!(order),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
