import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/database_provider.dart';
import '../../../../core/utils/platform_info.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../../settings/services/backup_service.dart';
import '../../models/archive_models.dart';
import '../../providers/archive_provider.dart';
import '../../services/mysql_dump_parser.dart';

/// Top-level helper agar `compute()` tidak pernah menangkap `this` / `BuildContext`
/// (mencegah error `object is unsendable` saat dikirim ke isolate).
Future<MysqlImportPreview> parseMysqlDumpInBackground(String path) {
  return MysqlDumpParser.parseFile(path);
}

/// Membuka alur **Import Database MySQL (.SQL)** khusus Admin di Windows:
/// Pilih file `.SQL` → Pratinjau jumlah data → Konfirmasi → Auto-backup + Import atomik → Laporan hasil.
Future<void> showImportMysqlDialog(BuildContext context, WidgetRef ref) async {
  if (!PlatformInfo.isWindows) {
    showAppSnackBar(
      context,
      'Fitur Import Database MySQL hanya tersedia di Windows.',
      isError: true,
    );
    return;
  }
  if (!ref.read(isAdminProvider)) {
    showAppSnackBar(
      context,
      'Hanya Admin yang dapat mengimpor database arsip lama.',
      isError: true,
    );
    return;
  }

  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const _ImportMysqlDialog(),
  );
}

enum _ImportStep { pick, preview, importing, done }

class _ImportMysqlDialog extends ConsumerStatefulWidget {
  const _ImportMysqlDialog();

  @override
  ConsumerState<_ImportMysqlDialog> createState() => _ImportMysqlDialogState();
}

class _ImportMysqlDialogState extends ConsumerState<_ImportMysqlDialog> {
  _ImportStep _step = _ImportStep.pick;
  bool _parsing = false;
  String? _error;
  MysqlImportPreview? _preview;
  MysqlImportReport? _report;

  Future<void> _pickAndParseFile() async {
    setState(() {
      _parsing = true;
      _error = null;
    });
    try {
      final result = await FilePicker.platform.pickFiles(
        dialogTitle: 'Pilih File Dump MySQL (.SQL)',
        type: FileType.custom,
        allowedExtensions: const ['sql', 'SQL'],
        allowMultiple: false,
      );
      if (result == null || result.files.isEmpty) {
        if (mounted) setState(() => _parsing = false);
        return;
      }
      final path = result.files.single.path;
      if (path == null || path.isEmpty) {
        throw const FormatException('Lokasi file tidak terbaca.');
      }

      // Jalankan parsing di isolate terpisah via top-level function agar tidak menangkap `this`.
      final preview = await compute(parseMysqlDumpInBackground, path);
      if (!mounted) return;
      setState(() {
        _preview = preview;
        _step = _ImportStep.preview;
        _parsing = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e
            .toString()
            .replaceFirst('FormatException: ', '')
            .replaceFirst('Bad state: ', '');
        _parsing = false;
      });
    }
  }

  Future<void> _confirmAndImport() async {
    final preview = _preview;
    if (preview == null) return;
    if (!ref.read(isAdminProvider)) {
      setState(() => _error = 'Sesi bukan Admin.');
      return;
    }

    setState(() {
      _step = _ImportStep.importing;
      _error = null;
    });

    try {
      // 1. Backup otomatis database SQLite lokal sebelum menyentuh tabel arsip.
      final db = ref.read(appDatabaseProvider);
      final backupFile = await BackupService.createAutoPreImportBackup(db);

      // 2. Jalankan upsert atomik (rollback otomatis jika gagal di tengah jalan).
      final report = await ref.read(archiveDaoProvider).importDumpAtomic(
            preview,
            backupFilePath: backupFile.path,
          );

      if (!mounted) return;
      setState(() {
        _report = report;
        _step = _ImportStep.done;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _step = _ImportStep.preview;
        _error =
            'Impor dibatalkan (seluruh perubahan di-rollback): '
            '${e.toString().replaceFirst('Bad state: ', '')}';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return PopScope(
      canPop: _step != _ImportStep.importing && !_parsing,
      child: AlertDialog(
        title: Row(
          children: [
            Icon(Icons.archive_outlined, color: cs.primary),
            const SizedBox(width: 8),
            const Expanded(child: Text('Import Database MySQL (.SQL)')),
          ],
        ),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: switch (_step) {
              _ImportStep.pick => _buildPickStep(cs),
              _ImportStep.preview => _buildPreviewStep(cs),
              _ImportStep.importing => _buildImportingStep(),
              _ImportStep.done => _buildDoneStep(cs),
            },
          ),
        ),
        actions: _buildActions(),
      ),
    );
  }

  Widget _buildPickStep(ColorScheme cs) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: cs.primaryContainer.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Text(
            '• Khusus Admin di Windows (tidak disinkron ke HP / Firestore).\n'
            '• Hanya mengambil tabel servis, pelanggan, dan itemservis.\n'
            '• File dibaca sebagai teks (tanpa server MySQL & tanpa menjalankan SQL).\n'
            '• Data arsip tidak memicu alarm & mempertahankan kode lama SRV-...',
            style: TextStyle(fontSize: 12.5, height: 1.45),
          ),
        ),
        const SizedBox(height: 16),
        if (_parsing) ...[
          const Center(child: CircularProgressIndicator()),
          const SizedBox(height: 10),
          const Center(
            child: Text(
              'Membaca & memeriksa struktur file .SQL...',
              style: TextStyle(fontSize: 13),
            ),
          ),
        ] else
          Center(
            child: FilledButton.icon(
              onPressed: _pickAndParseFile,
              icon: const Icon(Icons.folder_open_rounded),
              label: const Text('Pilih File .SQL'),
            ),
          ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(
            _error!,
            style: TextStyle(color: cs.error, fontSize: 12.5),
          ),
        ],
      ],
    );
  }

  Widget _buildPreviewStep(ColorScheme cs) {
    final p = _preview!;
    final breakdown = p.statusBreakdown;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'File: ${p.fileName}',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            _CountChip(label: 'Servis', count: p.services.length, color: cs.primary),
            const SizedBox(width: 8),
            _CountChip(
              label: 'Pelanggan',
              count: p.customers.length,
              color: const Color(0xFF0369A1),
            ),
            const SizedBox(width: 8),
            _CountChip(
              label: 'Item Servis',
              count: p.items.length,
              color: const Color(0xFF0F766E),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          'Rincian Status Servis:',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: cs.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: LegacyServiceStatus.values.map((st) {
            final cnt = breakdown[st] ?? 0;
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: st.color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: st.color.withValues(alpha: 0.35)),
              ),
              child: Text(
                '${st.label}: $cnt',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: st.color,
                ),
              ),
            );
          }).toList(),
        ),
        if (p.ignoredTables > 0) ...[
          const SizedBox(height: 10),
          Text(
            '${p.ignoredTables} tabel lain di luar servis/pelanggan/itemservis diabaikan.',
            style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
          ),
        ],
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.amber.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Text(
            '• Database lokal akan dibackup otomatis sebelum impor.\n'
            '• Kode servis sama akan diperbarui (tidak dobel).\n'
            '• Jika terjadi kegagalan, seluruh perubahan dibatalkan otomatis.',
            style: TextStyle(fontSize: 12, height: 1.4),
          ),
        ),
        if (p.warnings.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(
            'Catatan (${p.warnings.length}):',
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 12,
              color: Color(0xFFB45309),
            ),
          ),
          const SizedBox(height: 4),
          Container(
            constraints: const BoxConstraints(maxHeight: 110),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF3C7),
              borderRadius: BorderRadius.circular(8),
            ),
            child: ListView(
              shrinkWrap: true,
              children: p.warnings
                  .take(20)
                  .map(
                    (w) => Text(
                      '• $w',
                      style: const TextStyle(
                        fontSize: 11.2,
                        color: Color(0xFF92400E),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
        ],
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(
            _error!,
            style: TextStyle(color: cs.error, fontSize: 12.5),
          ),
        ],
      ],
    );
  }

  Widget _buildImportingStep() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 14),
          Text(
            'Membuat backup otomatis & mengimpor arsip secara atomik...',
            textAlign: TextAlign.center,
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _buildDoneStep(ColorScheme cs) {
    final r = _report!;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Row(
          children: [
            Icon(Icons.check_circle_rounded, color: Color(0xFF15803D), size: 28),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Impor Arsip Selesai!',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _ReportRow(
          label: 'Servis',
          value:
              '${r.totalServices} total (${r.servicesInserted} baru, ${r.servicesUpdated} diperbarui)',
        ),
        _ReportRow(
          label: 'Pelanggan',
          value:
              '${r.totalCustomers} total (${r.customersInserted} baru, ${r.customersUpdated} diperbarui)',
        ),
        _ReportRow(label: 'Item Servis', value: '${r.itemsSaved} baris tersimpan'),
        _ReportRow(
          label: 'Durasi',
          value: '${r.elapsed.inMilliseconds} ms',
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: cs.surfaceContainerHighest.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Backup Otomatis Disimpan di:',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 2),
              SelectableText(
                r.backupFilePath,
                style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Seluruh data tersimpan lokal di menu "Arsip Lama" — tidak dikirim ke Firestore/HP dan tidak memicu alarm.',
          style: TextStyle(fontSize: 11.8, color: cs.onSurfaceVariant),
        ),
      ],
    );
  }

  List<Widget> _buildActions() {
    switch (_step) {
      case _ImportStep.pick:
        return [
          TextButton(
            onPressed: _parsing ? null : () => Navigator.of(context).pop(),
            child: const Text('Tutup'),
          ),
        ];
      case _ImportStep.preview:
        return [
          TextButton(
            onPressed: () {
              setState(() {
                _step = _ImportStep.pick;
                _error = null;
              });
            },
            child: const Text('Ganti File'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Batal'),
          ),
          FilledButton.icon(
            onPressed: _confirmAndImport,
            icon: const Icon(Icons.download_done_rounded),
            label: const Text('Konfirmasi Import'),
          ),
        ];
      case _ImportStep.importing:
        return const [];
      case _ImportStep.done:
        return [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Selesai'),
          ),
        ];
    }
  }
}

class _CountChip extends StatelessWidget {
  const _CountChip({
    required this.label,
    required this.count,
    required this.color,
  });

  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Column(
          children: [
            Text(
              '$count',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: color,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReportRow extends StatelessWidget {
  const _ReportRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12.8,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 12.8,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
