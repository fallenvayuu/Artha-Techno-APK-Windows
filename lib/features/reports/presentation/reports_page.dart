import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/database/app_database.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/liquid_glass_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/platform_info.dart';
import '../../../core/utils/service_alarm_helper.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/glass/glass.dart';
import '../../auth/providers/auth_provider.dart';
import '../../services/presentation/service_detail_page.dart';
import '../providers/reports_provider.dart';
import '../services/excel_export_service.dart';
import '../services/pdf_export_service.dart';

/// Halaman Laporan Servis (Liquid Glass Biru Laut):
/// Filter tanggal -> 4 kartu statistik (angka 28 tabular) -> total uang ->
/// Ekspor Excel (utama) & PDF (kedua) -> tabel kaca / daftar.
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
    final glass = LiquidGlassTheme.of(context);
    final isWide = MediaQuery.sizeOf(context).width >= kWideLayoutBreakpoint;
    final hPad = isWide ? glass.pagePaddingDesktop : glass.pagePaddingMobile;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text('Laporan Servis', style: glass.titleStyle()),
      ),
      body: summaryAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Gagal memuat laporan: $e')),
        data: (s) {
          final tableColumns = <GlassTableColumn<ServiceOrder>>[
            GlassTableColumn<ServiceOrder>(
              label: 'Kode',
              width: 120,
              cellBuilder: (ctx, o, _) => Text(
                o.serviceCode,
                style: glass.bodyStyle(weight: FontWeight.w700).copyWith(
                      fontSize: 12.5,
                    ),
              ),
            ),
            GlassTableColumn<ServiceOrder>(
              label: 'Tgl Masuk',
              width: 105,
              cellBuilder: (ctx, o, _) => Text(
                AppFormatters.dateNumeric(o.receivedAt),
                style: glass.captionStyle(),
              ),
            ),
            GlassTableColumn<ServiceOrder>(
              label: 'Pelanggan',
              flex: 2,
              cellBuilder: (ctx, o, _) => Text(
                o.customerName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: glass.bodyStyle(weight: FontWeight.w600).copyWith(
                      fontSize: 12.8,
                    ),
              ),
            ),
            GlassTableColumn<ServiceOrder>(
              label: 'Unit',
              flex: 2,
              cellBuilder: (ctx, o, _) => Text(
                '${o.deviceType} ${o.brandModel}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: glass.captionStyle(color: glass.textPrimary),
              ),
            ),
            GlassTableColumn<ServiceOrder>(
              label: 'Status',
              width: 150,
              cellBuilder: (ctx, o, _) {
                final status = ServiceStatus.fromCode(o.status);
                return GlassStatusChip.status(
                  label: status == ServiceStatus.dibatalkan &&
                          o.cancelReason.isNotEmpty
                      ? 'Cancel (${o.cancelReason})'
                      : status.label,
                  color: ServiceAlarmHelper.statusColor(status),
                );
              },
            ),
            GlassTableColumn<ServiceOrder>(
              label: 'Biaya',
              width: 118,
              alignment: Alignment.centerRight,
              cellBuilder: (ctx, o, _) {
                final cost = o.finalCost > 0 ? o.finalCost : o.estimatedCost;
                return Text(
                  AppFormatters.rupiah(cost),
                  style: glass.bodyStyle(weight: FontWeight.w700).copyWith(
                        fontSize: 12.5,
                      ),
                );
              },
            ),
            if (isAdmin)
              GlassTableColumn<ServiceOrder>(
                label: 'Modal',
                width: 108,
                alignment: Alignment.centerRight,
                cellBuilder: (ctx, o, _) => Text(
                  AppFormatters.rupiah(o.internalCost),
                  style: glass.captionStyle(),
                ),
              ),
          ];

          return ListView(
            padding: EdgeInsets.fromLTRB(hPad, 8, hPad, isWide ? 28 : 110),
            children: [
              // Filter rentang tanggal
              GlassCard(
                onTap: _pickRange,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: glass.primaryAccent
                            .withValues(alpha: glass.isDark ? 0.28 : 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.date_range_rounded,
                        color: glass.isDark
                            ? glass.sheenStart
                            : glass.primaryAccent,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Rentang Tanggal',
                            style: glass.captionStyle(weight: FontWeight.w700),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${AppFormatters.date(range.start)} — ${AppFormatters.date(range.end)}',
                            style: glass.bodyStyle(weight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.edit_calendar_outlined,
                      color: glass.textSecondary,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // 4 kartu statistik (angka besar 28 tabular)
              if (isWide)
                Row(
                  children: [
                    Expanded(
                      child: _ReportMetric(
                        label: 'Total Servis',
                        value: '${s.totalCount}',
                        color: glass.primaryAccent,
                      ),
                    ),
                    SizedBox(width: glass.cardGap),
                    Expanded(
                      child: _ReportMetric(
                        label: 'Aktif',
                        value: '${s.activeCount}',
                        color: AppTheme.warningColor,
                      ),
                    ),
                    SizedBox(width: glass.cardGap),
                    Expanded(
                      child: _ReportMetric(
                        label: 'Diambil',
                        value: '${s.pickedUpCount}',
                        color: AppTheme.successColor,
                      ),
                    ),
                    SizedBox(width: glass.cardGap),
                    Expanded(
                      child: _ReportMetric(
                        label: 'Cancel',
                        value: '${s.cancelledCount}',
                        color: glass.danger,
                      ),
                    ),
                  ],
                )
              else
                Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _ReportMetric(
                            label: 'Total Servis',
                            value: '${s.totalCount}',
                            color: glass.primaryAccent,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _ReportMetric(
                            label: 'Aktif',
                            value: '${s.activeCount}',
                            color: AppTheme.warningColor,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _ReportMetric(
                            label: 'Diambil',
                            value: '${s.pickedUpCount}',
                            color: AppTheme.successColor,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _ReportMetric(
                            label: 'Cancel',
                            value: '${s.cancelledCount}',
                            color: glass.danger,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

              const SizedBox(height: 14),

              // Ringkasan uang
              GlassCard(
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Pendapatan (Selesai/Diambil)',
                          style: glass.bodyStyle(),
                        ),
                        Text(
                          AppFormatters.rupiah(s.totalRevenue),
                          style: glass.subtitleStyle(
                            color: glass.readableStatusTextColor(
                              glass.primaryAccent,
                            ),
                            weight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    if (isAdmin) ...[
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Total Modal (Admin)',
                            style: glass.bodyStyle(color: glass.textSecondary),
                          ),
                          Text(
                            AppFormatters.rupiah(s.totalInternalCost),
                            style: glass.bodyStyle(),
                          ),
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Divider(
                          height: 1,
                          color: glass.subtleDividerColor,
                        ),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Estimasi Laba Bersih',
                            style: glass.bodyStyle(weight: FontWeight.w800),
                          ),
                          Text(
                            AppFormatters.rupiah(s.estimatedProfit),
                            style: glass.subtitleStyle(
                              color: glass.readableStatusTextColor(
                                AppTheme.successColor,
                              ),
                              weight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // Ekspor Excel (utama) & PDF (kedua)
              Row(
                children: [
                  Expanded(
                    child: GlassButton(
                      label: 'Ekspor Excel',
                      icon: Icons.table_chart_outlined,
                      expand: true,
                      isLoading: _exporting,
                      onPressed: (_exporting || s.orders.isEmpty)
                          ? null
                          : () => _exportExcel(s, isAdmin),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: GlassButton(
                      label: 'Ekspor PDF',
                      variant: GlassButtonVariant.secondary,
                      icon: Icons.picture_as_pdf_outlined,
                      expand: true,
                      onPressed: (_exporting || s.orders.isEmpty)
                          ? null
                          : () => _exportPdf(s, isAdmin),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              if (s.orders.isEmpty)
                GlassCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 34,
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.assessment_outlined,
                        size: 36,
                        color: glass.primaryAccent,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Tidak ada data servis pada rentang tanggal ini.',
                        textAlign: TextAlign.center,
                        style: glass.bodyStyle(color: glass.textSecondary),
                      ),
                      const SizedBox(height: 14),
                      GlassButton(
                        label: 'Ubah Rentang Tanggal',
                        variant: GlassButtonVariant.secondary,
                        onPressed: _pickRange,
                      ),
                    ],
                  ),
                )
              else if (isWide)
                SizedBox(
                  height: (44 + (s.orders.length.clamp(1, 10) * 52.0)).clamp(
                    220,
                    540,
                  ),
                  child: GlassDataTable<ServiceOrder>(
                    items: s.orders,
                    columns: tableColumns,
                    minWidth: 780,
                    onRowTap: (o, _) {
                      Navigator.of(context).push(
                        GlassTransitions.detailRoute(
                          context,
                          ServiceDetailPage(orderId: o.id),
                        ),
                      );
                    },
                  ),
                )
              else
                GlassCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (var i = 0; i < s.orders.length; i++) ...[
                        if (i > 0)
                          Divider(height: 1, color: glass.subtleDividerColor),
                        ListTile(
                          title: Text(
                            '${s.orders[i].customerName} • ${s.orders[i].brandModel}',
                            style: glass.bodyStyle(weight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            '${s.orders[i].serviceCode} • ${AppFormatters.date(s.orders[i].receivedAt)} • '
                            '${ServiceStatus.fromCode(s.orders[i].status).label}'
                            '${s.orders[i].cancelReason.isNotEmpty ? ' (${s.orders[i].cancelReason})' : ''}',
                            style: glass.captionStyle(),
                          ),
                          trailing: Text(
                            AppFormatters.rupiah(
                              s.orders[i].finalCost > 0
                                  ? s.orders[i].finalCost
                                  : s.orders[i].estimatedCost,
                            ),
                            style: glass.bodyStyle(
                              weight: FontWeight.w800,
                              color: glass.readableStatusTextColor(
                                ServiceAlarmHelper.statusColor(
                                  ServiceStatus.fromCode(s.orders[i].status),
                                ),
                              ),
                            ).copyWith(fontSize: 12.5),
                          ),
                          onTap: () {
                            Navigator.of(context).push(
                              GlassTransitions.detailRoute(
                                context,
                                ServiceDetailPage(orderId: s.orders[i].id),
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
    final glass = LiquidGlassTheme.of(context);
    return GlassCard(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: glass.captionStyle(weight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: glass.statStyle(
              size: 28,
              color: glass.readableStatusTextColor(color),
            ),
          ),
        ],
      ),
    );
  }
}
