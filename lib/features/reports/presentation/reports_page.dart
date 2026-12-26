import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/platform_info.dart';
import '../../../core/utils/service_alarm_helper.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/empty_state.dart';
import '../../auth/providers/auth_provider.dart';
import '../../services/presentation/service_detail_page.dart';
import '../providers/reports_provider.dart';
import '../services/excel_export_service.dart';
import '../services/pdf_export_service.dart';

/// Halaman Laporan Servis per rentang tanggal dengan ekspor Excel & PDF.
class ReportsPage extends ConsumerStatefulWidget {
  const ReportsPage({super.key});

  @override
  ConsumerState<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends ConsumerState<ReportsPage> {
  bool _exporting = false;

  Future<void> _pickRange() async {
    final current = ref.read(reportDateRangeProvider);
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 3),
      lastDate: DateTime(now.year + 1),
      initialDateRange: current,
      locale: const Locale('id', 'ID'),
    );
    if (picked != null) {
      ref.read(reportDateRangeProvider.notifier).state = picked;
    }
  }

  Future<void> _exportExcel(ServiceReportSummary summary, bool isAdmin) async {
    setState(() => _exporting = true);
    try {
      final file = await ExcelExportService.exportAndShare(
        summary,
        includeInternalCost: isAdmin,
      );
      if (mounted) {
        showAppSnackBar(
          context,
          PlatformInfo.isWindows
              ? 'Excel tersimpan di: ${file.path}'
              : 'File Excel laporan servis siap dibagikan.',
        );
      }
    } catch (e) {
      if (mounted) {
        showAppSnackBar(
          context,
          e.toString().replaceFirst('Bad state: ', ''),
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _exportPdf(ServiceReportSummary summary, bool isAdmin) async {
    setState(() => _exporting = true);
    try {
      final savedPath = await PdfExportService.sharePdf(
        summary,
        includeInternalCost: isAdmin,
      );
      if (mounted && PlatformInfo.isWindows && savedPath != null) {
        showAppSnackBar(context, 'PDF tersimpan di: $savedPath');
      }
    } catch (e) {
      if (mounted) {
        showAppSnackBar(context, 'Gagal ekspor PDF: $e', isError: true);
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final summaryAsync = ref.watch(serviceReportSummaryProvider);
    final range = ref.watch(reportDateRangeProvider);
    final isAdmin = ref.watch(isAdminProvider);
    final cs = Theme.of(context).colorScheme;
    final isWide = MediaQuery.sizeOf(context).width >= kWideLayoutBreakpoint;

    return Scaffold(
      appBar: AppBar(title: const Text('Laporan Servis')),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          isWide ? 24 : 16,
          12,
          isWide ? 24 : 16,
          36,
        ),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.date_range_rounded),
              title: const Text(
                'Rentang Tanggal',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                '${AppFormatters.date(range.start)} — ${AppFormatters.date(range.end)}',
              ),
              trailing: const Icon(Icons.edit_calendar_outlined),
              onTap: _pickRange,
            ),
          ),
          const SizedBox(height: 14),
          summaryAsync.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(),
              ),
            ),
            error: (e, _) => Center(child: Text('Gagal memuat laporan: $e')),
            data: (s) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _ReportMetric(
                          label: 'Total Servis',
                          value: '${s.totalCount}',
                          color: cs.primary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _ReportMetric(
                          label: 'Aktif',
                          value: '${s.activeCount}',
                          color: AppTheme.warningColor,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _ReportMetric(
                          label: 'Diambil',
                          value: '${s.pickedUpCount}',
                          color: AppTheme.successColor,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _ReportMetric(
                          label: 'Cancel',
                          value: '${s.cancelledCount}',
                          color: AppTheme.dangerColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Pendapatan (Selesai/Diambil)'),
                              Text(
                                AppFormatters.rupiah(s.totalRevenue),
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: cs.primary,
                                ),
                              ),
                            ],
                          ),
                          if (isAdmin) ...[
                            const SizedBox(height: 6),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('Total Modal (Admin)'),
                                Text(
                                    AppFormatters.rupiah(s.totalInternalCost)),
                              ],
                            ),
                            const Divider(height: 16),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Estimasi Laba Bersih',
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                                Text(
                                  AppFormatters.rupiah(s.estimatedProfit),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.successColor,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: (_exporting || s.orders.isEmpty)
                              ? null
                              : () => _exportExcel(s, isAdmin),
                          icon: const Icon(Icons.table_chart_outlined),
                          label: const Text('Ekspor Excel'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: (_exporting || s.orders.isEmpty)
                              ? null
                              : () => _exportPdf(s, isAdmin),
                          icon: const Icon(Icons.picture_as_pdf_outlined),
                          label: const Text('Ekspor PDF'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (s.orders.isEmpty)
                    const EmptyState(
                      icon: Icons.assessment_outlined,
                      title: 'Tidak ada data pada rentang ini',
                      subtitle:
                          'Pilih rentang tanggal lain untuk melihat riwayat servis.',
                    )
                  else if (isWide)
                    Card(
                      clipBehavior: Clip.antiAlias,
                      child: LayoutBuilder(
                        builder: (context, constraints) => SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minWidth: constraints.maxWidth,
                            ),
                            child: DataTable(
                          showCheckboxColumn: false,
                          headingRowColor: WidgetStatePropertyAll(
                            cs.surfaceContainerHighest.withValues(alpha: 0.55),
                          ),
                          columns: [
                            const DataColumn(label: Text('Kode')),
                            const DataColumn(label: Text('Tgl Masuk')),
                            const DataColumn(label: Text('Pelanggan')),
                            const DataColumn(label: Text('Unit')),
                            const DataColumn(label: Text('Status')),
                            const DataColumn(label: Text('Biaya')),
                            if (isAdmin) const DataColumn(label: Text('Modal')),
                          ],
                          rows: s.orders.map((o) {
                            final status = ServiceStatus.fromCode(o.status);
                            final cost =
                                o.finalCost > 0 ? o.finalCost : o.estimatedCost;
                            return DataRow(
                              onSelectChanged: (_) {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        ServiceDetailPage(orderId: o.id),
                                  ),
                                );
                              },
                              cells: [
                                DataCell(Text(
                                  o.serviceCode,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                )),
                                DataCell(
                                  Text(AppFormatters.dateNumeric(o.receivedAt)),
                                ),
                                DataCell(Text(o.customerName)),
                                DataCell(
                                  Text('${o.deviceType} ${o.brandModel}'),
                                ),
                                DataCell(
                                  Text(
                                    status == ServiceStatus.dibatalkan &&
                                            o.cancelReason.isNotEmpty
                                        ? 'Cancel (${o.cancelReason})'
                                        : status.label,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: ServiceAlarmHelper.statusColor(
                                        status,
                                      ),
                                    ),
                                  ),
                                ),
                                DataCell(Text(AppFormatters.rupiah(cost))),
                                if (isAdmin)
                                  DataCell(
                                    Text(AppFormatters.rupiah(o.internalCost)),
                                  ),
                              ],
                            );
                          }).toList(),
                            ),
                          ),
                        ),
                      ),
                    )
                  else
                    Card(
                      child: Column(
                        children: [
                          for (var i = 0; i < s.orders.length; i++) ...[
                            if (i > 0) const Divider(height: 1),
                            ListTile(
                              title: Text(
                                '${s.orders[i].customerName} • ${s.orders[i].brandModel}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.8,
                                ),
                              ),
                              subtitle: Text(
                                '${s.orders[i].serviceCode} • ${AppFormatters.date(s.orders[i].receivedAt)} • '
                                '${ServiceStatus.fromCode(s.orders[i].status).label}'
                                '${s.orders[i].cancelReason.isNotEmpty ? ' (${s.orders[i].cancelReason})' : ''}',
                                style: const TextStyle(fontSize: 12),
                              ),
                              trailing: Text(
                                AppFormatters.rupiah(
                                  s.orders[i].finalCost > 0
                                      ? s.orders[i].finalCost
                                      : s.orders[i].estimatedCost,
                                ),
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12.5,
                                  color: ServiceAlarmHelper.statusColor(
                                    ServiceStatus.fromCode(s.orders[i].status),
                                  ),
                                ),
                              ),
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => ServiceDetailPage(
                                      orderId: s.orders[i].id,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ReportMetric extends StatelessWidget {
  const _ReportMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: color,
              ),
            ),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 10.5),
            ),
          ],
        ),
      ),
    );
  }
}
