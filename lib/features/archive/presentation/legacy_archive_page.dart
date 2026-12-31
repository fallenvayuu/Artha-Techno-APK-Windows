import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/theme/liquid_glass_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/glass/glass.dart';
import '../../auth/providers/auth_provider.dart';
import '../../dot_matrix/models/nota_print_model.dart';
import '../../dot_matrix/presentation/widgets/dot_matrix_preview_dialog.dart';
import '../../dot_matrix/providers/dot_matrix_provider.dart';
import '../models/archive_models.dart';
import '../providers/archive_provider.dart';
import 'widgets/import_mysql_dialog.dart';

/// Menu **Arsip Lama** (khusus Windows, Liquid Glass Biru Laut):
/// - Impor .SQL di kanan atas (hanya Admin).
/// - `GlassDataTable` baris 52 px dengan header menempel blur & pemuatan bertahap saat digulir.
/// - Terpisah penuh dari `service_orders`, Firestore, dan alarm.
class LegacyArchivePage extends ConsumerStatefulWidget {
  const LegacyArchivePage({super.key});

  @override
  ConsumerState<LegacyArchivePage> createState() => _LegacyArchivePageState();
}

class _LegacyArchivePageState extends ConsumerState<LegacyArchivePage> {
  static const int _pageSize = 30;

  final _searchCtrl = TextEditingController();
  int _visibleLimit = _pageSize;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _openDetail(ArchiveService service) {
    GlassTransitions.showScaleDialog<void>(
      context: context,
      builder: (_) => _ArchiveDetailDialog(service: service),
    );
  }

  @override
  Widget build(BuildContext context) {
    final servicesAsync = ref.watch(allArchiveServicesProvider);
    final query = ref.watch(archiveSearchQueryProvider).trim().toLowerCase();
    final filter = ref.watch(archiveStatusFilterProvider);
    final isAdmin = ref.watch(isAdminProvider);
    final glass = LiquidGlassTheme.of(context);

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text('Arsip Lama (MySQL)', style: glass.titleStyle()),
        actions: [
          if (isAdmin)
            Padding(
              padding: const EdgeInsets.only(right: 24),
              child: GlassButton(
                label: 'Import .SQL',
                icon: Icons.upload_file_rounded,
                onPressed: () => showImportMysqlDialog(context, ref),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          // Banner isolasi lokal
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 4, 24, 10),
            child: GlassCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              radius: 14,
              showShadow: false,
              child: Row(
                children: [
                  Icon(
                    Icons.lock_outline_rounded,
                    size: 18,
                    color: glass.sheenEnd,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Arsip lokal khusus Windows — tidak disinkronkan ke Firestore/HP, '
                      'tidak memicu alarm, dan kode lama (SRV-...) tetap dipertahankan.',
                      style: glass.captionStyle(
                        color: glass.textPrimary,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Pencarian kaca
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 10),
            child: GlassInput.search(
              controller: _searchCtrl,
              hintText:
                  'Cari kode servis, nama pelanggan, HP, merek, atau tipe...',
              onChanged: (v) {
                setState(() => _visibleLimit = _pageSize);
                ref.read(archiveSearchQueryProvider.notifier).state = v;
              },
              onClear: () {
                _searchCtrl.clear();
                setState(() => _visibleLimit = _pageSize);
                ref.read(archiveSearchQueryProvider.notifier).state = '';
              },
            ),
          ),

          // Filter status
          SizedBox(
            height: 40,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              scrollDirection: Axis.horizontal,
              itemCount: ArchiveStatusFilter.values.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, idx) {
                final f = ArchiveStatusFilter.values[idx];
                return GlassStatusChip(
                  label: f.label,
                  selected: filter == f,
                  onTap: () {
                    setState(() => _visibleLimit = _pageSize);
                    ref.read(archiveStatusFilterProvider.notifier).state = f;
                  },
                );
              },
            ),
          ),

          const SizedBox(height: 10),

          Expanded(
            child: servicesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) =>
                  Center(child: Text('Gagal memuat arsip lama: $e')),
              data: (all) {
                if (all.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.all(24),
                    child: GlassCard(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.archive_outlined,
                            size: 36,
                            color: glass.primaryAccent,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Belum ada data Arsip Lama.',
                            style: glass.subtitleStyle(),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            isAdmin
                                ? 'Klik tombol "Import .SQL" di kanan atas atau buka Pengaturan > Import Database.'
                                : 'Minta Admin untuk mengimpor file dump MySQL (.SQL) di menu Pengaturan.',
                            textAlign: TextAlign.center,
                            style: glass.captionStyle(),
                          ),
                          if (isAdmin) ...[
                            const SizedBox(height: 16),
                            GlassButton(
                              label: 'Import .SQL',
                              icon: Icons.upload_file_rounded,
                              onPressed: () =>
                                  showImportMysqlDialog(context, ref),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                }

                final filterStatus = filter.status;
                final filtered = all.where((row) {
                  final rowStatus =
                      LegacyServiceStatus.fromCode(row.statusCode);
                  if (filterStatus != null && rowStatus != filterStatus) {
                    return false;
                  }
                  if (query.isEmpty) return true;
                  final haystack = [
                    row.serviceCode,
                    row.customerName,
                    row.customerPhone,
                    row.brand,
                    row.modelType,
                    row.complaints,
                  ].join(' ').toLowerCase();
                  return haystack.contains(query);
                }).toList();

                final countByStatus = <LegacyServiceStatus, int>{
                  for (final s in LegacyServiceStatus.values) s: 0,
                };
                for (final r in all) {
                  final st = LegacyServiceStatus.fromCode(r.statusCode);
                  countByStatus[st] = (countByStatus[st] ?? 0) + 1;
                }

                final displayed = filtered.take(_visibleLimit).toList();
                final hasMore = displayed.length < filtered.length;

                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Menampilkan ${displayed.length} dari ${filtered.length} arsip (${all.length} total)  •  '
                          'Dikerjakan: ${countByStatus[LegacyServiceStatus.dikerjakan]}  •  '
                          'Selesai: ${countByStatus[LegacyServiceStatus.selesai]}  •  '
                          'Diambil: ${countByStatus[LegacyServiceStatus.diambil]}  •  '
                          'Cancel: ${countByStatus[LegacyServiceStatus.cancel]}',
                          style: glass.captionStyle(weight: FontWeight.w600),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                        child: GlassDataTable<ArchiveService>(
                          items: displayed,
                          minWidth: 920,
                          onRowTap: (s, _) => _openDetail(s),
                          onScrollNearEnd: hasMore
                              ? () {
                                  setState(() {
                                    _visibleLimit =
                                        (_visibleLimit + _pageSize).clamp(
                                      0,
                                      filtered.length,
                                    );
                                  });
                                }
                              : null,
                          emptyIcon: Icons.filter_alt_off_outlined,
                          emptyMessage:
                              'Tidak ada arsip yang cocok dengan filter saat ini.',
                          emptyActionLabel: 'Reset Filter',
                          onEmptyAction: () {
                            _searchCtrl.clear();
                            setState(() => _visibleLimit = _pageSize);
                            ref
                                .read(archiveSearchQueryProvider.notifier)
                                .state = '';
                            ref
                                .read(archiveStatusFilterProvider.notifier)
                                .state = ArchiveStatusFilter.semua;
                          },
                          columns: [
                            GlassTableColumn<ArchiveService>(
                              label: 'Kode',
                              width: 132,
                              cellBuilder: (ctx, s, _) => Text(
                                s.serviceCode,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: glass
                                    .bodyStyle(weight: FontWeight.w800)
                                    .copyWith(fontSize: 12.2),
                              ),
                            ),
                            GlassTableColumn<ArchiveService>(
                              label: 'Tanggal',
                              width: 96,
                              cellBuilder: (ctx, s, _) => Text(
                                s.serviceDate != null
                                    ? AppFormatters.dateNumeric(s.serviceDate!)
                                    : '-',
                                style: glass.captionStyle(),
                              ),
                            ),
                            GlassTableColumn<ArchiveService>(
                              label: 'Pelanggan & HP',
                              flex: 2,
                              cellBuilder: (ctx, s, _) => Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    s.customerName.isEmpty
                                        ? '-'
                                        : s.customerName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: glass
                                        .bodyStyle(weight: FontWeight.w700)
                                        .copyWith(fontSize: 12.8),
                                  ),
                                  Text(
                                    s.customerPhone.isEmpty
                                        ? '-'
                                        : s.customerPhone,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: glass
                                        .captionStyle()
                                        .copyWith(fontSize: 11),
                                  ),
                                ],
                              ),
                            ),
                            GlassTableColumn<ArchiveService>(
                              label: 'Merek & Tipe',
                              flex: 2,
                              cellBuilder: (ctx, s, _) => Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    s.brand.isEmpty ? '-' : s.brand,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: glass
                                        .bodyStyle(weight: FontWeight.w600)
                                        .copyWith(fontSize: 12.5),
                                  ),
                                  if (s.modelType.isNotEmpty)
                                    Text(
                                      s.modelType,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: glass
                                          .captionStyle()
                                          .copyWith(fontSize: 11),
                                    ),
                                ],
                              ),
                            ),
                            GlassTableColumn<ArchiveService>(
                              label: 'Kerusakan',
                              flex: 2,
                              cellBuilder: (ctx, s, _) => Text(
                                s.complaints.isEmpty ? '-' : s.complaints,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: glass.captionStyle(
                                  color: glass.textPrimary,
                                ),
                              ),
                            ),
                            GlassTableColumn<ArchiveService>(
                              label: 'Status',
                              width: 120,
                              cellBuilder: (ctx, s, _) {
                                final st =
                                    LegacyServiceStatus.fromCode(s.statusCode);
                                return GlassStatusChip.status(
                                  label: st.label,
                                  color: st.color,
                                );
                              },
                            ),
                            GlassTableColumn<ArchiveService>(
                              label: 'Total',
                              width: 108,
                              alignment: Alignment.centerRight,
                              cellBuilder: (ctx, s, _) => Text(
                                s.totalAmount > 0
                                    ? AppFormatters.rupiah(s.totalAmount)
                                    : '-',
                                style: glass
                                    .bodyStyle(
                                      weight: FontWeight.w700,
                                      color: glass.isDark
                                          ? glass.textPrimary
                                          : glass.primaryAccentDeep,
                                    )
                                    .copyWith(fontSize: 12.4),
                              ),
                            ),
                            GlassTableColumn<ArchiveService>(
                              label: 'Aksi',
                              width: 56,
                              alignment: Alignment.centerRight,
                              cellBuilder: (ctx, s, _) => IconButton(
                                tooltip: 'Lihat Detail & Item',
                                visualDensity: VisualDensity.compact,
                                icon: const Icon(
                                  Icons.open_in_new_rounded,
                                  size: 18,
                                ),
                                onPressed: () => _openDetail(s),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ArchiveDetailDialog extends ConsumerWidget {
  const _ArchiveDetailDialog({required this.service});
  final ArchiveService service;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final glass = LiquidGlassTheme.of(context);
    final isAdmin = ref.watch(isAdminProvider);
    final itemsAsync =
        ref.watch(archiveItemsByServiceProvider(service.serviceCode));
    final status = LegacyServiceStatus.fromCode(service.statusCode);

    return AlertDialog(
      backgroundColor: glass.fillFor(LiquidGlassTier.dense),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(glass.panelRadius),
        side: BorderSide(color: glass.glassBorderColor),
      ),
      title: Row(
        children: [
          Icon(Icons.archive_outlined, color: glass.sheenEnd),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Arsip ${service.serviceCode}',
              style: glass.subtitleStyle(),
            ),
          ),
          GlassStatusChip.status(label: status.label, color: status.color),
        ],
      ),
      content: SizedBox(
        width: 680,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              _DetailSection(
                title: 'Pelanggan & Unit',
                rows: [
                  ('Kode Pelanggan', service.customerCode),
                  ('Nama Pelanggan', service.customerName),
                  ('No. HP / Telp', service.customerPhone),
                  ('Alamat', service.customerAddress),
                  ('Merek (barang)', service.brand),
                  ('Tipe / Model', service.modelType),
                  if (service.serialOrImei.isNotEmpty)
                    ('No. Seri / IMEI', service.serialOrImei),
                  ('Kelengkapan', service.accessories),
                  ('Kerusakan', service.complaints),
                ],
              ),
              const SizedBox(height: 12),
              _DetailSection(
                title: 'Waktu & Petugas',
                rows: [
                  (
                    'Tanggal Masuk',
                    service.serviceDate != null
                        ? AppFormatters.dateTime(service.serviceDate!)
                        : '-',
                  ),
                  (
                    'Tanggal Kembali',
                    service.returnDate != null
                        ? AppFormatters.dateTime(service.returnDate!)
                        : '-',
                  ),
                  ('Status Asli MySQL', service.rawStatus),
                  ('Operator', service.operatorName),
                  ('Teknisi', service.technicianName),
                  ('Pembayaran', service.paymentMethod),
                ],
              ),
              const SizedBox(height: 12),
              _DetailSection(
                title: 'Ringkasan Biaya',
                rows: [
                  ('Jasa', AppFormatters.rupiah(service.serviceFee)),
                  ('Sparepart', AppFormatters.rupiah(service.sparePartFee)),
                  ('Diskon', AppFormatters.rupiah(service.discount)),
                  ('Total', AppFormatters.rupiah(service.totalAmount)),
                  if (isAdmin) ...[
                    ('Total HPP (Admin)', AppFormatters.rupiah(service.totalHpp)),
                    (
                      'Laba Rugi (Admin)',
                      AppFormatters.rupiah(service.totalProfit),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 14),
              Text(
                'Daftar Item Servis (itemservis)',
                style: glass.bodyStyle(weight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              itemsAsync.when(
                loading: () => const Center(
                  child: Padding(
                    padding: EdgeInsets.all(12),
                    child: CircularProgressIndicator(),
                  ),
                ),
                error: (e, _) => Text(
                  'Gagal memuat item: $e',
                  style: glass.captionStyle(color: glass.danger),
                ),
                data: (items) {
                  if (items.isEmpty) {
                    return GlassCard(
                      padding: const EdgeInsets.all(12),
                      radius: 12,
                      showShadow: false,
                      child: Text(
                        'Tidak ada rincian itemservis untuk kode ini.',
                        style: glass.captionStyle(),
                      ),
                    );
                  }
                  return GlassCard(
                    padding: EdgeInsets.zero,
                    radius: 14,
                    showShadow: false,
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        headingRowHeight: 38,
                        dataRowMinHeight: 40,
                        dataRowMaxHeight: 54,
                        columnSpacing: 14,
                        columns: [
                          const DataColumn(label: Text('Kode')),
                          const DataColumn(label: Text('Nama Item')),
                          const DataColumn(label: Text('Jenis')),
                          const DataColumn(label: Text('Qty')),
                          const DataColumn(label: Text('Harga')),
                          const DataColumn(label: Text('Jumlah')),
                          if (isAdmin) const DataColumn(label: Text('HPP')),
                        ],
                        rows: items.map((it) {
                          final qtyLabel = it.qty == it.qty.roundToDouble()
                              ? it.qty.round().toString()
                              : it.qty.toStringAsFixed(2);
                          return DataRow(
                            cells: [
                              DataCell(
                                Text(
                                  it.itemCode.isEmpty ? '-' : it.itemCode,
                                  style: glass.captionStyle(),
                                ),
                              ),
                              DataCell(
                                SizedBox(
                                  width: 210,
                                  child: Text(
                                    it.itemName.isEmpty ? '-' : it.itemName,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: glass
                                        .captionStyle(color: glass.textPrimary)
                                        .copyWith(fontWeight: FontWeight.w600),
                                  ),
                                ),
                              ),
                              DataCell(
                                Text(it.kind, style: glass.captionStyle()),
                              ),
                              DataCell(Text(qtyLabel)),
                              DataCell(
                                Text(AppFormatters.rupiah(it.unitPrice)),
                              ),
                              DataCell(
                                Text(
                                  AppFormatters.rupiah(it.amount),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              if (isAdmin)
                                DataCell(Text(AppFormatters.rupiah(it.hpp))),
                            ],
                          );
                        }).toList(),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        GlassButton(
          label: 'Nota LX-300',
          variant: GlassButtonVariant.secondary,
          icon: Icons.receipt_long_outlined,
          onPressed: () {
            final settings = ref.read(dotMatrixSettingsProvider);
            final cashier = ref.read(currentUserProvider)?.name ?? 'Kasir';
            final items = itemsAsync.valueOrNull ?? const [];
            // Konversi WHITELIST: totalHpp, totalProfit, & item.hpp tidak pernah dibaca!
            final model = NotaPrintModel.fromArchiveService(
              service,
              items,
              settings: settings,
              cashier: cashier,
            );
            showDotMatrixPreviewDialog(context, model: model);
          },
        ),
        GlassButton(
          label: 'Tutup',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}

class _DetailSection extends StatelessWidget {
  const _DetailSection({required this.title, required this.rows});

  final String title;
  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) {
    final glass = LiquidGlassTheme.of(context);
    return GlassCard(
      padding: const EdgeInsets.all(14),
      radius: 14,
      showShadow: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: glass.bodyStyle(weight: FontWeight.w800)),
          const SizedBox(height: 8),
          for (final (k, v) in rows)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 140,
                    child: Text(k, style: glass.captionStyle()),
                  ),
                  Expanded(
                    child: Text(
                      v.trim().isEmpty ? '-' : v,
                      style: glass.captionStyle(
                        color: glass.textPrimary,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
