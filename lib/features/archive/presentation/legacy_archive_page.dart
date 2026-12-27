import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/empty_state.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/archive_models.dart';
import '../providers/archive_provider.dart';
import 'widgets/import_mysql_dialog.dart';

/// Menu **Arsip Lama** (khusus Windows): menampilkan data impor MySQL (`komputer`)
/// secara lokal, terpisah penuh dari `service_orders`, Firestore, dan alarm.
class LegacyArchivePage extends ConsumerStatefulWidget {
  const LegacyArchivePage({super.key});

  @override
  ConsumerState<LegacyArchivePage> createState() => _LegacyArchivePageState();
}

class _LegacyArchivePageState extends ConsumerState<LegacyArchivePage> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _openDetail(ArchiveService service) {
    showDialog<void>(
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
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Arsip Lama (MySQL)'),
        actions: [
          if (isAdmin)
            Padding(
              padding: const EdgeInsets.only(right: 14),
              child: FilledButton.icon(
                style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
                onPressed: () => showImportMysqlDialog(context, ref),
                icon: const Icon(Icons.upload_file_rounded, size: 18),
                label: const Text('Import .SQL'),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          // Banner isolasi lokal
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: cs.primaryContainer.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: cs.primary.withValues(alpha: 0.2),
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.lock_outline_rounded, size: 18, color: cs.primary),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Arsip lokal khusus Windows — tidak disinkronkan ke Firestore/HP, '
                      'tidak memicu alarm, dan kode lama (SRV-...) tetap dipertahankan.',
                      style: TextStyle(fontSize: 12.2, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Pencarian
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'Cari kode servis, nama pelanggan, HP, merek, atau tipe...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _searchCtrl.clear();
                          ref.read(archiveSearchQueryProvider.notifier).state = '';
                        },
                      ),
              ),
              onChanged: (v) {
                ref.read(archiveSearchQueryProvider.notifier).state = v;
              },
            ),
          ),

          // Filter status
          SizedBox(
            height: 44,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              scrollDirection: Axis.horizontal,
              itemCount: ArchiveStatusFilter.values.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, idx) {
                final f = ArchiveStatusFilter.values[idx];
                return ChoiceChip(
                  label: Text(f.label),
                  selected: filter == f,
                  onSelected: (_) {
                    ref.read(archiveStatusFilterProvider.notifier).state = f;
                  },
                );
              },
            ),
          ),

          const SizedBox(height: 8),

          Expanded(
            child: servicesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) =>
                  Center(child: Text('Gagal memuat arsip lama: $e')),
              data: (all) {
                if (all.isEmpty) {
                  return EmptyState(
                    icon: Icons.archive_outlined,
                    title: 'Belum ada data Arsip Lama',
                    subtitle: isAdmin
                        ? 'Klik tombol "Import .SQL" di kanan atas atau buka Pengaturan > Import Database.'
                        : 'Minta Admin untuk mengimpor file dump MySQL (.SQL) di menu Pengaturan.',
                  );
                }

                final filterStatus = filter.status;
                final filtered = all.where((row) {
                  final rowStatus = LegacyServiceStatus.fromCode(row.statusCode);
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

                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Menampilkan ${filtered.length} dari ${all.length} arsip  •  '
                          'Dikerjakan: ${countByStatus[LegacyServiceStatus.dikerjakan]}  •  '
                          'Selesai: ${countByStatus[LegacyServiceStatus.selesai]}  •  '
                          'Diambil: ${countByStatus[LegacyServiceStatus.diambil]}  •  '
                          'Cancel: ${countByStatus[LegacyServiceStatus.cancel]}',
                          style: TextStyle(
                            fontSize: 12,
                            color: cs.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    if (filtered.isEmpty)
                      const Expanded(
                        child: EmptyState(
                          icon: Icons.filter_alt_off_outlined,
                          title: 'Tidak ada arsip sesuai filter',
                          subtitle: 'Coba ubah kata kunci atau filter status di atas.',
                        ),
                      )
                    else
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                          child: Card(
                            clipBehavior: Clip.antiAlias,
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                return SingleChildScrollView(
                                  child: SingleChildScrollView(
                                    scrollDirection: Axis.horizontal,
                                    child: ConstrainedBox(
                                      constraints: BoxConstraints(
                                        minWidth: constraints.maxWidth,
                                      ),
                                      child: DataTable(
                                        showCheckboxColumn: false,
                                        headingRowColor: WidgetStatePropertyAll(
                                          cs.surfaceContainerHighest
                                              .withValues(alpha: 0.55),
                                        ),
                                        headingTextStyle: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 12.5,
                                          color: cs.onSurface,
                                        ),
                                        dataRowMinHeight: 54,
                                        dataRowMaxHeight: 68,
                                        columnSpacing: 18,
                                        columns: const [
                                          DataColumn(label: Text('Kode')),
                                          DataColumn(label: Text('Tanggal')),
                                          DataColumn(label: Text('Pelanggan & HP')),
                                          DataColumn(label: Text('Merek & Tipe')),
                                          DataColumn(label: Text('Kerusakan')),
                                          DataColumn(label: Text('Status')),
                                          DataColumn(label: Text('Total')),
                                          DataColumn(label: Text('Aksi')),
                                        ],
                                        rows: filtered.map((s) {
                                          final st = LegacyServiceStatus.fromCode(
                                            s.statusCode,
                                          );
                                          return DataRow(
                                            onSelectChanged: (_) => _openDetail(s),
                                            cells: [
                                              DataCell(
                                                Text(
                                                  s.serviceCode,
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.w800,
                                                    fontSize: 12.5,
                                                  ),
                                                ),
                                              ),
                                              DataCell(
                                                Text(
                                                  s.serviceDate != null
                                                      ? AppFormatters.dateNumeric(
                                                          s.serviceDate!,
                                                        )
                                                      : '-',
                                                  style: const TextStyle(fontSize: 12),
                                                ),
                                              ),
                                              DataCell(
                                                SizedBox(
                                                  width: 170,
                                                  child: Column(
                                                    mainAxisAlignment:
                                                        MainAxisAlignment.center,
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment.start,
                                                    children: [
                                                      Text(
                                                        s.customerName.isEmpty
                                                            ? '-'
                                                            : s.customerName,
                                                        maxLines: 1,
                                                        overflow:
                                                            TextOverflow.ellipsis,
                                                        style: const TextStyle(
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          fontSize: 12.8,
                                                        ),
                                                      ),
                                                      Text(
                                                        s.customerPhone.isEmpty
                                                            ? '-'
                                                            : s.customerPhone,
                                                        maxLines: 1,
                                                        overflow:
                                                            TextOverflow.ellipsis,
                                                        style: TextStyle(
                                                          fontSize: 11.2,
                                                          color:
                                                              cs.onSurfaceVariant,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                              DataCell(
                                                SizedBox(
                                                  width: 155,
                                                  child: Column(
                                                    mainAxisAlignment:
                                                        MainAxisAlignment.center,
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment.start,
                                                    children: [
                                                      Text(
                                                        s.brand.isEmpty
                                                            ? '-'
                                                            : s.brand,
                                                        maxLines: 1,
                                                        overflow:
                                                            TextOverflow.ellipsis,
                                                        style: const TextStyle(
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          fontSize: 12.5,
                                                        ),
                                                      ),
                                                      if (s.modelType.isNotEmpty)
                                                        Text(
                                                          s.modelType,
                                                          maxLines: 1,
                                                          overflow: TextOverflow
                                                              .ellipsis,
                                                          style: TextStyle(
                                                            fontSize: 11,
                                                            color: cs
                                                                .onSurfaceVariant,
                                                          ),
                                                        ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                              DataCell(
                                                SizedBox(
                                                  width: 190,
                                                  child: Text(
                                                    s.complaints.isEmpty
                                                        ? '-'
                                                        : s.complaints,
                                                    maxLines: 2,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      fontSize: 12,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                              DataCell(
                                                Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                    horizontal: 9,
                                                    vertical: 4,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: st.color
                                                        .withValues(alpha: 0.12),
                                                    borderRadius:
                                                        BorderRadius.circular(999),
                                                    border: Border.all(
                                                      color: st.color.withValues(
                                                        alpha: 0.35,
                                                      ),
                                                    ),
                                                  ),
                                                  child: Text(
                                                    st.label,
                                                    style: TextStyle(
                                                      color: st.color,
                                                      fontSize: 11.5,
                                                      fontWeight: FontWeight.w700,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                              DataCell(
                                                Text(
                                                  s.totalAmount > 0
                                                      ? AppFormatters.rupiah(
                                                          s.totalAmount,
                                                        )
                                                      : '-',
                                                  style: TextStyle(
                                                    fontWeight: FontWeight.w700,
                                                    fontSize: 12.5,
                                                    color: cs.primary,
                                                  ),
                                                ),
                                              ),
                                              DataCell(
                                                IconButton(
                                                  tooltip: 'Lihat Detail & Item',
                                                  icon: const Icon(
                                                    Icons.open_in_new_rounded,
                                                    size: 19,
                                                  ),
                                                  onPressed: () => _openDetail(s),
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
    final cs = Theme.of(context).colorScheme;
    final isAdmin = ref.watch(isAdminProvider);
    final itemsAsync = ref.watch(archiveItemsByServiceProvider(service.serviceCode));
    final status = LegacyServiceStatus.fromCode(service.statusCode);

    return AlertDialog(
      title: Row(
        children: [
          const Icon(Icons.archive_outlined),
          const SizedBox(width: 8),
          Expanded(child: Text('Arsip ${service.serviceCode}')),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: status.color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              status.label,
              style: TextStyle(
                color: status.color,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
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
              const Text(
                'Daftar Item Servis (itemservis)',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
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
                  style: TextStyle(color: cs.error),
                ),
                data: (items) {
                  if (items.isEmpty) {
                    return Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: cs.surfaceContainerHighest.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'Tidak ada rincian itemservis untuk kode ini.',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    );
                  }
                  return Card(
                    margin: EdgeInsets.zero,
                    clipBehavior: Clip.antiAlias,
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
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                              DataCell(
                                SizedBox(
                                  width: 210,
                                  child: Text(
                                    it.itemName.isEmpty ? '-' : it.itemName,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                              DataCell(
                                Text(
                                  it.kind,
                                  style: const TextStyle(fontSize: 11.5),
                                ),
                              ),
                              DataCell(Text(qtyLabel)),
                              DataCell(Text(AppFormatters.rupiah(it.unitPrice))),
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
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Tutup'),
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
    final cs = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 13.5,
              ),
            ),
            const SizedBox(height: 8),
            for (final (k, v) in rows)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 140,
                      child: Text(
                        k,
                        style: TextStyle(
                          fontSize: 12.3,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        v.trim().isEmpty ? '-' : v,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
