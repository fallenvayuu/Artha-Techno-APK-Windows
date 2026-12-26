import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/platform_info.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../models/printer_models.dart';
import '../../models/receipt_data.dart';
import '../../providers/printer_provider.dart';

/// Dialog cetak bukti nota **Kassen DT-369** (RAW TSPL silent) atau simpan PDF 80 mm.
Future<void> showPrintReceiptDialog(
  BuildContext context, {
  required ServiceOrder order,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _PrintReceiptDialog(order: order),
  );
}

class _PrintReceiptDialog extends ConsumerStatefulWidget {
  const _PrintReceiptDialog({required this.order});
  final ServiceOrder order;

  @override
  ConsumerState<_PrintReceiptDialog> createState() =>
      _PrintReceiptDialogState();
}

class _PrintReceiptDialogState extends ConsumerState<_PrintReceiptDialog> {
  late final TextEditingController _discountCtrl;
  late final TextEditingController _paidCtrl;
  late String _paymentMethod;
  late PrintMode _mode;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final settings = ref.read(printerSettingsProvider);
    final baseCost = widget.order.finalCost > 0
        ? widget.order.finalCost
        : widget.order.estimatedCost;
    _discountCtrl = TextEditingController(text: '0');
    _paidCtrl = TextEditingController(
      text: baseCost > 0 ? AppFormatters.number(baseCost) : '0',
    );
    _paymentMethod = widget.order.paymentMethod.trim().isNotEmpty
        ? widget.order.paymentMethod.trim()
        : AppConstants.paymentMethods.first;
    _mode = settings.printMode;
  }

  @override
  void dispose() {
    _discountCtrl.dispose();
    _paidCtrl.dispose();
    super.dispose();
  }

  ReceiptData _buildReceipt() {
    final settings = ref.read(printerSettingsProvider);
    final user = ref.read(currentUserProvider);
    final discount = AppFormatters.parseInt(_discountCtrl.text);
    final paid = AppFormatters.parseInt(_paidCtrl.text);

    return ReceiptData.fromServiceOrder(
      widget.order,
      settings: settings,
      cashierName: user?.name ?? 'Kasir',
      discount: discount,
      paidAmount: paid,
      paymentMethod: _paymentMethod,
    );
  }

  Future<void> _printThermal() async {
    setState(() => _busy = true);
    try {
      final receipt = _buildReceipt();
      final res = await ref.read(kassenPrinterServiceProvider).printReceipt(
            receipt,
            mode: _mode,
          );
      if (!res.success) {
        await ref.read(failedPrintRecordsProvider.notifier).reload();
      }
      if (!mounted) return;
      Navigator.of(context).pop();
      showAppSnackBar(
        context,
        res.success
            ? '${res.message} (${res.durationMs} ms)'
            : 'Gagal cetak (tersimpan di Riwayat Gagal Cetak): ${res.message}',
        isError: !res.success,
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _savePdf() async {
    setState(() => _busy = true);
    try {
      final receipt = _buildReceipt();
      final path = await ref
          .read(kassenPrinterServiceProvider)
          .saveOrShareReceiptPdf(receipt);
      if (!mounted) return;
      Navigator.of(context).pop();
      if (PlatformInfo.isWindows && path != null) {
        showAppSnackBar(context, 'PDF nota 80 mm tersimpan di: $path');
      }
    } catch (e) {
      if (mounted) {
        showAppSnackBar(context, 'Gagal ekspor PDF: $e', isError: true);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final baseCost = widget.order.finalCost > 0
        ? widget.order.finalCost
        : widget.order.estimatedCost;
    final discount = AppFormatters.parseInt(_discountCtrl.text);
    final total = (baseCost - discount).clamp(0, 1 << 31).toInt();
    final paid = AppFormatters.parseInt(_paidCtrl.text);
    final change = (paid - total).clamp(0, 1 << 31).toInt();

    return AlertDialog(
      title: Row(
        children: [
          const Icon(Icons.receipt_long_rounded),
          const SizedBox(width: 8),
          Expanded(child: Text('Cetak Nota ${widget.order.serviceCode}')),
        ],
      ),
      content: SingleChildScrollView(
        child: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${widget.order.customerName} • ${widget.order.deviceType} ${widget.order.brandModel}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _discountCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: [ThousandsSeparatorFormatter()],
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Diskon (Rp)',
                  prefixText: 'Rp ',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _paidCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: [ThousandsSeparatorFormatter()],
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Jumlah Bayar (Rp)',
                  prefixText: 'Rp ',
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: AppConstants.paymentMethods.map((m) {
                  return ChoiceChip(
                    label: Text(m),
                    selected: _paymentMethod == m,
                    onSelected: (_) => setState(() => _paymentMethod = m),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<PrintMode>(
                key: ValueKey('pm_${_mode.code}'),
                initialValue: _mode,
                decoration: const InputDecoration(labelText: 'Mode Koneksi'),
                items: PrintMode.values
                    .map(
                      (m) => DropdownMenuItem(value: m, child: Text(m.label)),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _mode = v);
                },
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Theme.of(context)
                      .colorScheme
                      .surfaceContainerHighest
                      .withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  children: [
                    _kv('Subtotal', AppFormatters.rupiah(baseCost)),
                    _kv('Diskon', AppFormatters.rupiah(discount)),
                    const Divider(height: 12),
                    _kv('TOTAL', AppFormatters.rupiah(total), bold: true),
                    _kv('Kembalian', AppFormatters.rupiah(change)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        OutlinedButton.icon(
          onPressed: _busy ? null : _savePdf,
          icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
          label: const Text('PDF 80 mm'),
        ),
        if (PlatformInfo.isWindows)
          FilledButton.icon(
            onPressed: _busy ? null : _printThermal,
            icon: _busy
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.print_rounded, size: 18),
            label: const Text('Cetak Thermal'),
          ),
      ],
    );
  }

  Widget _kv(String k, String v, {bool bold = false}) {
    final style = TextStyle(
      fontSize: bold ? 14 : 12.5,
      fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1.5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [Text(k, style: style), Text(v, style: style)],
      ),
    );
  }
}
