import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/theme/liquid_glass_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/platform_info.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/glass/glass.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../models/nota_print_model.dart';
import '../../providers/dot_matrix_provider.dart';
import 'dot_matrix_preview_dialog.dart';

/// Dialog cetak nota **Epson LX-300+II** dari `ServiceOrder` (tanpa HPP/Laba!).
Future<void> showDotMatrixPrintDialog(
  BuildContext context, {
  required ServiceOrder order,
}) {
  return GlassTransitions.showScaleDialog<void>(
    context: context,
    builder: (_) => _DotMatrixPrintDialog(order: order),
  );
}

class _DotMatrixPrintDialog extends ConsumerStatefulWidget {
  const _DotMatrixPrintDialog({required this.order});
  final ServiceOrder order;

  @override
  ConsumerState<_DotMatrixPrintDialog> createState() =>
      _DotMatrixPrintDialogState();
}

class _DotMatrixPrintDialogState extends ConsumerState<_DotMatrixPrintDialog> {
  late final TextEditingController _discountCtrl;
  late final TextEditingController _paidCtrl;
  late final TextEditingController _shippingCtrl;
  late String _paymentMethod;
  bool _busy = false;
  int _nextPrintCount = 1;

  @override
  void initState() {
    super.initState();
    final baseCost = widget.order.finalCost > 0
        ? widget.order.finalCost
        : widget.order.estimatedCost;
    _discountCtrl = TextEditingController(text: '0');
    _shippingCtrl = TextEditingController(text: '0');
    _paidCtrl = TextEditingController(
      text: baseCost > 0 ? AppFormatters.number(baseCost) : '0',
    );
    _paymentMethod = widget.order.paymentMethod.trim().isNotEmpty
        ? widget.order.paymentMethod.trim()
        : AppConstants.paymentMethods.first;
    _loadPrintCount();
  }

  Future<void> _loadPrintCount() async {
    final next = await ref
        .read(dotMatrixServiceProvider)
        .nextPrintCountFor(widget.order.serviceCode);
    if (mounted) setState(() => _nextPrintCount = next);
  }

  @override
  void dispose() {
    _discountCtrl.dispose();
    _paidCtrl.dispose();
    _shippingCtrl.dispose();
    super.dispose();
  }

  NotaPrintModel _buildModel() {
    final settings = ref.read(dotMatrixSettingsProvider);
    final user = ref.read(currentUserProvider);
    final discount = AppFormatters.parseInt(_discountCtrl.text);
    final shipping = AppFormatters.parseInt(_shippingCtrl.text);
    final paid = AppFormatters.parseInt(_paidCtrl.text);

    return NotaPrintModel.fromServiceOrder(
      widget.order,
      settings: settings,
      cashier: user?.name ?? 'Kasir',
      discount: discount,
      shippingCost: shipping,
      paidAmount: paid,
      paymentMethod: _paymentMethod,
      printCount: _nextPrintCount,
    );
  }

  Future<void> _print() async {
    setState(() => _busy = true);
    try {
      final settings = ref.read(dotMatrixSettingsProvider);
      final user = ref.read(currentUserProvider)?.name ?? 'Kasir';
      final model = _buildModel();
      final res = await ref.read(dotMatrixServiceProvider).enqueueNota(
            model,
            actor: user,
            settingsOverride: settings,
            isReprint: model.isReprint,
          );
      ref.invalidate(dotMatrixHistoryProvider);
      if (!mounted) return;
      Navigator.of(context).pop();
      showAppSnackBar(
        context,
        res.message,
        isError: !res.success,
      );
      // Konfirmasi opsional setelah cetak (FR-08)
      if (res.success && settings.confirmAfterPrint && mounted) {
        final ok = await showConfirmDialog(
          context,
          title: 'Nota Tercetak dengan Benar?',
          message:
              'Apakah nota ${model.noRef} keluar rapi dan terbaca jelas di Epson LX-300+II?',
          confirmLabel: 'Ya, Rapi',
          cancelLabel: 'Cetak Ulang',
        );
        if (!ok && mounted) {
          final nextCount = await ref
              .read(dotMatrixServiceProvider)
              .nextPrintCountFor(model.noRef);
          await ref.read(dotMatrixServiceProvider).enqueueNota(
                model.copyWithReprint(nextCount),
                actor: user,
                isReprint: true,
              );
          ref.invalidate(dotMatrixHistoryProvider);
        }
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final glass = LiquidGlassTheme.of(context);
    final settings = ref.watch(dotMatrixSettingsProvider);
    final model = _buildModel();

    return AlertDialog(
      backgroundColor: glass.fillFor(LiquidGlassTier.dense),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(glass.panelRadius),
        side: BorderSide(color: glass.glassBorderColor),
      ),
      title: Row(
        children: [
          Icon(Icons.print_outlined, color: glass.sheenEnd),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Nota Dot Matrix LX-300+II',
              style: glass.subtitleStyle(),
            ),
          ),
          if (_nextPrintCount >= 2)
            GlassStatusChip.status(
              label: 'SALINAN #$_nextPrintCount',
              color: const Color(0xFFD97706),
            ),
        ],
      ),
      content: SingleChildScrollView(
        child: SizedBox(
          width: 440,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${widget.order.serviceCode} • ${widget.order.customerName}',
                style: glass.bodyStyle(weight: FontWeight.w700),
              ),
              Text(
                'Kertas: ${settings.paperProfile.label} • Rangkap: ${settings.copies} • Logo: ${settings.enableLogo && !settings.logoPreprinted ? 'ON' : 'OFF/Preprint'}',
                style: glass.captionStyle(),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: GlassInput(
                      controller: _discountCtrl,
                      labelText: 'Diskon (Rp)',
                      keyboardType: TextInputType.number,
                      inputFormatters: [ThousandsSeparatorFormatter()],
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: GlassInput(
                      controller: _shippingCtrl,
                      labelText: 'Biaya Kirim (Rp)',
                      keyboardType: TextInputType.number,
                      inputFormatters: [ThousandsSeparatorFormatter()],
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              GlassInput(
                controller: _paidCtrl,
                labelText: 'Jumlah Bayar (Rp)',
                keyboardType: TextInputType.number,
                inputFormatters: [ThousandsSeparatorFormatter()],
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: AppConstants.paymentMethods.map((m) {
                  return GlassStatusChip(
                    label: m,
                    selected: _paymentMethod == m,
                    compact: true,
                    onTap: () => setState(() => _paymentMethod = m),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              GlassCard(
                padding: const EdgeInsets.all(12),
                radius: 14,
                showShadow: false,
                child: Column(
                  children: [
                    _kv(glass, 'Subtotal', AppFormatters.rupiah(model.subtotal)),
                    _kv(glass, 'Diskon', AppFormatters.rupiah(model.discountTotal)),
                    if (model.ppnPercent > 0)
                      _kv(
                        glass,
                        'PPN (${model.ppnPercent.toStringAsFixed(0)}%)',
                        AppFormatters.rupiah(model.ppnAmount),
                      ),
                    if (model.shippingCost > 0)
                      _kv(
                        glass,
                        'Biaya Kirim',
                        AppFormatters.rupiah(model.shippingCost),
                      ),
                    Divider(height: 12, color: glass.subtleDividerColor),
                    _kv(
                      glass,
                      'TOTAL',
                      AppFormatters.rupiah(model.total),
                      bold: true,
                    ),
                    _kv(
                      glass,
                      model.payment.remainingDue > 0 ? 'Sisa Piutang' : 'Kembali',
                      AppFormatters.rupiah(
                        model.payment.remainingDue > 0
                            ? model.payment.remainingDue
                            : model.payment.changeAmount,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Privacy Guard aktif: HPP, modal, laba, & margin tidak pernah dimuat ke nota.',
                style: glass.captionStyle(
                  color: glass.readableStatusTextColor(
                    const Color(0xFF15803D),
                  ),
                  weight: FontWeight.w600,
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
        GlassButton(
          label: 'Pratinjau',
          variant: GlassButtonVariant.secondary,
          icon: Icons.preview_rounded,
          height: 40,
          onPressed: _busy
              ? null
              : () => showDotMatrixPreviewDialog(context, model: model),
        ),
        if (PlatformInfo.isWindows)
          GlassButton(
            label: 'Cetak Nota',
            icon: Icons.print_rounded,
            height: 40,
            isLoading: _busy,
            onPressed: _busy ? null : _print,
          ),
      ],
    );
  }

  Widget _kv(
    LiquidGlassTheme glass,
    String k,
    String v, {
    bool bold = false,
  }) {
    final style = bold
        ? glass.bodyStyle(weight: FontWeight.w800)
        : glass.captionStyle(color: glass.textPrimary);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [Text(k, style: style), Text(v, style: style)],
      ),
    );
  }
}
